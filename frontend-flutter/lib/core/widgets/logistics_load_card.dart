import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/widgets/route_timeline.dart';

/// Tarjeta logística reutilizable tanto para publicaciones de Empresa
/// como para ofertas/cargas disponibles del Transportista.
class LogisticsLoadCard extends StatelessWidget {
  const LogisticsLoadCard({
    required this.badge,
    required this.formattedPrice,
    required this.priceCaption,
    required this.title,
    required this.originAddress,
    required this.destinationAddress,
    required this.cargoIcon,
    required this.cargoLabel,
    required this.weightLabel,
    this.pickupLabel,
    this.distanceLabel,
    this.footerAction,
    this.onTap,
    super.key,
  });

  final Widget badge;
  final String formattedPrice;
  final String priceCaption;
  final String title;
  final String originAddress;
  final String destinationAddress;
  final IconData cargoIcon;
  final String cargoLabel;
  final String weightLabel;
  final String? pickupLabel;
  final String? distanceLabel;
  final Widget? footerAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(child: badge),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formattedPrice,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        priceCaption,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              RouteTimeline(
                originTitle: originAddress,
                originSubtitle: pickupLabel,
                destinationTitle: destinationAddress,
                compact: true,
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              cargoIcon,
                              size: 15,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$cargoLabel · $weightLabel',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        if (distanceLabel != null)
                          Text(
                            distanceLabel!,
                            style: const TextStyle(
                              color: AppTheme.magentaAccent,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (footerAction != null)
                    footerAction!
                  else if (onTap != null)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textSecondary,
                      size: 20,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
