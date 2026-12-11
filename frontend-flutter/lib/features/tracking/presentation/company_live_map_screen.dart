import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/core/models/logistics_types.dart';
import 'package:truck_see/features/tracking/data/stomp_tracking_service.dart';
import 'package:truck_see/features/tracking/domain/trip_tracking_models.dart';
import 'package:truck_see/features/tracking/presentation/tracking_controllers.dart';

class CompanyLiveMapScreen extends ConsumerStatefulWidget {
  const CompanyLiveMapScreen({super.key});

  @override
  ConsumerState<CompanyLiveMapScreen> createState() =>
      _CompanyLiveMapScreenState();
}

class _CompanyLiveMapScreenState extends ConsumerState<CompanyLiveMapScreen> {
  StompTrackingService? _stompService;
  StreamSubscription<TripTrackingEvent>? _eventSub;
  StreamSubscription<TrackingConnectionMode>? _modeSub;

  String? _selectedTripId;
  TrackingConnectionMode _connectionMode = TrackingConnectionMode.connecting;
  TripStatus? _liveStatus;
  GeoCoordinates? _liveTruckCoords;
  double? _liveSpeedKmh;
  final List<LatLng> _liveTrailAdditions = [];

  @override
  void dispose() {
    _eventSub?.cancel();
    _modeSub?.cancel();
    _stompService?.dispose();
    super.dispose();
  }

  void _subscribeToTrip(TripDetail trip) {
    if (_selectedTripId == trip.id && _stompService != null) return;

    _eventSub?.cancel();
    _modeSub?.cancel();
    _stompService?.dispose();

    _selectedTripId = trip.id;
    _liveStatus = trip.status;
    _liveTruckCoords = trip.driverLocation;
    _liveSpeedKmh = null;
    _liveTrailAdditions.clear();

    final service = ref.read(stompTrackingServiceFactoryProvider)();
    _stompService = service;

    _modeSub = service.connectionMode.listen((mode) {
      if (mounted) setState(() => _connectionMode = mode);
    });

    _eventSub = service.events.listen((event) {
      if (!mounted || event.tripId != _selectedTripId) return;
      setState(() {
        _liveStatus = event.status;
        if (event.location != null) {
          _liveTruckCoords = event.location;
          final nextPoint = LatLng(
            event.location!.latitude,
            event.location!.longitude,
          );
          if (_liveTrailAdditions.isEmpty ||
              _liveTrailAdditions.last != nextPoint) {
            _liveTrailAdditions.add(nextPoint);
          }
        }
        if (event.speedKmh != null) {
          _liveSpeedKmh = event.speedKmh;
        }
      });

      if (event.status == TripStatus.completed) {
        ref.invalidate(companyActiveTripsControllerProvider);
      }
    });

    unawaited(service.subscribeToTrip(trip.id));
  }

