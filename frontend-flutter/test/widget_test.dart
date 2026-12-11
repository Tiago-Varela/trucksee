import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/app.dart';
import 'package:truck_see/core/location/routing_service.dart';
import 'package:truck_see/core/models/logistics_types.dart';
import 'package:truck_see/core/storage/secure_token_storage.dart';
import 'package:truck_see/features/auth/domain/auth_models.dart';
import 'package:truck_see/features/auth/presentation/auth_controller.dart';
import 'package:truck_see/features/company_loads/data/matching_repository.dart';
import 'package:truck_see/features/company_loads/domain/load_models.dart';
import 'package:truck_see/features/company_loads/domain/matching_models.dart';
import 'package:truck_see/features/company_loads/presentation/company_loads_controller.dart';
import 'package:truck_see/features/driver_home/domain/driver_offer_models.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';
import 'package:truck_see/features/ratings/domain/rating_models.dart';
import 'package:truck_see/features/ratings/presentation/ratings_controller.dart';
import 'package:truck_see/features/tracking/data/stomp_tracking_service.dart';
import 'package:truck_see/features/tracking/data/trip_tracking_repository.dart';
import 'package:truck_see/features/tracking/domain/trip_tracking_models.dart';
import 'package:truck_see/features/tracking/presentation/tracking_controllers.dart';
import 'package:truck_see/features/trucks/domain/truck_models.dart';
import 'package:truck_see/features/trucks/presentation/trucks_controller.dart';

class _FakeAuthController extends AuthController {
  _FakeAuthController(this._initialUser);

  final AuthUser? _initialUser;

  @override
  Future<AuthUser?> build() async => _initialUser;
}

class _FakeCompanyLoadsController extends CompanyLoadsController {
  _FakeCompanyLoadsController(this._loads);

  final List<LoadItem> _loads;

  @override
  Future<List<LoadItem>> build() async => _loads;
}

class _FakeTrucksController extends TrucksController {
  _FakeTrucksController(this._trucks);

  final List<Truck> _trucks;

  @override
  Future<List<Truck>> build() async => _trucks;
}

class _FakeDriverProfileController extends DriverProfileController {
  _FakeDriverProfileController(this._profile);

  final DriverProfile _profile;

  @override
  Future<DriverProfile> build() async => _profile;
}

class _FakeDriverOffersController extends DriverOffersController {
  _FakeDriverOffersController(this._offers);

  final List<DriverOffer> _offers;

  @override
  Future<List<DriverOffer>> build() async => _offers;
}

class _FakeDriverActiveTripController extends DriverActiveTripController {
  _FakeDriverActiveTripController(this._trip);

  final TripDetail? _trip;

  @override
  Future<TripDetail?> build() async => _trip;
}

class _FakeCompanyActiveTripsController extends CompanyActiveTripsController {
  _FakeCompanyActiveTripsController(this._trips);

  final List<TripDetail> _trips;

  @override
  Future<List<TripDetail>> build() async => _trips;
}

class _FakeTripHistoryController extends TripHistoryController {
  _FakeTripHistoryController(this._items);

  final List<TripHistoryItem> _items;

  @override
  Future<List<TripHistoryItem>> build() async => _items;
}

class _FakeRoutingService extends RoutingService {
  @override
  Future<RouteInfo> getRoute(LatLng origin, LatLng destination) async {
    return RouteInfo(
      points: [origin, destination],
      distanceKm: 298.5,
      duration: const Duration(hours: 3, minutes: 45),
      isRoadRoute: true,
    );
  }
}

class _NoopTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}
}

class _FakeStompTrackingService extends StompTrackingService {
  _FakeStompTrackingService()
      : super(
          tokenStorage: _NoopTokenStorage(),
          repository: TripTrackingRepository(Dio()),
        );

  final _fakeEvents = StreamController<TripTrackingEvent>.broadcast();
  final _fakeModes = StreamController<TrackingConnectionMode>.broadcast();

  @override
  Stream<TripTrackingEvent> get events => _fakeEvents.stream;

  @override
  Stream<TrackingConnectionMode> get connectionMode => _fakeModes.stream;

  @override
  Future<void> subscribeToTrip(String tripId) async {
    _fakeModes.add(TrackingConnectionMode.websocket);
  }

  @override
  Future<void> dispose() async {
    await _fakeEvents.close();
    await _fakeModes.close();
  }
}

