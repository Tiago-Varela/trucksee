import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/widgets/account_screen_scaffold.dart';
import 'package:truck_see/core/widgets/status_pill.dart';
import 'package:truck_see/core/widgets/trucksee_nav_shell.dart';
import 'package:truck_see/features/auth/presentation/auth_controller.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';
import 'package:truck_see/features/ratings/presentation/trip_history_section.dart';
import 'package:truck_see/features/trucks/presentation/driver_fleet_section.dart';

class DriverShellScreen extends StatelessWidget {
  const DriverShellScreen({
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
          icon: Icon(Icons.search_rounded),
          selectedIcon: Icon(Icons.search_rounded),
          label: 'Cargas',
        ),
        NavigationDestination(
          icon: Icon(Icons.local_shipping_outlined),
          selectedIcon: Icon(Icons.local_shipping_rounded),
          label: 'Mi viaje',
        ),
        NavigationDestination(
          icon: Icon(Icons.explore_outlined),
          selectedIcon: Icon(Icons.explore_rounded),
          label: 'Mapa GPS',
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

class DriverProfileTab extends ConsumerWidget {
  const DriverProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final liveProfile = ref.watch(driverProfileControllerProvider).valueOrNull;
    final profile = liveProfile ?? user?.driverProfile;
    final status = profile?.availabilityStatus ?? 'OFFLINE';

    return AccountScreenScaffold(
      displayName: profile?.fullName ?? user?.displayName ?? 'Transportista',
      email: user?.email ?? '-',
      roleLabel: 'Transportista',
      ratingAvg: profile?.ratingAvg ?? 0,
      ratingCount: profile?.ratingCount ?? 0,
      statusBadge: switch (status) {
        'AVAILABLE' => StatusPill.success('En línea', showDot: true),
        'ON_TRIP' => StatusPill.warning('En viaje', showDot: true),
        _ => StatusPill.plum('Fuera de línea'),
      },
      profileRows: [
        AccountInfoRow(
          icon: Icons.credit_card_outlined,
          title: 'Licencia profesional',
          subtitle: profile?.licenseNumber ?? '-',
        ),
        AccountInfoRow(
          icon: Icons.phone_outlined,
          title: 'Teléfono de contacto',
          subtitle: user?.phone ?? 'Sin teléfono registrado',
        ),
      ],
      extraSections: const [
        DriverFleetSection(),
        TripHistorySection(isCompanyView: false),
      ],
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
    );
  }
}
