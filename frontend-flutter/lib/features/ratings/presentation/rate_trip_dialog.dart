import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/features/ratings/data/rating_repository.dart';
import 'package:truck_see/features/ratings/presentation/ratings_controller.dart';

Future<bool> showRateTripDialog({
  required BuildContext context,
  required String tripId,
  required String counterpartName,
  required String loadTitle,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => RateTripDialog(
      tripId: tripId,
      counterpartName: counterpartName,
      loadTitle: loadTitle,
    ),
  );
  return result == true;
}

class RateTripDialog extends ConsumerStatefulWidget {
  const RateTripDialog({
    required this.tripId,
    required this.counterpartName,
    required this.loadTitle,
    super.key,
  });

  final String tripId;
  final String counterpartName;
  final String loadTitle;

  @override
  ConsumerState<RateTripDialog> createState() => _RateTripDialogState();
}

class _RateTripDialogState extends ConsumerState<RateTripDialog> {
  final _commentController = TextEditingController();
  int _selectedScore = 5;
  bool _submitting = false;
  String? _error;

  static const _scoreLabels = <int, String>{
    1: 'Malo',
    2: 'Regular',
    3: 'Bueno',
    4: 'Muy bueno',
    5: 'Excelente',
  };

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(tripHistoryControllerProvider.notifier).submitRating(
            tripId: widget.tripId,
            score: _selectedScore,
            comment: _commentController.text,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on RatingApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Error inesperado al guardar la calificación');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Calificar viaje'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.loadTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '¿Cómo fue tu experiencia con ${widget.counterpartName}?',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var star = 1; star <= 5; star++)
                    IconButton(
                      onPressed: _submitting
                          ? null
                          : () => setState(() => _selectedScore = star),
                      icon: Icon(
                        star <= _selectedScore
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 36,
                        color: Colors.amber.shade700,
                      ),
                      tooltip: '$star estrellas',
                    ),
                ],
              ),
              Text(
                '$_selectedScore / 5 — ${_scoreLabels[_selectedScore]}',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.amber.shade900,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _commentController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Comentario (opcional)',
                  hintText: 'Puntualidad, estado de la mercadería, trato...',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Más tarde'),
        ),
        FilledButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.send_rounded, size: 18),
          label: const Text('Enviar calificación'),
        ),
      ],
    );
  }
}