TripDetail _sampleTripDetail() {
  return const TripDetail(
    id: 'trip-1',
    loadId: 'load-1',
    loadTitle: 'Pallets refrigerados a Rosario',
    cargoType: CargoType.refrigerated,
    weightKg: 14500,
    companyName: 'Logística ACME S.A.',
    driverId: 'drv-1',
    driverName: 'Juan Pérez',
    truckId: 'truck-1',
    truckPlate: 'AE123BC',
    truckBrand: 'Scania',
    truckModel: 'R450',
    originAddress: 'Parque Industrial Pilar',
    originLocation: GeoCoordinates(latitude: -34.4587, longitude: -58.9142),
    destinationAddress: 'Puerto de Rosario',
    destinationLocation: GeoCoordinates(latitude: -32.9587, longitude: -60.6393),
    driverLocation: GeoCoordinates(latitude: -34.4800, longitude: -58.9000),
    agreedPrice: 850000,
    currency: 'ARS',
    status: TripStatus.accepted,
    loadStatus: 'ASSIGNED',
  );
}

void main() {
  testWidgets('Redirige a Login cuando no hay sesión activa', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(null)),
        ],
        child: const TruckSeeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ingresá a TruckSee'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets(
      'Flujo Empresa: Publicaciones, Detalle con Matching, En vivo y Cuenta/Calificación',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const companyUser = AuthUser(
      id: 'user-company-1',
      email: 'logistica@acme.com',
      role: UserRole.company,
      companyProfile: CompanyProfile(
        id: 'comp-1',
        businessName: 'Logística ACME S.A.',
        taxId: '30-12345678-9',
        verified: true,
        ratingAvg: 4.8,
        ratingCount: 12,
      ),
    );

    final sampleLoad = LoadItem(
      id: 'load-1',
      companyId: 'comp-1',
      title: 'Pallets refrigerados a Rosario',
      requiredCargoType: CargoType.refrigerated,
      weightKg: 14500,
      volumeM3: 40,
      originAddress: 'Parque Industrial Pilar',
      originLocation:
          const GeoCoordinates(latitude: -34.4587, longitude: -58.9142),
      destinationAddress: 'Puerto de Rosario',
      destinationLocation:
          const GeoCoordinates(latitude: -32.9587, longitude: -60.6393),
      pickupWindowStart: DateTime(2026, 11, 25, 8, 0),
      pickupWindowEnd: DateTime(2026, 11, 25, 12, 0),
      offeredPrice: 850000,
      currency: 'ARS',
      status: LoadStatus.published,
      createdAt: DateTime(2026, 11, 24, 18, 0),
    );

    const sampleCandidates = MatchingCandidatesResult(
      loadId: 'load-1',
      searchRadiusKm: 50,
      totalCandidates: 1,
      candidates: [
        CandidateDriver(
          driverId: 'drv-top-1',
          driverName: 'Laura Estrella',
          ratingAvg: 4.95,
          ratingCount: 30,
          bayesianRating: 4.81,
          distanceKm: 10.0,
          proximityScore: 0.80,
          ratingScore: 0.96,
          matchScore: 0.86,
          truckId: 'truck-1',
          plateNumber: 'AE123BC',
          truckBrand: 'Scania',
          truckModel: 'R450',
          cargoType: CargoType.refrigerated,
          maxWeightKg: 28000,
          driverLocation:
              GeoCoordinates(latitude: -34.50, longitude: -58.85),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider
              .overrideWith(() => _FakeAuthController(companyUser)),
          companyLoadsControllerProvider
              .overrideWith(() => _FakeCompanyLoadsController([sampleLoad])),
          companyActiveTripsControllerProvider.overrideWith(
            () => _FakeCompanyActiveTripsController([_sampleTripDetail()]),
          ),
          tripHistoryControllerProvider.overrideWith(
            () => _FakeTripHistoryController([
              const TripHistoryItem(
                tripId: 'trip-completed-1',
                loadId: 'load-completed-1',
                loadTitle: 'Flete completado Córdoba',
                companyName: 'Logística ACME S.A.',
                driverName: 'Juan Pérez',
                truckPlate: 'AE123BC',
                originAddress: 'Pilar',
                destinationAddress: 'Córdoba',
                agreedPrice: 920000,
                currency: 'ARS',
                status: 'COMPLETED',
                canRate: true,
              ),
            ]),
          ),
          tripLocationsProvider('trip-1').overrideWith((ref) async => const []),
          stompTrackingServiceFactoryProvider
              .overrideWithValue(() => _FakeStompTrackingService()),
          routingServiceProvider.overrideWithValue(_FakeRoutingService()),
          loadCandidatesProvider('load-1')
              .overrideWith((ref) async => sampleCandidates),
        ],
        child: const TruckSeeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+ Publicar nueva carga'), findsOneWidget);
    expect(find.text('Cargas activas'), findsOneWidget);
    expect(find.text('Pallets refrigerados a Rosario'), findsOneWidget);

    // Abrir detalle de publicación + matching
    await tester.tap(find.text('Pallets refrigerados a Rosario'));
    await tester.pumpAndSettle();

    expect(find.text('Detalle de publicación'), findsOneWidget);
    expect(find.text('Transportistas recomendados'), findsOneWidget);
    expect(find.text('Laura Estrella'), findsOneWidget);
    expect(find.text('Match 86%'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Ir a En vivo
    await tester.tap(find.text('En vivo'));
    await tester.pumpAndSettle();

    expect(find.text('Seguimiento en vivo'), findsOneWidget);
    expect(find.textContaining('AE123BC'), findsOneWidget);

    // Ir a Cuenta y abrir calificación
    await tester.tap(find.text('Cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Mi cuenta'), findsOneWidget);
    expect(find.text('Historial de Viajes'), findsOneWidget);
    expect(find.text('Calificar viaje'), findsOneWidget);

    await tester.tap(find.text('Calificar viaje'));
    await tester.pumpAndSettle();

    expect(find.text('Enviar calificación'), findsOneWidget);
    expect(find.text('5 / 5 — Excelente'), findsOneWidget);
  });

  testWidgets(
      'Flujo Transportista: Cargas, Detalle de carga, Viaje en curso, Mapa GPS y Cuenta',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const driverProfile = DriverProfile(
      id: 'drv-1',
      firstName: 'Juan',
      lastName: 'Pérez',
      licenseNumber: 'LIC-998877',
      availabilityStatus: 'AVAILABLE',
      currentLocation: GeoCoordinates(latitude: -34.50, longitude: -58.85),
      ratingAvg: 4.9,
      ratingCount: 25,
      verified: true,
    );

    const driverUser = AuthUser(
      id: 'user-driver-1',
      email: 'juan@trucksee.com',
      role: UserRole.driver,
      driverProfile: driverProfile,
    );

    const activeTruck = Truck(
      id: 'truck-1',
      driverId: 'drv-1',
      plateNumber: 'AE123BC',
      brand: 'Scania',
      model: 'R450',
      year: 2023,
      cargoType: CargoType.refrigerated,
      maxWeightKg: 28000,
      maxVolumeM3: 85,
      active: true,
      verified: false,
    );

    final offer = DriverOffer(
      loadId: 'load-1',
      offerType: 'OPEN_TOP_N',
      title: 'Pallets refrigerados a Rosario',
      requiredCargoType: CargoType.refrigerated,
      weightKg: 14500,
      originAddress: 'Parque Industrial Pilar',
      originLocation:
          const GeoCoordinates(latitude: -34.4587, longitude: -58.9142),
      destinationAddress: 'Puerto de Rosario',
      destinationLocation:
          const GeoCoordinates(latitude: -32.9587, longitude: -60.6393),
      pickupWindowStart: DateTime(2026, 11, 25, 8, 0),
      pickupWindowEnd: DateTime(2026, 11, 25, 12, 0),
      offeredPrice: 850000,
      currency: 'ARS',
      distanceToPickupKm: 8.4,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider
              .overrideWith(() => _FakeAuthController(driverUser)),
          driverProfileControllerProvider
              .overrideWith(() => _FakeDriverProfileController(driverProfile)),
          driverOffersControllerProvider
              .overrideWith(() => _FakeDriverOffersController([offer])),
          driverActiveTripControllerProvider.overrideWith(
            () => _FakeDriverActiveTripController(_sampleTripDetail()),
          ),
          tripLocationsProvider('trip-1').overrideWith((ref) async => const []),
          tripHistoryControllerProvider
              .overrideWith(() => _FakeTripHistoryController(const [])),
          trucksControllerProvider
              .overrideWith(() => _FakeTrucksController([activeTruck])),
          routingServiceProvider.overrideWithValue(_FakeRoutingService()),
        ],
        child: const TruckSeeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cargas para ti'), findsOneWidget);
    expect(find.text('Pallets refrigerados a Rosario'), findsOneWidget);

    // Abrir detalle de carga del transportista
    await tester.tap(find.text('Pallets refrigerados a Rosario'));
    await tester.pumpAndSettle();

    expect(find.text('Detalle de carga'), findsOneWidget);
    expect(find.text('Itinerario'), findsOneWidget);
    expect(find.textContaining('Aceptar viaje por'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Ir a Mi viaje
    await tester.tap(find.text('Mi viaje'));
    await tester.pumpAndSettle();

    expect(find.text('Viaje en curso'), findsOneWidget);
    expect(find.text('Salir a retirar'), findsOneWidget);

    // Ir a Mapa GPS
    await tester.tap(find.text('Mapa GPS'));
    await tester.pumpAndSettle();

    expect(find.text('Mapa y disponibilidad GPS'), findsOneWidget);
    expect(find.text('En Línea (AVAILABLE)'), findsOneWidget);

    // Ir a Cuenta
    await tester.tap(find.text('Cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Mi cuenta'), findsOneWidget);
    expect(find.text('Mi Flota de Camiones'), findsOneWidget);
    expect(find.text('AE123BC'), findsOneWidget);
  });
}
