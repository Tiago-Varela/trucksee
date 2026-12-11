import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/config/env_config.dart';
import 'package:truck_see/core/storage/secure_token_storage.dart';
import 'package:truck_see/features/tracking/data/trip_tracking_repository.dart';
import 'package:truck_see/features/tracking/domain/trip_tracking_models.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

enum TrackingConnectionMode {
  connecting,
  websocket,
  polling,
  disconnected,
}

class LiveTrackingSnapshot {
  const LiveTrackingSnapshot({
    required this.trip,
    required this.trail,
    required this.mode,
    this.lastSpeedKmh,
  });

  final TripDetail trip;
  final List<TripLocationPoint> trail;
  final TrackingConnectionMode mode;
  final double? lastSpeedKmh;
}

/// Cliente STOMP 1.2 autenticado con JWT sobre WebSocket (`/ws`)
/// con fallback automático a polling REST cada 10s si WebSocket no está disponible.
class StompTrackingService {
  StompTrackingService({
    required this._tokenStorage,
    required this._repository,
  });

  final TokenStorage _tokenStorage;
  final TripTrackingRepository _repository;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _pollingTimer;
  Timer? _connectTimeoutTimer;
  String _incomingBuffer = '';
  bool _connectedStomp = false;
  bool _disposed = false;

  final _eventController = StreamController<TripTrackingEvent>.broadcast();
  final _modeController = StreamController<TrackingConnectionMode>.broadcast();

  Stream<TripTrackingEvent> get events => _eventController.stream;
  Stream<TrackingConnectionMode> get connectionMode => _modeController.stream;

  Future<void> subscribeToTrip(String tripId) async {
    await disconnect();
    if (_disposed) return;

    _emitMode(TrackingConnectionMode.connecting);
    final accessToken = await _tokenStorage.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      _startPollingFallback(tripId);
      return;
    }

    try {
      final wsUri = _buildWsUri();
      _channel = WebSocketChannel.connect(wsUri);
      _connectedStomp = false;
      _incomingBuffer = '';

      _connectTimeoutTimer = Timer(const Duration(seconds: 5), () {
        if (!_connectedStomp && !_disposed) {
          _startPollingFallback(tripId);
        }
      });

      _wsSub = _channel!.stream.listen(
        (raw) => _handleIncomingData(raw.toString(), tripId),
        onError: (_) => _startPollingFallback(tripId),
        onDone: () {
          if (!_disposed) {
            _startPollingFallback(tripId);
          }
        },
        cancelOnError: true,
      );

      final connectFrame = 'CONNECT\n'
          'accept-version:1.2\n'
          'host:${wsUri.host}\n'
          'Authorization:Bearer $accessToken\n'
          '\n\x00';
      _channel!.sink.add(connectFrame);
    } catch (_) {
      _startPollingFallback(tripId);
    }
  }

  void _handleIncomingData(String chunk, String tripId) {
    _incomingBuffer += chunk;
    while (_incomingBuffer.contains('\x00')) {
      final nullIndex = _incomingBuffer.indexOf('\x00');
      final frame = _incomingBuffer.substring(0, nullIndex).trimLeft();
      _incomingBuffer = _incomingBuffer.substring(nullIndex + 1);
      if (frame.isEmpty) continue;
      _processStompFrame(frame, tripId);
    }
  }

  void _processStompFrame(String frame, String tripId) {
    final normalized = frame.replaceAll('\r\n', '\n');
    final separatorIdx = normalized.indexOf('\n\n');
    final headerPart =
        separatorIdx >= 0 ? normalized.substring(0, separatorIdx) : normalized;
    final bodyPart =
        separatorIdx >= 0 ? normalized.substring(separatorIdx + 2) : '';

    final lines = headerPart.split('\n');
    if (lines.isEmpty) return;
    final command = lines.first.trim();

    if (command == 'CONNECTED') {
      _connectedStomp = true;
      _connectTimeoutTimer?.cancel();
      _pollingTimer?.cancel();
      _emitMode(TrackingConnectionMode.websocket);

      final subscribeFrame = 'SUBSCRIBE\n'
          'id:sub-$tripId\n'
          'destination:/topic/trips/$tripId/tracking\n'
          '\n\x00';
      _channel?.sink.add(subscribeFrame);
    } else if (command == 'MESSAGE' && bodyPart.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(bodyPart.trim());
        if (decoded is Map<String, dynamic> && !_eventController.isClosed) {
          _eventController.add(TripTrackingEvent.fromJson(decoded));
        }
      } catch (_) {
        // Ignorar frames malformados sin cortar la suscripción.
      }
    } else if (command == 'ERROR') {
      _startPollingFallback(tripId);
    }
  }

  void _startPollingFallback(String tripId) {
    if (_disposed) return;
    _connectTimeoutTimer?.cancel();
    _wsSub?.cancel();
    _wsSub = null;
    _channel?.sink.close();
    _channel = null;
    _connectedStomp = false;

    _emitMode(TrackingConnectionMode.polling);
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      await _pollOnce(tripId);
    });
  }

  Future<void> _pollOnce(String tripId) async {
    if (_disposed) return;
    try {
      final detail = await _repository.getTripDetail(tripId);
      final locations = await _repository.getTripLocations(tripId);
      final lastPoint = locations.isNotEmpty ? locations.last : null;
      if (!_eventController.isClosed) {
        _eventController.add(
          TripTrackingEvent(
            eventType: 'POLL_SYNC',
            tripId: tripId,
            status: detail.status,
            loadStatus: detail.loadStatus,
            location: lastPoint?.location ?? detail.driverLocation,
            speedKmh: lastPoint?.speedKmh,
            recordedAt: lastPoint?.recordedAt ?? DateTime.now(),
          ),
        );
      }
    } catch (_) {
      // Reintentar silenciosamente en el siguiente tick.
    }
  }

  Uri _buildWsUri() {
    final httpUri = Uri.parse(EnvConfig.apiBaseUrl);
    final wsScheme = httpUri.scheme == 'https' ? 'wss' : 'ws';
    return httpUri.replace(scheme: wsScheme, path: '/ws');
  }

  void _emitMode(TrackingConnectionMode mode) {
    if (!_modeController.isClosed) {
      _modeController.add(mode);
    }
  }

  Future<void> disconnect() async {
    _connectTimeoutTimer?.cancel();
    _pollingTimer?.cancel();
    await _wsSub?.cancel();
    _wsSub = null;
    await _channel?.sink.close();
    _channel = null;
    _connectedStomp = false;
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    await _eventController.close();
    await _modeController.close();
  }
}

final stompTrackingServiceFactoryProvider =
    Provider<StompTrackingService Function()>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  final repo = ref.watch(tripTrackingRepositoryProvider);
  return () => StompTrackingService(tokenStorage: storage, repository: repo);
});
