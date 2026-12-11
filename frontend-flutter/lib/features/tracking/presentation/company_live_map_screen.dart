import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/core/models/logistics_types.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/widgets/state_views.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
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

    return activeTripsAsync.when(
      loading: () => const SafeArea(child: LoadingSkeletonList(itemCount: 2)),
      error: (err, _) => ErrorStateView(
        message: err.toString(),
        onRetry: () => ref
            .read(companyActiveTripsControllerProvider.notifier)
            .refresh(),
      ),
      data: (trips) {
        if (trips.isEmpty) {
          return SafeArea(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(companyActiveTripsControllerProvider.notifier)
                  .refresh(),
              child: ListView(
                children: const [
                  SizedBox(height: 40),
                  EmptyStateView(
                    icon: Icons.map_outlined,
                    title: 'Sin viajes activos en seguimiento',
                    message:
                        'Cuando un transportista acepte una de tus cargas, podrás seguir su recorrido en tiempo real desde esta pantalla.',
                  ),
                ],
              ),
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

        final routeInfo = ref
            .watch(routePreviewProvider(RouteEndpoints(origin, dest)))
            .valueOrNull;
        final historicalTrail =
            ref.watch(tripLocationsProvider(selectedTrip.id)).valueOrNull ??
                const [];
        final combinedTrail = <LatLng>[
          ...historicalTrail.map(
            (p) => LatLng(p.location.latitude, p.location.longitude),
          ),
          ..._liveTrailAdditions,
        ];

        final modeLabel = switch (_connectionMode) {
          TrackingConnectionMode.websocket => 'En vivo · STOMP',
          TrackingConnectionMode.polling => 'En vivo · 10s',
          TrackingConnectionMode.connecting => 'Conectando...',
          TrackingConnectionMode.disconnected => 'Desconectado',
        };

        return SafeArea(
          child: Column(
            children: [
              Container(
                color: AppTheme.surfaceWhite,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Seguimiento en vivo',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '${selectedTrip.originAddress} → ${selectedTrip.destinationAddress}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill.success(modeLabel, showDot: true),
                  ],
                ),
              ),
              const Divider(),
              if (trips.length > 1)
                SizedBox(
                  height: 50,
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
                        label: Text('${t.truckPlate} · ${t.loadTitle}'),
                        onSelected: (_) => setState(() => _subscribeToTrip(t)),
                      );
                    },
                  ),
                ),
              Expanded(
                child: FlutterMap(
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
                          points: routeInfo?.points ?? [origin, dest],
                          strokeWidth: 4.5,
                          color: AppTheme.magentaAccent,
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
                          child: const Icon(
                            Icons.trip_origin,
                            color: AppTheme.plumDark,
                            size: 26,
                          ),
                        ),
                        Marker(
                          point: dest,
                          width: 34,
                          height: 34,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppTheme.magentaAccent,
                            size: 30,
                          ),
                        ),
                        Marker(
                          point: truckPos,
                          width: 44,
                          height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppTheme.plumDark,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                            child: const Icon(
                              Icons.local_shipping_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedTrip.loadTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusPill.plum(effectiveStatus.label),
                        IconButton(
                          onPressed: () {
                            ref.invalidate(companyActiveTripsControllerProvider);
                            ref.invalidate(
                              tripLocationsProvider(selectedTrip.id),
                            );
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          tooltip: 'Refrescar',
                        ),
                      ],
                    ),
                    Text(
                      'Transportista: ${selectedTrip.driverName} · ${selectedTrip.truckBrand} ${selectedTrip.truckModel} (${selectedTrip.truckPlate})',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (effectiveStatus.stepIndex + 1) / 6.0,
                        minHeight: 6,
                        backgroundColor: AppTheme.plumSoft,
                        color: AppTheme.magentaAccent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        if (routeInfo != null)
                          Text(
                            'Ruta: ${routeInfo.formattedDistance} (${routeInfo.formattedDuration})',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        if (_liveSpeedKmh != null)
                          Text(
                            'Velocidad: ${_liveSpeedKmh!.toStringAsFixed(0)} km/h',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.magentaAccent,
                            ),
                          ),
                        Text(
                          'Puntos GPS: ${combinedTrail.length}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
