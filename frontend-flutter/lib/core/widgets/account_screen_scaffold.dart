import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';
import 'package:truck_see/core/widgets/brand_hero_header.dart';
import 'package:truck_see/core/widgets/status_pill.dart';

class AccountInfoRow {
  const AccountInfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
}

/// Pantalla unificada de "Mi cuenta" compartida entre Empresa y Transportista.
class AccountScreenScaffold extends StatelessWidget {
  const AccountScreenScaffold({
    required this.displayName,
    required this.email,
    required this.roleLabel,
    required this.ratingAvg,
    required this.ratingCount,
    required this.profileRows,
    required this.extraSections,
    required this.onLogout,
    this.statusBadge,
    super.key,
  });

  final String displayName;
  final String email;
  final String roleLabel;
  final double ratingAvg;
  final int ratingCount;
  final Widget? statusBadge;
  final List<AccountInfoRow> profileRows;
  final List<Widget> extraSections;
  final VoidCallback onLogout;

  String get _initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'TS';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  void _showSupportSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppTheme.surfaceWhite,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ayuda y soporte TruckSee',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ante cualquier inconveniente en ruta, demora en planta o consulta operativa, nuestro equipo de soporte B2B está disponible 24/7.',
              style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.support_agent_rounded,
                color: AppTheme.magentaAccent,
              ),
              title: const Text('Mesa de operaciones 24/7'),
              subtitle: const Text('soporte@trucksee.com · +54 11 5555-0199'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: BrandHeroHeader(
            showBrandBar: false,
            title: 'Mi cuenta',
            subtitle: 'Administrá tu perfil, reputación y preferencias',
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Tarjeta principal del usuario
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppTheme.plumDark,
                        foregroundColor: Colors.white,
                        child: Text(
                          _initials,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusPill.plum(roleLabel),
                                StatusPill(
                                  label:
                                      '${ratingAvg.toStringAsFixed(2)} ($ratingCount reseñas)',
                                  foregroundColor: AppTheme.warningText,
                                  backgroundColor: AppTheme.warningSoft,
                                  icon: Icons.star_rounded,
                                ),
                                ?statusBadge,
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Sección MI PERFIL
              const _SectionHeader('MI PERFIL'),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < profileRows.length; i++) ...[
                      if (i > 0) const Divider(indent: 56),
                      _AccountMenuTile(row: profileRows[i]),
                    ],
                  ],
                ),
              ),

              // Secciones específicas del rol (Flota / Historial)
              for (final section in extraSections) ...[
                const SizedBox(height: 18),
                section,
              ],

              // Sección PREFERENCIAS
              const SizedBox(height: 20),
              const _SectionHeader('PREFERENCIAS'),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _AccountMenuTile(
                      row: const AccountInfoRow(
                        icon: Icons.shield_outlined,
                        title: 'Seguridad y sesión',
                        subtitle: 'Autenticación protegida con JWT + Refresh',
                      ),
                    ),
                    const Divider(indent: 56),
                    _AccountMenuTile(
                      row: AccountInfoRow(
                        icon: Icons.help_outline_rounded,
                        title: 'Ayuda y soporte',
                        subtitle: 'Mesa operativa B2B y asistencia en ruta',
                        onTap: () => _showSupportSheet(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: onLogout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.dangerText,
                  side: const BorderSide(color: AppTheme.dangerSoft, width: 1.4),
                  backgroundColor: AppTheme.surfaceWhite,
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Cerrar sesión'),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }
}

class _AccountMenuTile extends StatelessWidget {
  const _AccountMenuTile({required this.row});

  final AccountInfoRow row;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: row.onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.plumSoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(row.icon, size: 18, color: AppTheme.magentaAccent),
      ),
      title: Text(
        row.title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        row.subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
      ),
      trailing: row.trailing ??
          (row.onTap != null
              ? const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary,
                )
              : null),
    );
  }
}
