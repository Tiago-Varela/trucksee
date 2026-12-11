import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.icon,
    this.showDot = false,
    super.key,
  });

  factory StatusPill.plum(String label, {IconData? icon}) => StatusPill(
        label: label,
        foregroundColor: AppTheme.magentaAccent,
        backgroundColor: AppTheme.plumSoft,
        icon: icon,
      );

  factory StatusPill.success(String label, {bool showDot = false}) =>
      StatusPill(
        label: label,
        foregroundColor: AppTheme.successText,
        backgroundColor: AppTheme.successSoft,
        showDot: showDot,
      );

  factory StatusPill.warning(String label, {bool showDot = false}) =>
      StatusPill(
        label: label,
        foregroundColor: AppTheme.warningText,
        backgroundColor: AppTheme.warningSoft,
        showDot: showDot,
      );

  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final IconData? icon;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: foregroundColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
