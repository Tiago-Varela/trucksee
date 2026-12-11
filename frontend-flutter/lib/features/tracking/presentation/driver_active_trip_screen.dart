import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/features/ratings/presentation/rate_trip_dialog.dart';
import 'package:truck_see/features/ratings/presentation/ratings_controller.dart';
import 'package:truck_see/features/tracking/data/trip_tracking_repository.dart';
import 'package:truck_see/features/tracking/domain/trip_tracking_models.dart';
import 'package:truck_see/features/tracking/presentation/tracking_controllers.dart';

class DriverActiveTripScreen extends ConsumerStatefulWidget {
  const DriverActiveTripScreen({super.key});

  @override
  ConsumerState<DriverActiveTripScreen> createState() =>
      _DriverActiveTripScreenState();
}

class _DriverActiveTripScreenState
    extends ConsumerState<DriverActiveTripScreen> {
  Timer? _telemetryTimer;
  LatLng? _currentSimulatedPoint;
  bool _autoTelemetryEnabled = false;
  bool _busy = false;
  String? _activeTripIdForTimer;

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    super.dispose();
  }

  void _syncTelemetryTimer(TripDetail? trip) {
    if (trip == null || !_autoTelemetryEnabled) {
      _telemetryTimer?.cancel();
      _telemetryTimer = null;
      _activeTripIdForTimer = null;
      return;
    }

    if (_activeTripIdForTimer == trip.id && _telemetryTimer != null) {
      return;
    }

    _telemetryTimer?.cancel();
    _activeTripIdForTimer = trip.id;
    _telemetryTimer = Timer.periodic(const Duration(seconds: 12), (_) async {
      await _sendDeviceOrSimulatedGps(trip, silent: true);
    });
  }

  Future<void> _advanceStage(TripDetail trip) async {
    final nextStatus = trip.status.nextStatus;
    if (nextStatus == null) return;

    setState(() => _busy = true);
    try {
      final updated = await ref
          .read(driverActiveTripControllerProvider.notifier)
          .advanceStatus(trip.id, nextStatus);
      ref.invalidate(tripLocationsProvider(trip.id));
      if (mounted) {
        if (updated.status == TripStatus.completed) {
          ref.invalidate(tripHistoryControllerProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Entrega finalizada! Volviste a estar AVAILABLE.'),
            ),
          );
          final rated = await showRateTripDialog(
            context: context,
            tripId: trip.id,
            counterpartName: trip.companyName,
            loadTitle: trip.loadTitle,
          );
          if (rated && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('¡Calificación enviada con éxito!')),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Estado actualizado: ${updated.status.label}')),
          );
        }
      }
    } on TripTrackingApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendDeviceOrSimulatedGps(
    TripDetail trip, {
    bool silent = false,
    LatLng? overridePoint,
  }) async {
    if (!silent) setState(() => _busy = true);
    try {
      LatLng pointToSend;
      double? speedKmh = 68.0;

      if (overridePoint != null) {
        pointToSend = overridePoint;
      } else if (_currentSimulatedPoint != null) {
        pointToSend = _currentSimulatedPoint!;
      } else {
        try {
          var perm = await Geolocator.checkPermission();
          if (perm == LocationPermission.denied) {
            perm = await Geolocator.requestPermission();
          }
          if (perm == LocationPermission.always ||
              perm == LocationPermission.whileInUse) {
            final pos = await Geolocator.getCurrentPosition();
            pointToSend = LatLng(pos.latitude, pos.longitude);
            speedKmh = pos.speed > 0 ? pos.speed * 3.6 : 0.0;
          } else {
            pointToSend = LatLng(
              trip.driverLocation?.latitude ?? trip.originLocation.latitude,
              trip.driverLocation?.longitude ?? trip.originLocation.longitude,
            );
          }
        } catch (_) {
          pointToSend = LatLng(
            trip.driverLocation?.latitude ?? trip.originLocation.latitude,
            trip.driverLocation?.longitude ?? trip.originLocation.longitude,
          );
        }
      }

      await ref.read(driverActiveTripControllerProvider.notifier).sendLocation(
            tripId: trip.id,
            latitude: pointToSend.latitude,
            longitude: pointToSend.longitude,
            speedKmh: speedKmh,
          );
      ref.invalidate(tripLocationsProvider(trip.id));

      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Telemetría enviada (${pointToSend.latitude.toStringAsFixed(4)}, ${pointToSend.longitude.toStringAsFixed(4)})',
            ),
          ),
        );
      }
    } on TripTrackingApiException catch (e) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (!silent && mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTripAsync = ref.watch(driverActiveTripControllerProvider);
    final theme = Theme.of(context);

    return activeTripAsync.when(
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
                onPressed: () =>
                    ref.read(driverActiveTripControllerProvider.notifier).refresh(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      data: (trip) {
        _syncTelemetryTimer(trip);

        if (trip == null) {
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(driverActiveTripControllerProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 60),
                Icon(
                  Icons.local_shipping_outlined,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'No tenés un viaje activo',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Aceptá una carga desde la pestaña Ofertas para iniciar tu recorrido con seguimiento GPS en tiempo real.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        final origin = LatLng(
          trip.originLocation.latitude,
          trip.originLocation.longitude,
        );
        final destination = LatLng(
          trip.destinationLocation.latitude,
          trip.destinationLocation.longitude,
        );
        final truckPos = _currentSimulatedPoint ??
            (trip.driverLocation != null
                ? LatLng(
                    trip.driverLocation!.latitude,
                    trip.driverLocation!.longitude,
                  )
                : origin);

        // Antes de iniciar viaje con carga, trazamos ruta hacia el retiro; luego hacia destino
        final routeStart = trip.status.isHeadingToPickup ? truckPos : origin;
        final routeEnd = trip.status.isHeadingToPickup ? origin : destination;

        final routeAsync = ref.watch(
          routePreviewProvider(RouteEndpoints(routeStart, routeEnd)),
        );
        final trailAsync = ref.watch(tripLocationsProvider(trip.id));
        final trailPoints = (trailAsync.valueOrNull ?? const [])
            .map((p) => LatLng(p.location.latitude, p.location.longitude))
            .toList();

        final nextActionLabel = trip.status.nextActionLabel;

        return Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: truckPos,
                      initialZoom: 8.0,
                      onTap: (_, tapped) {
                        setState(() => _currentSimulatedPoint = tapped);
                      },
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
                            points: routeAsync.valueOrNull?.points ??
                                [routeStart, routeEnd],
                            strokeWidth: 4.0,
                            color: theme.colorScheme.primary,
                          ),
                          if (trailPoints.length >= 2)
                            Polyline(
                              points: trailPoints,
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
                            point: destination,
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
                            width: 42,
                            height: 42,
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
                                size: 20,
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
                                color:
                                    trip.status.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                trip.status.label,
                                style: TextStyle(
                                  color: trip.status.color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (routeAsync.valueOrNull != null)
                              Text(
                                '${routeAsync.valueOrNull!.formattedDistance} • ${routeAsync.valueOrNull!.formattedDuration}',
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      trip.loadTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${trip.companyName} • ${trip.truckPlate} • ${trip.currency} ${trip.agreedPrice.toStringAsFixed(2)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      trip.status.isHeadingToPickup
                          ? 'Próximo punto (Retiro): ${trip.originAddress}'
                          : 'Destino final: ${trip.destinationAddress}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: (trip.status.stepIndex + 1) / 6.0,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _sendDeviceOrSimulatedGps(
                                      trip,
                                      overridePoint: _currentSimulatedPoint,
                                    ),
                            icon: const Icon(Icons.my_location, size: 18),
                            label: const Text('Enviar GPS'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          selected: _autoTelemetryEnabled,
                          onSelected: (val) =>
                              setState(() => _autoTelemetryEnabled = val),
                          label: const Text('Auto GPS (12s)'),
                        ),
                      ],
                    ),
                    if (nextActionLabel != null) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _busy ? null : () => _advanceStage(trip),
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.arrow_forward_rounded),
                        label: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(nextActionLabel),
                        ),
                      ),
                    ],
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
