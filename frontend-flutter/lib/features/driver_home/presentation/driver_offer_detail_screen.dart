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
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/features/driver_home/data/driver_operations_repository.dart';
import 'package:truck_see/features/driver_home/domain/driver_offer_models.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';
import 'package:truck_see/features/tracking/presentation/tracking_controllers.dart';

class DriverOfferDetailScreen extends ConsumerStatefulWidget {
  const DriverOfferDetailScreen({
    required this.offer,
    super.key,
  });

  final DriverOffer offer;

  @override
  ConsumerState<DriverOfferDetailScreen> createState() =>
      _DriverOfferDetailScreenState();
}

class _DriverOfferDetailScreenState
    extends ConsumerState<DriverOfferDetailScreen> {
  bool _accepting = false;

  Future<void> _acceptTrip() async {
    setState(() => _accepting = true);
    try {
      final trip = await ref
          .read(driverOffersControllerProvider.notifier)
          .acceptLoad(widget.offer.loadId);
      ref.invalidate(driverActiveTripControllerProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '¡Viaje reservado! ${trip.loadTitle} (${trip.truckPlate})',
            ),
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
      if (mounted) setState(() => _accepting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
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
    final routeInfo = routeAsync.valueOrNull;
    final formattedPrice =
        AppFormatters.currency(offer.currency, offer.offeredPrice);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de carga'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                FareHeroCard(
                  caption: 'Tarifa total',
                  formattedPrice: formattedPrice,
                  subtitle:
                      '${offer.title} · Sin comisiones ocultas',
                  badge: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      offer.isDirected ? 'Oferta directa' : 'Top N cercano',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                              originTitle: offer.originAddress,
                              originSubtitle:
                                  'Retiro: ${AppFormatters.pickupWindow(offer.pickupWindowStart, offer.pickupWindowEnd)}',
                              destinationTitle: offer.destinationAddress,
                              destinationSubtitle:
                                  'Entrega en destino acordado',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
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
                              icon: offer.requiredCargoType.icon,
                              label: 'Unidad requerida',
                              value: offer.requiredCargoType.label,
                            ),
                            ShipmentSpecItem(
                              icon: Icons.scale_outlined,
                              label: 'Peso',
                              value: AppFormatters.weight(offer.weightKg),
                            ),
                            ShipmentSpecItem(
                              icon: Icons.view_in_ar_outlined,
                              label: 'Volumen',
                              value: offer.volumeM3 != null
                                  ? '${offer.volumeM3!.toStringAsFixed(1)} m³'
                                  : 'No especificado',
                            ),
                            ShipmentSpecItem(
                              icon: Icons.near_me_outlined,
                              label: 'Al punto de retiro',
                              value: offer.distanceToPickupKm != null
                                  ? '${offer.distanceToPickupKm!.toStringAsFixed(1)} km'
                                  : 'Según GPS',
                            ),
                          ],
                        ),
                        if (offer.description != null &&
                            offer.description!.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.plumTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              offer.description!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.plumSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        color: AppTheme.magentaAccent,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Reserva al instante con asignación atómica verificada por TruckSee.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.plumDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Barra inferior fija con CTA principal
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceWhite,
              border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _accepting ? null : _acceptTrip,
                  icon: _accepting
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
                  label: Text('Aceptar viaje por $formattedPrice'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
