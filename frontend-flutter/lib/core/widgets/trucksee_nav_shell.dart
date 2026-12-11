import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/core/theme/app_theme.dart';

/// Shell de navegación inferior unificado para Empresa y Transportista.
class TruckSeeNavShell extends StatelessWidget {
  const TruckSeeNavShell({
    required this.navigationShell,
    required this.destinations,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
          destinations: destinations,
        ),
      ),
    );
  }
}
