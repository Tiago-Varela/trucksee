import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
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
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.history_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Historial de Viajes',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(tripHistoryControllerProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh),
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
                style: TextStyle(color: Colors.red.shade700),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Todavía no tenés viajes completados.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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
    final theme = Theme.of(context);
    final counterpartLabel = isCompanyView
        ? 'Chofer: ${item.driverName} (${item.truckPlate})'
        : 'Empresa: ${item.companyName}';

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.loadTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${item.currency} ${item.agreedPrice.toStringAsFixed(2)}',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(counterpartLabel, style: theme.textTheme.bodySmall),
          Text(
            '${item.originAddress} → ${item.destinationAddress}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (item.receivedScore != null)
                Chip(
                  avatar: Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: Colors.amber.shade700,
                  ),
                  label: Text('Recibiste: ${item.receivedScore}/5'),
                  visualDensity: VisualDensity.compact,
                ),
              if (item.myGivenScore != null)
                Chip(
                  avatar: Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: Colors.green.shade700,
                  ),
                  label: Text('Calificaste: ${item.myGivenScore}/5'),
                  visualDensity: VisualDensity.compact,
                ),
              if (item.canRate)
                FilledButton.tonalIcon(
                  onPressed: onRate,
                  icon: Icon(
                    Icons.star_rate_rounded,
                    size: 18,
                    color: Colors.amber.shade800,
                  ),
                  label: const Text('Calificar viaje'),
                ),
            ],
          ),
          if (item.receivedComment != null &&
              item.receivedComment!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '"${item.receivedComment}"',
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
