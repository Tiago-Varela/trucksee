import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/utils/formatters.dart';
import 'package:truck_see/core/widgets/fare_hero_card.dart';
import 'package:truck_see/core/widgets/route_timeline.dart';
import 'package:truck_see/core/widgets/shipment_specs_grid.dart';
import 'package:truck_see/core/widgets/state_views.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/features/company_loads/data/matching_repository.dart';
import 'package:truck_see/features/company_loads/domain/load_models.dart';
import 'package:truck_see/features/company_loads/domain/matching_models.dart';
import 'package:truck_see/features/company_loads/presentation/company_loads_controller.dart';
import 'package:truck_see/features/ratings/presentation/rate_trip_dialog.dart';
import 'package:truck_see/features/ratings/presentation/ratings_controller.dart';

class LoadDetailMatchingScreen extends ConsumerStatefulWidget {
  const LoadDetailMatchingScreen({
    required this.load,
    super.key,
  });

  final LoadItem load;

  @override
  ConsumerState<LoadDetailMatchingScreen> createState() =>
      _LoadDetailMatchingScreenState();
}

class _LoadDetailMatchingScreenState
    extends ConsumerState<LoadDetailMatchingScreen> {
  bool _sendingOffer = false;

  Future<void> _sendDirectedOffer(CandidateDriver candidate) async {
    setState(() => _sendingOffer = true);
    try {
      await ref.read(matchingRepositoryProvider).sendDirectedOffer(
            loadId: widget.load.id,
            driverId: candidate.driverId,
          );
      ref.invalidate(companyLoadsControllerProvider);
      ref.invalidate(loadCandidatesProvider(widget.load.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Oferta directa enviada a ${candidate.driverName}'),
          ),
        );
      }
    } on MatchingApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingOffer = false);
    }
  }

  Future<void> _openToTopN() async {
    setState(() => _sendingOffer = true);
    try {
      final result =
          await ref.read(matchingRepositoryProvider).openToTopN(widget.load.id);
      ref.invalidate(companyLoadsControllerProvider);
      ref.invalidate(loadCandidatesProvider(widget.load.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Carga abierta al Top N cercano (${result.eligibleDriversCount} transportistas elegibles)',
            ),
          ),
        );
      }
    } on MatchingApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingOffer = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final load = widget.load;
    final origin = LatLng(
      load.originLocation.latitude,
      load.originLocation.longitude,
    );
    final dest = LatLng(
      load.destinationLocation.latitude,
      load.destinationLocation.longitude,
    );

    final routeInfo = ref
        .watch(routePreviewProvider(RouteEndpoints(origin, dest)))
        .valueOrNull;
    final candidatesAsync = ref.watch(loadCandidatesProvider(load.id));

    final canOffer = load.status == LoadStatus.published ||
        load.status == LoadStatus.matching;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de publicación'),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(loadCandidatesProvider(load.id)),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Recalcular candidatos',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          FareHeroCard(
            caption: 'Tarifa ofrecida',
            formattedPrice:
                AppFormatters.currency(load.currency, load.offeredPrice),
            subtitle: load.title,
            badge: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                load.status.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Itinerario + Mapa OSRM
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 170,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(
                        (origin.latitude + dest.latitude) / 2,
                        (origin.longitude + dest.longitude) / 2,
                      ),
                      initialZoom: 6.0,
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
                            strokeWidth: 4.0,
                            color: AppTheme.magentaAccent,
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
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Itinerario',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          if (routeInfo != null)
                            StatusPill.plum(
                              '${routeInfo.formattedDistance} · ${routeInfo.formattedDuration}',
                              icon: Icons.route_rounded,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      RouteTimeline(
                        originTitle: load.originAddress,
                        originSubtitle:
                            'Retiro: ${AppFormatters.pickupWindow(load.pickupWindowStart, load.pickupWindowEnd)}',
                        destinationTitle: load.destinationAddress,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Detalles del envío
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Detalles del envío',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ShipmentSpecsGrid(
                    items: [
                      ShipmentSpecItem(
                        icon: load.requiredCargoType.icon,
                        label: 'Unidad requerida',
                        value: load.requiredCargoType.label,
                      ),
                      ShipmentSpecItem(
                        icon: Icons.scale_outlined,
                        label: 'Peso',
                        value: AppFormatters.weight(load.weightKg),
                      ),
                      ShipmentSpecItem(
                        icon: Icons.view_in_ar_outlined,
                        label: 'Volumen',
                        value: load.volumeM3 != null
                            ? '${load.volumeM3!.toStringAsFixed(1)} m³'
                            : 'No especificado',
                      ),
                      ShipmentSpecItem(
                        icon: Icons.schedule_rounded,
                        label: 'Estado',
                        value: load.status.label,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (canOffer)
            OutlinedButton.icon(
              onPressed: _sendingOffer ? null : _openToTopN,
              icon: const Icon(Icons.campaign_rounded, size: 19),
              label: const Text('Abrir carga al Top N cercano (1° en aceptar)'),
            )
          else if (load.status == LoadStatus.assigned ||
              load.status == LoadStatus.inTransit)
            FilledButton.icon(
              onPressed: () => context.go('/company/map'),
              icon: const Icon(Icons.arrow_forward_rounded),
              iconAlignment: IconAlignment.end,
              label: const Text('Seguir camión en Mapa en Vivo'),
            )
          else if (load.status == LoadStatus.delivered)
            _DeliveredRatingBanner(loadId: load.id),
          if (canOffer) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Transportistas recomendados',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                candidatesAsync.maybeWhen(
                  data: (res) => Text(
                    '${res.totalCandidates} disponibles',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            candidatesAsync.when(
              loading: () => const LoadingSkeletonList(itemCount: 2),
              error: (err, _) => ErrorStateView(
                message: err.toString(),
                onRetry: () => ref.invalidate(loadCandidatesProvider(load.id)),
              ),
              data: (result) {
                if (result.candidates.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.person_search_rounded,
                    title: 'Sin transportistas compatibles cerca',
                    message:
                        'No encontramos unidades disponibles dentro de ${result.searchRadiusKm.toStringAsFixed(0)} km en este momento.',
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Ranking por cercanía + reputación Bayesiana · Radio ${result.searchRadiusKm.toStringAsFixed(0)} km',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    for (var i = 0; i < result.candidates.length; i++)
                      _CandidateDriverCard(
                        rank: i + 1,
                        candidate: result.candidates[i],
                        canOffer: !_sendingOffer,
                        onSendOffer: () =>
                            _sendDirectedOffer(result.candidates[i]),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _CandidateDriverCard extends StatelessWidget {
  const _CandidateDriverCard({
    required this.rank,
    required this.candidate,
    required this.canOffer,
    required this.onSendOffer,
  });

  final int rank;
  final CandidateDriver candidate;
  final bool canOffer;
  final VoidCallback onSendOffer;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.plumDark,
                  foregroundColor: Colors.white,
                  child: Text(
                    '#$rank',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate.driverName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${candidate.truckBrand} ${candidate.truckModel} · ${candidate.plateNumber}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill.success('Match ${candidate.matchPercent}%'),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                StatusPill(
                  label:
                      '${candidate.bayesianRating.toStringAsFixed(2)} (${candidate.ratingCount})',
                  foregroundColor: AppTheme.warningText,
                  backgroundColor: AppTheme.warningSoft,
                  icon: Icons.star_rounded,
                ),
                StatusPill.plum(
                  'A ${candidate.distanceKm.toStringAsFixed(1)} km',
                  icon: Icons.near_me_outlined,
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: canOffer ? onSendOffer : null,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              iconAlignment: IconAlignment.end,
              label: const Text('Seleccionar transportista'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeliveredRatingBanner extends ConsumerWidget {
  const _DeliveredRatingBanner({required this.loadId});

  final String loadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completedAsync = ref.watch(completedTripByLoadProvider(loadId));
    return completedAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const SizedBox.shrink(),
      data: (trip) {
        if (trip == null) return const SizedBox.shrink();
        if (trip.canRate) {
          return FilledButton.icon(
            onPressed: () async {
              final rated = await showRateTripDialog(
                context: context,
                tripId: trip.tripId,
                counterpartName: trip.driverName,
                loadTitle: trip.loadTitle,
              );
              if (rated && context.mounted) {
                ref.invalidate(completedTripByLoadProvider(loadId));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('¡Calificación registrada correctamente!'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.star_rate_rounded),
            label: const Text('Calificar viaje'),
          );
        }
        return Card(
          color: AppTheme.successSoft,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: AppTheme.successText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ya calificaste a ${trip.driverName}: ${trip.myGivenScore ?? '-'}/5 ★',
                    style: const TextStyle(
                      color: AppTheme.successText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
