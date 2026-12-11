import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';

/// Línea de tiempo vertical origen -> destino para tarjetas e itinerarios.
class RouteTimeline extends StatelessWidget {
  const RouteTimeline({
    required this.originTitle,
    required this.destinationTitle,
    this.originSubtitle,
    this.destinationSubtitle,
    this.compact = false,
    super.key,
  });

  final String originTitle;
  final String destinationTitle;
  final String? originSubtitle;
  final String? destinationSubtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      color: AppTheme.textPrimary,
      fontSize: compact ? 14 : 15,
      fontWeight: FontWeight.w700,
      height: 1.25,
    );
    const subtitleStyle = TextStyle(
      color: AppTheme.textSecondary,
      fontSize: 12.5,
      height: 1.3,
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppTheme.plumDark,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: AppTheme.borderSubtle,
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppTheme.magentaAccent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      originTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                    if (originSubtitle != null && originSubtitle!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          originSubtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: subtitleStyle,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: compact ? 10 : 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      destinationTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                    if (destinationSubtitle != null &&
                        destinationSubtitle!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          destinationSubtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: subtitleStyle,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
