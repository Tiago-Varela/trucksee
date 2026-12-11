import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/widgets/account_screen_scaffold.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/core/widgets/trucksee_nav_shell.dart';
import 'package:truck_see/features/auth/presentation/auth_controller.dart';
import 'package:truck_see/features/ratings/presentation/trip_history_section.dart';

class CompanyShellScreen extends StatelessWidget {
  const CompanyShellScreen({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return TruckSeeNavShell(
      navigationShell: navigationShell,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          selectedIcon: Icon(Icons.inventory_2_rounded),
          label: 'Publicaciones',
        ),
        NavigationDestination(
          icon: Icon(Icons.add_circle_outline_rounded),
          selectedIcon: Icon(Icons.add_circle_rounded),
          label: 'Publicar',
        ),
        NavigationDestination(
          icon: Icon(Icons.map_outlined),
          selectedIcon: Icon(Icons.map_rounded),
          label: 'En vivo',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Cuenta',
        ),
      ],
    );
  }
}

class CompanyProfileTab extends ConsumerWidget {
  const CompanyProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final profile = user?.companyProfile;

    return AccountScreenScaffold(
      displayName: profile?.businessName ?? user?.displayName ?? 'Empresa',
      email: user?.email ?? '-',
      roleLabel: 'Empresa',
      ratingAvg: profile?.ratingAvg ?? 0,
      ratingCount: profile?.ratingCount ?? 0,
      statusBadge: profile?.verified == true
          ? StatusPill.success('Verificada')
          : null,
      profileRows: [
        AccountInfoRow(
          icon: Icons.badge_outlined,
          title: 'Datos fiscales',
          subtitle: 'CUIT / Tax ID: ${profile?.taxId ?? '-'}',
        ),
        AccountInfoRow(
          icon: Icons.location_on_outlined,
          title: 'Dirección de facturación',
          subtitle: profile?.billingAddress ?? 'Sin dirección registrada',
        ),
        AccountInfoRow(
          icon: Icons.phone_outlined,
          title: 'Contacto operativo',
          subtitle: user?.phone ?? 'Sin teléfono registrado',
        ),
      ],
      extraSections: const [
        TripHistorySection(isCompanyView: true),
      ],
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
    );
  }
}
