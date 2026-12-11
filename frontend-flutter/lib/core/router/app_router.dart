import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/features/auth/domain/auth_models.dart';
import 'package:truck_see/features/auth/presentation/auth_controller.dart';
import 'package:truck_see/features/auth/presentation/login_screen.dart';
import 'package:truck_see/features/auth/presentation/register_screen.dart';
import 'package:truck_see/features/auth/presentation/splash_screen.dart';
import 'package:truck_see/features/company_loads/domain/load_models.dart';
import 'package:truck_see/features/company_loads/presentation/company_loads_screen.dart';
import 'package:truck_see/features/company_loads/presentation/company_shell_screen.dart';
import 'package:truck_see/features/company_loads/presentation/load_detail_matching_screen.dart';
import 'package:truck_see/features/company_loads/presentation/publish_load_screen.dart';
import 'package:truck_see/features/driver_home/domain/driver_offer_models.dart';
import 'package:truck_see/features/driver_home/presentation/driver_map_screen.dart';
import 'package:truck_see/features/driver_home/presentation/driver_offer_detail_screen.dart';
import 'package:truck_see/features/driver_home/presentation/driver_offers_screen.dart';
import 'package:truck_see/features/driver_home/presentation/driver_shell_screen.dart';
import 'package:truck_see/features/tracking/presentation/company_live_map_screen.dart';
import 'package:truck_see/features/tracking/presentation/driver_active_trip_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen<AsyncValue<AuthUser?>>(
    authControllerProvider,
    (_, _) => refreshNotifier.refresh(),
  );

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.isLoading) {
        return location == '/splash' ? null : '/splash';
      }

      final user = authState.valueOrNull;
      final isAuthRoute = location == '/login' || location == '/register';

      if (user == null) {
        return isAuthRoute ? null : '/login';
      }

      if (user.role == UserRole.company) {
        if (!location.startsWith('/company')) {
          return '/company/loads';
        }
        return null;
      }

      if (user.role == UserRole.driver) {
        if (!location.startsWith('/driver')) {
          return '/driver/home';
        }
        return null;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Shell de Empresa (COMPANY)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            CompanyShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/company/loads',
                builder: (context, state) => const CompanyLoadsScreen(),
                routes: [
                  GoRoute(
                    path: ':loadId',
                    builder: (context, state) {
                      final load = state.extra as LoadItem;
                      return LoadDetailMatchingScreen(load: load);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/company/publish',
                builder: (context, state) => const PublishLoadScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/company/map',
                builder: (context, state) => const CompanyLiveMapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/company/profile',
                builder: (context, state) => const CompanyProfileTab(),
              ),
            ],
          ),
        ],
      ),

      // Shell de Transportista (DRIVER)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            DriverShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/driver/home',
                builder: (context, state) => const DriverOffersScreen(),
                routes: [
                  GoRoute(
                    path: 'offer/:loadId',
                    builder: (context, state) {
                      final offer = state.extra as DriverOffer;
                      return DriverOfferDetailScreen(offer: offer);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/driver/trip',
                builder: (context, state) => const DriverActiveTripScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/driver/map',
                builder: (context, state) => const DriverMapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/driver/profile',
                builder: (context, state) => const DriverProfileTab(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
