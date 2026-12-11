import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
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
              'Carga abierta al Top N cercano (${result.eligibleDriversCount} choferes elegibles)',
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
    final theme = Theme.of(context);
    final load = widget.load;
    final origin = LatLng(
      load.originLocation.latitude,
      load.originLocation.longitude,
    );
    final dest = LatLng(
      load.destinationLocation.latitude,
      load.destinationLocation.longitude,
    );

    final routeAsync = ref.watch(
      routePreviewProvider(RouteEndpoints(origin, dest)),
    );
    final candidatesAsync = ref.watch(loadCandidatesProvider(load.id));

    final canOffer = load.status == LoadStatus.published ||
        load.status == LoadStatus.matching;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle y Matching B2B'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 200,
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
                            points:
                                routeAsync.valueOrNull?.points ?? [origin, dest],
                            strokeWidth: 4.0,
                            color: theme.colorScheme.primary,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: origin,
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.trip_origin,
                              color: Colors.green.shade700,
                              size: 28,
                            ),
                          ),
                          Marker(
                            point: dest,
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.location_on,
                              color: Colors.red.shade700,
                              size: 32,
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
                      Text(
                        load.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Origen: ${load.originAddress}'),
                      Text('Destino: ${load.destinationAddress}'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Chip(label: Text(load.requiredCargoType.label)),
                          Chip(label: Text('${load.weightKg.toStringAsFixed(0)} kg')),
                          Chip(
                            label: Text(
                              '${load.currency} ${load.offeredPrice.toStringAsFixed(2)}',
                            ),
                          ),
                          if (routeAsync.valueOrNull != null)
                            Chip(
                              avatar: const Icon(Icons.route, size: 16),
                              label: Text(
                                '${routeAsync.valueOrNull!.formattedDistance} • ${routeAsync.valueOrNull!.formattedDuration}',
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (canOffer)
            FilledButton.icon(
              onPressed: _sendingOffer ? null : _openToTopN,
              icon: const Icon(Icons.campaign_rounded),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Abrir carga al Top N cercano (1° en aceptar gana)'),
              ),
            )
          else if (load.status == LoadStatus.assigned ||
              load.status == LoadStatus.inTransit)
            FilledButton.icon(
              onPressed: () => context.go('/company/map'),
              icon: const Icon(Icons.gps_fixed_rounded),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Seguir camión en Mapa en Vivo'),
              ),
            )
          else if (load.status == LoadStatus.delivered)
            _DeliveredRatingBanner(loadId: load.id),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Top N Camioneros Recomendados',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: () =>
                    ref.invalidate(loadCandidatesProvider(load.id)),
                icon: const Icon(Icons.refresh),
                tooltip: 'Recalcular ranking',
              ),
            ],
          ),
          const SizedBox(height: 8),
          candidatesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  err.toString(),
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
            ),
            data: (result) {
              if (result.candidates.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'No hay camioneros compatibles disponibles dentro de ${result.searchRadiusKm.toStringAsFixed(0)} km en este momento.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Radio aplicado: ${result.searchRadiusKm.toStringAsFixed(0)} km • ${result.totalCandidates} candidatos compatibles',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < result.candidates.length; i++)
                    _CandidateDriverCard(
                      rank: i + 1,
                      candidate: result.candidates[i],
                      canOffer: canOffer && !_sendingOffer,
                      onSendOffer: () =>
                          _sendDirectedOffer(result.candidates[i]),
                    ),
                ],
              );
            },
          ),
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
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  child: Text('#$rank', style: const TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate.driverName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${candidate.truckBrand} ${candidate.truckModel} • ${candidate.plateNumber}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade700.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Match ${candidate.matchPercent}%',
                    style: TextStyle(
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded,
                        size: 18, color: Colors.amber.shade700),
                    const SizedBox(width: 4),
                    Text(
                      '${candidate.bayesianRating.toStringAsFixed(2)} '
                      '(${candidate.ratingCount} reseñas)',
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.near_me_outlined, size: 16),
                    const SizedBox(width: 4),
                    Text('${candidate.distanceKm.toStringAsFixed(1)} km del retiro'),
                  ],
                ),
              ],
            ),
            if (canOffer) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: onSendOffer,
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Enviar oferta dirigida'),
                ),
              ),
            ],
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
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Calificar viaje'),
            ),
          );
        }
        return Card(
          color: Colors.green.shade50,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green.shade700),
                const SizedBox(width: 10),
                Text(
                  'Ya calificaste a ${trip.driverName}: ${trip.myGivenScore ?? '-'}/5 ★',
                  style: TextStyle(
                    color: Colors.green.shade900,
                    fontWeight: FontWeight.w600,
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
