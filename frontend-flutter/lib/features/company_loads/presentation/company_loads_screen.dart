import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/utils/formatters.dart';
import 'package:truck_see/core/widgets/brand_hero_header.dart';
import 'package:truck_see/core/widgets/logistics_load_card.dart';
import 'package:truck_see/core/widgets/state_views.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/features/company_loads/domain/load_models.dart';
import 'package:truck_see/features/company_loads/presentation/company_loads_controller.dart';

enum _LoadFilter { all, open, active, delivered }

class CompanyLoadsScreen extends ConsumerStatefulWidget {
  const CompanyLoadsScreen({super.key});

  @override
  ConsumerState<CompanyLoadsScreen> createState() => _CompanyLoadsScreenState();
}

class _CompanyLoadsScreenState extends ConsumerState<CompanyLoadsScreen> {
  _LoadFilter _filter = _LoadFilter.all;

  List<LoadItem> _applyFilter(List<LoadItem> loads) {
    return switch (_filter) {
      _LoadFilter.all => loads,
      _LoadFilter.open => loads
          .where((l) =>
              l.status == LoadStatus.published ||
              l.status == LoadStatus.matching)
          .toList(),
      _LoadFilter.active => loads
          .where((l) =>
              l.status == LoadStatus.assigned ||
              l.status == LoadStatus.inTransit)
          .toList(),
      _LoadFilter.delivered =>
        loads.where((l) => l.status == LoadStatus.delivered).toList(),
    };
  }

  StatusPill _buildStatusPill(LoadStatus status) {
    return switch (status) {
      LoadStatus.published => StatusPill(
          label: status.label,
          foregroundColor: AppTheme.infoText,
          backgroundColor: AppTheme.infoSoft,
        ),
      LoadStatus.matching => StatusPill.plum(status.label),
      LoadStatus.assigned => StatusPill.warning(status.label, showDot: true),
      LoadStatus.inTransit => StatusPill.success(status.label, showDot: true),
      LoadStatus.delivered => StatusPill.success(status.label),
      LoadStatus.cancelled => const StatusPill(
          label: 'Cancelada',
          foregroundColor: AppTheme.dangerText,
          backgroundColor: AppTheme.dangerSoft,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final loadsAsync = ref.watch(companyLoadsControllerProvider);

    return Column(
      children: [
        BrandHeroHeader(
          roleTag: 'PARA EMPRESAS',
          title: 'Tus cargas,\nen buenas manos.',
          trailing: IconButton(
            onPressed: () =>
                ref.read(companyLoadsControllerProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Actualizar publicaciones',
          ),
          bottom: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.go('/company/publish'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.magentaBright,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              iconAlignment: IconAlignment.end,
              label: const Text('+ Publicar nueva carga'),
            ),
          ),
        ),
        Expanded(
          child: loadsAsync.when(
            loading: () => const LoadingSkeletonList(),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () =>
                  ref.read(companyLoadsControllerProvider.notifier).refresh(),
            ),
            data: (allLoads) {
              final activeCount = allLoads
                  .where((l) =>
                      l.status != LoadStatus.delivered &&
                      l.status != LoadStatus.cancelled)
                  .length;
              final matchingCount = allLoads
                  .where((l) =>
                      l.status == LoadStatus.published ||
                      l.status == LoadStatus.matching)
                  .length;
              final inProgressCount = allLoads
                  .where((l) =>
                      l.status == LoadStatus.assigned ||
                      l.status == LoadStatus.inTransit)
                  .length;

              final filtered = _applyFilter(allLoads);

              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(companyLoadsControllerProvider.notifier).refresh(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  children: [
                    // Resumen KPI
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 8,
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              _KpiTile(
                                value: '$activeCount',
                                label: 'Cargas activas',
                              ),
                              const VerticalDivider(width: 1),
                              _KpiTile(
                                value: '$matchingCount',
                                label: 'En búsqueda',
                              ),
                              const VerticalDivider(width: 1),
                              _KpiTile(
                                value: '$inProgressCount',
                                label: 'Viajes en curso',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            selected: _filter == _LoadFilter.all,
                            onSelected: (_) =>
                                setState(() => _filter = _LoadFilter.all),
                            label: const Text('Todas'),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            selected: _filter == _LoadFilter.open,
                            onSelected: (_) =>
                                setState(() => _filter = _LoadFilter.open),
                            label: const Text('En búsqueda'),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            selected: _filter == _LoadFilter.active,
                            onSelected: (_) =>
                                setState(() => _filter = _LoadFilter.active),
                            label: const Text('En curso'),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            selected: _filter == _LoadFilter.delivered,
                            onSelected: (_) =>
                                setState(() => _filter = _LoadFilter.delivered),
                            label: const Text('Entregadas'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Mis publicaciones',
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
                          '${filtered.length} cargas',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (filtered.isEmpty)
                      EmptyStateView(
                        icon: Icons.inventory_2_outlined,
                        title: allLoads.isEmpty
                            ? 'Aún no publicaste cargas'
                            : 'No hay cargas en este filtro',
                        message: allLoads.isEmpty
                            ? 'Publicá tu primer envío seleccionando origen y destino en el mapa.'
                            : 'Cambiá el filtro para ver el resto de tus publicaciones.',
                        actionLabel:
                            allLoads.isEmpty ? 'Publicar primera carga' : null,
                        onAction: allLoads.isEmpty
                            ? () => context.go('/company/publish')
                            : null,
                      )
                    else
                      for (final load in filtered) ...[
                        LogisticsLoadCard(
                          badge: _buildStatusPill(load.status),
                          formattedPrice: AppFormatters.currency(
                            load.currency,
                            load.offeredPrice,
                          ),
                          priceCaption: 'Tarifa ofrecida',
                          title: load.title,
                          originAddress: load.originAddress,
                          pickupLabel: AppFormatters.pickupWindow(
                            load.pickupWindowStart,
                            load.pickupWindowEnd,
                          ),
                          destinationAddress: load.destinationAddress,
                          cargoIcon: load.requiredCargoType.icon,
                          cargoLabel: load.requiredCargoType.label,
                          weightLabel: AppFormatters.weight(load.weightKg),
                          onTap: () => context.push(
                            '/company/loads/${load.id}',
                            extra: load,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.plumDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
