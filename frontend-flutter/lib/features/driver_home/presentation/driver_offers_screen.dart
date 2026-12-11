import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/core/models/logistics_types.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/utils/formatters.dart';
import 'package:truck_see/core/widgets/brand_hero_header.dart';
import 'package:truck_see/core/widgets/logistics_load_card.dart';
import 'package:truck_see/core/widgets/state_views.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/features/driver_home/data/driver_operations_repository.dart';
import 'package:truck_see/features/driver_home/domain/driver_offer_models.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';

class DriverOffersScreen extends ConsumerStatefulWidget {
  const DriverOffersScreen({super.key});

  @override
  ConsumerState<DriverOffersScreen> createState() => _DriverOffersScreenState();
}

class _DriverOffersScreenState extends ConsumerState<DriverOffersScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _onlyDirected = false;
  CargoType? _cargoFilter;
  bool _togglingStatus = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _goOnline() async {
    setState(() => _togglingStatus = true);
    try {
      await ref
          .read(driverProfileControllerProvider.notifier)
          .setAvailability(true);
      await ref.read(driverOffersControllerProvider.notifier).refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ahora estás EN LÍNEA y visible')),
        );
      }
    } on DriverApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingStatus = false);
    }
  }

  List<DriverOffer> _applyFilters(List<DriverOffer> offers) {
    final q = _searchQuery.trim().toLowerCase();
    return offers.where((offer) {
      if (_onlyDirected && !offer.isDirected) return false;
      if (_cargoFilter != null && offer.requiredCargoType != _cargoFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return offer.title.toLowerCase().contains(q) ||
          offer.originAddress.toLowerCase().contains(q) ||
          offer.destinationAddress.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final offersAsync = ref.watch(driverOffersControllerProvider);
    final profileAsync = ref.watch(driverProfileControllerProvider);
    final availability =
        profileAsync.valueOrNull?.availabilityStatus ?? 'OFFLINE';

    return Column(
      children: [
        BrandHeroHeader(
          roleTag: 'PARA TRANSPORTISTAS',
          title: 'Tu próxima carga,\na un viaje de distancia.',
          trailing: InkWell(
            onTap: () => context.go('/driver/map'),
            borderRadius: BorderRadius.circular(20),
            child: switch (availability) {
              'AVAILABLE' => StatusPill.success('En línea', showDot: true),
              'ON_TRIP' => StatusPill.warning('En viaje', showDot: true),
              _ => StatusPill(
                  label: 'Offline',
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  showDot: true,
                ),
            },
          ),
          bottom: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: '¿A dónde vas? Buscá origen, destino o carga...',
              filled: true,
              fillColor: AppTheme.surfaceWhite,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppTheme.magentaAccent,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : IconButton(
                      onPressed: () => ref
                          .read(driverOffersControllerProvider.notifier)
                          .refresh(),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: AppTheme.magentaAccent,
                      ),
                      tooltip: 'Actualizar ofertas',
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppTheme.magentaBright,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        // Filtros horizontales
        SizedBox(
          height: 52,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            scrollDirection: Axis.horizontal,
            children: [
              FilterChip(
                selected: !_onlyDirected && _cargoFilter == null,
                onSelected: (_) => setState(() {
                  _onlyDirected = false;
                  _cargoFilter = null;
                }),
                label: const Text('Todas'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: _onlyDirected,
                onSelected: (v) => setState(() => _onlyDirected = v),
                label: const Text('Oferta directa'),
              ),
              for (final type in CargoType.values) ...[
                const SizedBox(width: 8),
                FilterChip(
                  selected: _cargoFilter == type,
                  onSelected: (v) =>
                      setState(() => _cargoFilter = v ? type : null),
                  label: Text(type.label),
                ),
              ],
            ],
          ),
        ),
        if (availability == 'OFFLINE')
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.plumSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.magentaAccent.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.sensors_off_rounded,
                    color: AppTheme.magentaAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Estás fuera de línea. Activá tu disponibilidad para recibir cargas del Top N.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _togglingStatus ? null : _goOnline,
                    child: const Text('Activar'),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: offersAsync.when(
            loading: () => const LoadingSkeletonList(),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () =>
                  ref.read(driverOffersControllerProvider.notifier).refresh(),
            ),
            data: (allOffers) {
              final filtered = _applyFilters(allOffers);
              if (filtered.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(driverOffersControllerProvider.notifier)
                      .refresh(),
                  child: ListView(
                    children: [
                      EmptyStateView(
                        icon: Icons.local_shipping_outlined,
                        title: allOffers.isEmpty
                            ? 'Sin cargas disponibles ahora'
                            : 'Sin resultados para este filtro',
                        message: allOffers.isEmpty
                            ? 'Verificá estar En Línea, tener tu unidad activa y tu GPS actualizado en la pestaña Mapa GPS.'
                            : 'Probá limpiando los filtros o la búsqueda.',
                        actionLabel:
                            allOffers.isEmpty ? 'Ir a Mapa GPS' : 'Limpiar filtros',
                        onAction: () {
                          if (allOffers.isEmpty) {
                            context.go('/driver/map');
                          } else {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _onlyDirected = false;
                              _cargoFilter = null;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(driverOffersControllerProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Cargas para ti',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${filtered.length} disponibles',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      );
                    }
                    final offer = filtered[index - 1];
                    return _DriverOfferListCard(
                      offer: offer,
                      onTap: () => context.push(
                        '/driver/home/offer/${offer.loadId}',
                        extra: offer,
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DriverOfferListCard extends ConsumerWidget {
  const _DriverOfferListCard({
    required this.offer,
    required this.onTap,
  });

  final DriverOffer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final origin = LatLng(
      offer.originLocation.latitude,
      offer.originLocation.longitude,
    );
    final dest = LatLng(
      offer.destinationLocation.latitude,
      offer.destinationLocation.longitude,
    );
    final routeInfo = ref
        .watch(routePreviewProvider(RouteEndpoints(origin, dest)))
        .valueOrNull;

    final distanceParts = <String>[
      if (offer.distanceToPickupKm != null)
        'A ${offer.distanceToPickupKm!.toStringAsFixed(1)} km',
      if (routeInfo != null)
        '${routeInfo.formattedDistance} · ${routeInfo.formattedDuration}',
    ];

    return LogisticsLoadCard(
      badge: offer.isDirected
          ? StatusPill.plum('OFERTA DIRECTA', icon: Icons.bolt_rounded)
          : StatusPill(
              label: 'TOP N CERCANO',
              foregroundColor: AppTheme.infoText,
              backgroundColor: AppTheme.infoSoft,
            ),
      formattedPrice: AppFormatters.currency(offer.currency, offer.offeredPrice),
      priceCaption: 'Tarifa total',
      title: offer.title,
      originAddress: offer.originAddress,
      pickupLabel:
          AppFormatters.pickupWindow(offer.pickupWindowStart, offer.pickupWindowEnd),
      destinationAddress: offer.destinationAddress,
      cargoIcon: offer.requiredCargoType.icon,
      cargoLabel: offer.requiredCargoType.label,
      weightLabel: AppFormatters.weight(offer.weightKg),
      distanceLabel: distanceParts.isNotEmpty ? distanceParts.join(' · ') : null,
      onTap: onTap,
    );
  }
}
