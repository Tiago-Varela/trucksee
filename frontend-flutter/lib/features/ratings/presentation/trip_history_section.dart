import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/utils/formatters.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/features/ratings/domain/rating_models.dart';
import 'package:truck_see/features/ratings/presentation/rate_trip_dialog.dart';
import 'package:truck_see/features/ratings/presentation/ratings_controller.dart';

class TripHistorySection extends ConsumerWidget {
  const TripHistorySection({
    required this.isCompanyView,
    super.key,
  });

  final bool isCompanyView;

  Future<void> _openRating(
    BuildContext context,
    WidgetRef ref,
    TripHistoryItem item,
  ) async {
    final rated = await showRateTripDialog(
      context: context,
      tripId: item.tripId,
      counterpartName: isCompanyView ? item.driverName : item.companyName,
      loadTitle: item.loadTitle,
    );
    if (rated && context.mounted) {
      ref.invalidate(completedTripByLoadProvider(item.loadId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Gracias! Tu calificación fue registrada.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(tripHistoryControllerProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.plumSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    size: 18,
                    color: AppTheme.magentaAccent,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Historial de Viajes',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(tripHistoryControllerProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  tooltip: 'Actualizar historial',
                ),
              ],
            ),
            const SizedBox(height: 8),
            historyAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Text(
                err.toString(),
                style: const TextStyle(color: AppTheme.dangerText),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'Todavía no tenés viajes completados.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final item in items)
                      _HistoryItemTile(
                        item: item,
                        isCompanyView: isCompanyView,
                        onRate: () => _openRating(context, ref, item),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryItemTile extends StatelessWidget {
  const _HistoryItemTile({
    required this.item,
    required this.isCompanyView,
    required this.onRate,
  });

  final TripHistoryItem item;
  final bool isCompanyView;
  final VoidCallback onRate;

  @override
  Widget build(BuildContext context) {
    final counterpartLabel = isCompanyView
        ? 'Transportista: ${item.driverName} (${item.truckPlate})'
        : 'Empresa: ${item.companyName}';

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.loadTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppFormatters.currency(item.currency, item.agreedPrice),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.plumDark,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            counterpartLabel,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTheme.textPrimary,
            ),
          ),
          Text(
            '${item.originAddress} → ${item.destinationAddress}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (item.receivedScore != null)
                StatusPill(
                  label: 'Recibiste ${item.receivedScore}/5',
                  foregroundColor: AppTheme.warningText,
                  backgroundColor: AppTheme.warningSoft,
                  icon: Icons.star_rounded,
                ),
              if (item.myGivenScore != null)
                StatusPill.success('Calificaste ${item.myGivenScore}/5'),
              if (item.canRate)
                FilledButton.icon(
                  onPressed: onRate,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.star_rate_rounded, size: 17),
                  label: const Text('Calificar viaje'),
                ),
            ],
          ),
          if (item.receivedComment != null &&
              item.receivedComment!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '"${item.receivedComment}"',
              style: const TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
