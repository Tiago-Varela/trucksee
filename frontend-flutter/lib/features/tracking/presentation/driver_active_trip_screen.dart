import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/utils/formatters.dart';
import 'package:truck_see/core/widgets/state_views.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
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
  static const _milestones = <TripStatus>[
    TripStatus.accepted,
    TripStatus.enRouteToPickup,
    TripStatus.atPickup,
    TripStatus.inTransit,
    TripStatus.atDropoff,
    TripStatus.completed,
  ];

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
              'GPS enviado (${pointToSend.latitude.toStringAsFixed(4)}, ${pointToSend.longitude.toStringAsFixed(4)})',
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

    return activeTripAsync.when(
      loading: () => const SafeArea(child: LoadingSkeletonList(itemCount: 2)),
      error: (err, _) => ErrorStateView(
        message: err.toString(),
        onRetry: () =>
            ref.read(driverActiveTripControllerProvider.notifier).refresh(),
      ),
      data: (trip) {
        _syncTelemetryTimer(trip);

        if (trip == null) {
          return SafeArea(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(driverActiveTripControllerProvider.notifier)
                  .refresh(),
              child: ListView(
                children: [
                  const SizedBox(height: 40),
                  EmptyStateView(
                    icon: Icons.local_shipping_outlined,
                    title: 'No tenés un viaje en curso',
                    message:
                        'Explorá las cargas disponibles y reservá un flete para activar el seguimiento GPS y control de etapas.',
                    actionLabel: 'Ver cargas disponibles',
                    onAction: () => context.go('/driver/home'),
                  ),
                ],
              ),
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

        final routeStart = trip.status.isHeadingToPickup ? truckPos : origin;
        final routeEnd = trip.status.isHeadingToPickup ? origin : destination;

        final routeInfo = ref
            .watch(routePreviewProvider(RouteEndpoints(routeStart, routeEnd)))
            .valueOrNull;
        final trailPoints = (ref.watch(tripLocationsProvider(trip.id)).valueOrNull ??
                const [])
            .map((p) => LatLng(p.location.latitude, p.location.longitude))
            .toList();

        final nextActionLabel = trip.status.nextActionLabel;

        return SafeArea(
          child: Column(
            children: [
              // Encabezado limpio estilo referencia "Viaje en curso"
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
                            'Viaje en curso',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '${trip.originAddress} → ${trip.destinationAddress}',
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
                    StatusPill.success(trip.status.label, showDot: true),
                  ],
                ),
              ),
              const Divider(),
              // Mapa interactivo superior
              Expanded(
                flex: 5,
                child: Stack(
                  children: [
                    FlutterMap(
                      options: MapOptions(
                        initialCenter: truckPos,
                        initialZoom: 8.0,
                        onTap: (_, tapped) =>
                            setState(() => _currentSimulatedPoint = tapped),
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
                                  routeInfo?.points ?? [routeStart, routeEnd],
                              strokeWidth: 4.5,
                              color: AppTheme.magentaAccent,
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
                              child: const Icon(
                                Icons.trip_origin,
                                color: AppTheme.plumDark,
                                size: 26,
                              ),
                            ),
                            Marker(
                              point: destination,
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
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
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
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: FloatingActionButton.small(
                        heroTag: 'send_trip_gps',
                        backgroundColor: AppTheme.surfaceWhite,
                        foregroundColor: AppTheme.magentaAccent,
                        onPressed: _busy
                            ? null
                            : () => _sendDeviceOrSimulatedGps(
                                  trip,
                                  overridePoint: _currentSimulatedPoint,
                                ),
                        tooltip: 'Enviar posición GPS',
                        child: const Icon(Icons.my_location_rounded),
                      ),
                    ),
                  ],
                ),
              ),
              // Panel inferior de progreso, hitos y acción principal
              Expanded(
                flex: 6,
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.surfaceWhite,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                    border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  trip.status.isHeadingToPickup
                                      ? 'RUMBO AL RETIRO'
                                      : 'RUMBO A DESTINO',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  routeInfo != null
                                      ? '${routeInfo.formattedDuration} · ${routeInfo.formattedDistance}'
                                      : trip.loadTitle,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusPill.plum(
                            AppFormatters.currency(
                              trip.currency,
                              trip.agreedPrice,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (trip.status.stepIndex + 1) / 6.0,
                          minHeight: 7,
                          backgroundColor: AppTheme.plumSoft,
                          color: AppTheme.magentaAccent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${trip.loadTitle} · ${trip.companyName} (${trip.truckPlate})',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Hitos verticales
                      for (var i = 0; i < _milestones.length; i++)
                        _MilestoneRow(
                          label: _milestones[i].label,
                          isDone: i < trip.status.stepIndex,
                          isCurrent: i == trip.status.stepIndex,
                        ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _sendDeviceOrSimulatedGps(
                                      trip,
                                      overridePoint: _currentSimulatedPoint,
                                    ),
                            icon: const Icon(Icons.my_location_rounded, size: 16),
                            label: const Text('Enviar GPS'),
                          ),
                          FilterChip(
                            selected: _autoTelemetryEnabled,
                            onSelected: (val) =>
                                setState(() => _autoTelemetryEnabled = val),
                            label: const Text('Auto GPS (12s)'),
                          ),
                        ],
                      ),
                      if (nextActionLabel != null) ...[
                        const SizedBox(height: 14),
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
                          iconAlignment: IconAlignment.end,
                          label: Text(nextActionLabel),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.plumTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.support_agent_rounded,
                              size: 18,
                              color: AppTheme.magentaAccent,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '¿Necesitás ayuda en ruta? Soporte 24/7 disponible.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.plumDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.label,
    required this.isDone,
    required this.isCurrent,
  });

  final String label;
  final bool isDone;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final iconColor = isDone
        ? AppTheme.plumDark
        : isCurrent
            ? AppTheme.magentaAccent
            : AppTheme.borderSubtle;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isDone
                ? Icons.check_circle_rounded
                : isCurrent
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: iconColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                color: isDone || isCurrent
                    ? AppTheme.textPrimary
                    : AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
