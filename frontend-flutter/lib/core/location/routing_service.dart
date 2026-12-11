import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

class RouteEndpoints {
  const RouteEndpoints(this.origin, this.destination);

  final LatLng origin;
  final LatLng destination;

  String get cacheKey =>
      '${origin.latitude.toStringAsFixed(4)},${origin.longitude.toStringAsFixed(4)}'
      '->${destination.latitude.toStringAsFixed(4)},${destination.longitude.toStringAsFixed(4)}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RouteEndpoints && other.cacheKey == cacheKey;

  @override
  int get hashCode => cacheKey.hashCode;
}

class RouteInfo {
  const RouteInfo({
    required this.points,
    required this.distanceKm,
    required this.duration,
    required this.isRoadRoute,
  });

  final List<LatLng> points;
  final double distanceKm;
  final Duration duration;
  final bool isRoadRoute;

  String get formattedDistance => '${distanceKm.toStringAsFixed(1)} km';

  String get formattedDuration {
    final totalMinutes = duration.inMinutes;
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return mins == 0 ? '$hours h' : '$hours h $mins min';
  }
}

class RoutingService {
  RoutingService([Dio? dio])
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 8),
              ),
            );

  static const _distanceCalculator = Distance();
  final Dio _dio;
  final Map<String, RouteInfo> _cache = {};

  Future<RouteInfo> getRoute(LatLng origin, LatLng destination) async {
    final key = RouteEndpoints(origin, destination).cacheKey;
    final cached = _cache[key];
    if (cached != null) return cached;

    try {
      final url =
          'https://router.project-osrm.org/route/v1/driving/'
          '${origin.longitude},${origin.latitude};'
          '${destination.longitude},${destination.latitude}'
          '?overview=full&geometries=geojson';

      final response = await _dio.get<Map<String, dynamic>>(url);
      final routes = response.data?['routes'];
      if (routes is List && routes.isNotEmpty) {
        final first = routes.first as Map<String, dynamic>;
        final distanceMeters = (first['distance'] as num).toDouble();
        final durationSeconds = (first['duration'] as num).round();
        final geometry = first['geometry'] as Map<String, dynamic>;
        final rawCoords = geometry['coordinates'] as List<dynamic>;

        final points = rawCoords
            .whereType<List<dynamic>>()
            .where((pair) => pair.length >= 2)
            .map(
              (pair) => LatLng(
                (pair[1] as num).toDouble(),
                (pair[0] as num).toDouble(),
              ),
            )
            .toList();

        if (points.length >= 2) {
          final info = RouteInfo(
            points: points,
            distanceKm: distanceMeters / 1000.0,
            duration: Duration(seconds: durationSeconds),
            isRoadRoute: true,
          );
          _cache[key] = info;
          return info;
        }
      }
    } catch (_) {
      // Fallback limpio a distancia geodésica si OSRM no responde o no hay red.
    }

    final fallback = _buildFallbackRoute(origin, destination);
    _cache[key] = fallback;
    return fallback;
  }

  RouteInfo _buildFallbackRoute(LatLng origin, LatLng destination) {
    final meters = _distanceCalculator.as(LengthUnit.Meter, origin, destination);
    final km = meters / 1000.0;
    final estimatedMinutes = ((km / 65.0) * 60).round().clamp(1, 100000);
    return RouteInfo(
      points: [origin, destination],
      distanceKm: km,
      duration: Duration(minutes: estimatedMinutes),
      isRoadRoute: false,
    );
  }
}

final routingServiceProvider = Provider<RoutingService>((ref) {
  return RoutingService();
});

final routePreviewProvider =
    FutureProvider.family<RouteInfo, RouteEndpoints>((ref, endpoints) {
  return ref
      .watch(routingServiceProvider)
      .getRoute(endpoints.origin, endpoints.destination);
});