  @override
  Widget build(BuildContext context) {
    final activeTripsAsync = ref.watch(companyActiveTripsControllerProvider);
    final theme = Theme.of(context);

    return activeTripsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(err.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref
                    .read(companyActiveTripsControllerProvider.notifier)
                    .refresh(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      data: (trips) {
        if (trips.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => ref
                .read(companyActiveTripsControllerProvider.notifier)
                .refresh(),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 60),
                Icon(
                  Icons.map_outlined,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Sin viajes activos en seguimiento',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Cuando un camionero acepte una de tus cargas, podrás seguir su recorrido en tiempo real desde acá.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        final selectedTrip = trips.firstWhere(
          (t) => t.id == _selectedTripId,
          orElse: () => trips.first,
        );
        _subscribeToTrip(selectedTrip);

        final origin = LatLng(
          selectedTrip.originLocation.latitude,
          selectedTrip.originLocation.longitude,
        );
        final dest = LatLng(
          selectedTrip.destinationLocation.latitude,
          selectedTrip.destinationLocation.longitude,
        );

        final effectiveStatus = _liveStatus ?? selectedTrip.status;
        final effectiveTruckCoords =
            _liveTruckCoords ?? selectedTrip.driverLocation;
        final truckPos = effectiveTruckCoords != null
            ? LatLng(
                effectiveTruckCoords.latitude,
                effectiveTruckCoords.longitude,
              )
            : origin;

        final routeAsync = ref.watch(
          routePreviewProvider(RouteEndpoints(origin, dest)),
        );
        final historicalTrailAsync =
            ref.watch(tripLocationsProvider(selectedTrip.id));
        final combinedTrail = <LatLng>[
          ...(historicalTrailAsync.valueOrNull ?? const []).map(
            (p) => LatLng(p.location.latitude, p.location.longitude),
          ),
          ..._liveTrailAdditions,
        ];

        final modeLabel = switch (_connectionMode) {
          TrackingConnectionMode.websocket => 'En vivo • WebSocket STOMP',
          TrackingConnectionMode.polling => 'En vivo • Sync 10s',
          TrackingConnectionMode.connecting => 'Conectando...',
          TrackingConnectionMode.disconnected => 'Desconectado',
        };

        return Column(
          children: [
            if (trips.length > 1)
              SizedBox(
                height: 52,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: trips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final t = trips[idx];
                    return ChoiceChip(
                      selected: t.id == selectedTrip.id,
                      label: Text('${t.truckPlate} • ${t.loadTitle}'),
                      onSelected: (_) => setState(() => _subscribeToTrip(t)),
                    );
                  },
                ),
              ),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: truckPos,
                      initialZoom: 7.5,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.trucksee.app',
                      ),
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points:
                                routeAsync.valueOrNull?.points ?? [origin, dest],
                            strokeWidth: 4.0,
                            color: theme.colorScheme.primary,
                          ),
                          if (combinedTrail.length >= 2)
                            Polyline(
                              points: combinedTrail,
                              strokeWidth: 4.5,
                              color: Colors.orange.shade700,
                            ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: origin,
                            width: 34,
                            height: 34,
                            child: Icon(
                              Icons.trip_origin,
                              color: Colors.green.shade700,
                              size: 28,
                            ),
                          ),
                          Marker(
                            point: dest,
                            width: 34,
                            height: 34,
                            child: Icon(
                              Icons.location_on,
                              color: Colors.red.shade700,
                              size: 32,
                            ),
                          ),
                          Marker(
                            point: truckPos,
                            width: 44,
                            height: 44,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.orange.shade800,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 3),
                              ),
                              child: const Icon(
                                Icons.local_shipping,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: effectiveStatus.color
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                effectiveStatus.label,
                                style: TextStyle(
                                  color: effectiveStatus.color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              _connectionMode ==
                                      TrackingConnectionMode.websocket
                                  ? Icons.wifi_tethering
                                  : Icons.sync,
                              size: 16,
                              color: Colors.green.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              modeLabel,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedTrip.loadTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            ref.invalidate(companyActiveTripsControllerProvider);
                            ref.invalidate(
                              tripLocationsProvider(selectedTrip.id),
                            );
                          },
                          icon: const Icon(Icons.refresh),
                          tooltip: 'Refrescar',
                        ),
                      ],
                    ),
                    Text(
                      'Chofer: ${selectedTrip.driverName} • ${selectedTrip.truckBrand} ${selectedTrip.truckModel} (${selectedTrip.truckPlate})',
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        if (routeAsync.valueOrNull != null)
                          Text(
                            'Ruta: ${routeAsync.valueOrNull!.formattedDistance} (${routeAsync.valueOrNull!.formattedDuration})',
                            style: theme.textTheme.bodySmall,
                          ),
                        if (_liveSpeedKmh != null)
                          Text(
                            'Velocidad: ${_liveSpeedKmh!.toStringAsFixed(0)} km/h',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        Text(
                          'Puntos registrados: ${combinedTrail.length}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
