import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/features/driver_home/data/driver_operations_repository.dart';
import 'package:truck_see/features/driver_home/domain/driver_offer_models.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';
import 'package:truck_see/features/tracking/presentation/tracking_controllers.dart';

class DriverOffersScreen extends ConsumerStatefulWidget {
  const DriverOffersScreen({super.key});

  @override
  ConsumerState<DriverOffersScreen> createState() => _DriverOffersScreenState();
}

class _DriverOffersScreenState extends ConsumerState<DriverOffersScreen> {
  String? _acceptingLoadId;

  Future<void> _acceptOffer(DriverOffer offer) async {
    setState(() => _acceptingLoadId = offer.loadId);
    try {
      final trip = await ref
          .read(driverOffersControllerProvider.notifier)
          .acceptLoad(offer.loadId);
      ref.invalidate(driverActiveTripControllerProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Viaje aceptado! ${trip.loadTitle} (${trip.truckPlate})'),
          ),
        );
        context.go('/driver/trip');
      }
    } on DriverApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _acceptingLoadId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offersAsync = ref.watch(driverOffersControllerProvider);
    final theme = Theme.of(context);

    return offersAsync.when(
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
                    ref.read(driverOffersControllerProvider.notifier).refresh(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      data: (offers) {
        if (offers.isEmpty) {
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(driverOffersControllerProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 60),
                Icon(
                  Icons.local_offer_outlined,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Sin ofertas disponibles ahora',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Asegurate de estar EN LÍNEA, tener tu camión activo y haber actualizado tu ubicación GPS en la pestaña Mapa.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(driverOffersControllerProvider.notifier).refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: offers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _DriverOfferCard(
              offer: offers[index],
              isAccepting: _acceptingLoadId == offers[index].loadId,
              onAccept: () => _acceptOffer(offers[index]),
            ),
          ),
        );
      },
    );
  }
}

class _DriverOfferCard extends ConsumerWidget {
  const _DriverOfferCard({
    required this.offer,
    required this.isAccepting,
    required this.onAccept,
  });

  final DriverOffer offer;
  final bool isAccepting;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final origin = LatLng(
      offer.originLocation.latitude,
      offer.originLocation.longitude,
    );
    final dest = LatLng(
      offer.destinationLocation.latitude,
      offer.destinationLocation.longitude,
    );
    final routeAsync = ref.watch(
      routePreviewProvider(RouteEndpoints(origin, dest)),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 150,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(
                  (origin.latitude + dest.latitude) / 2,
                  (origin.longitude + dest.longitude) / 2,
                ),
                initialZoom: 5.8,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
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
                      points: routeAsync.valueOrNull?.points ?? [origin, dest],
                      strokeWidth: 3.5,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: origin,
                      width: 30,
                      height: 30,
                      child: Icon(
                        Icons.trip_origin,
                        color: Colors.green.shade700,
                        size: 24,
                      ),
                    ),
                    Marker(
                      point: dest,
                      width: 30,
                      height: 30,
                      child: Icon(
                        Icons.location_on,
                        color: Colors.red.shade700,
                        size: 28,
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
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: offer.isDirected
                            ? Colors.orange.shade800
                            : theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        offer.isDirected ? 'OFERTA DIRECTA' : 'TOP N CERCANO',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${offer.currency} ${offer.offeredPrice.toStringAsFixed(2)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  offer.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text('Retiro: ${offer.originAddress}'),
                Text('Destino: ${offer.destinationAddress}'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (offer.distanceToPickupKm != null)
                      Chip(
                        avatar: const Icon(Icons.near_me_outlined, size: 15),
                        label: Text(
                          'A ${offer.distanceToPickupKm!.toStringAsFixed(1)} km del retiro',
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    if (routeAsync.valueOrNull != null)
                      Chip(
                        avatar: const Icon(Icons.route, size: 15),
                        label: Text(
                          'Viaje: ${routeAsync.valueOrNull!.formattedDistance} (${routeAsync.valueOrNull!.formattedDuration})',
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    Chip(
                      label: Text('${offer.weightKg.toStringAsFixed(0)} kg'),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isAccepting ? null : onAccept,
                    icon: isAccepting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('Aceptar Viaje'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
