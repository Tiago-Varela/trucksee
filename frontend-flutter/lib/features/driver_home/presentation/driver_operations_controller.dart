import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/features/auth/domain/auth_models.dart';
import 'package:truck_see/features/driver_home/data/driver_operations_repository.dart';
import 'package:truck_see/features/driver_home/domain/driver_offer_models.dart';

class DriverProfileController extends AsyncNotifier<DriverProfile> {
  @override
  Future<DriverProfile> build() async {
    return ref.read(driverOperationsRepositoryProvider).getMyProfile();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(driverOperationsRepositoryProvider).getMyProfile(),
    );
  }

  Future<void> setAvailability(bool available) async {
    final updated = await ref
        .read(driverOperationsRepositoryProvider)
        .updateAvailability(available ? 'AVAILABLE' : 'OFFLINE');
    state = AsyncData(updated);
  }

  Future<void> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final updated = await ref
        .read(driverOperationsRepositoryProvider)
        .updateLocation(latitude: latitude, longitude: longitude);
    state = AsyncData(updated);
  }
}

final driverProfileControllerProvider =
    AsyncNotifierProvider<DriverProfileController, DriverProfile>(
  DriverProfileController.new,
);

class DriverOffersController extends AsyncNotifier<List<DriverOffer>> {
  @override
  Future<List<DriverOffer>> build() async {
    return ref.read(driverOperationsRepositoryProvider).listOffers();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(driverOperationsRepositoryProvider).listOffers(),
    );
  }

  Future<AcceptedTrip> acceptLoad(String loadId) async {
    final trip = await ref
        .read(driverOperationsRepositoryProvider)
        .acceptLoad(loadId);
    ref.invalidate(driverProfileControllerProvider);
    final remaining =
        await ref.read(driverOperationsRepositoryProvider).listOffers();
    state = AsyncData(remaining);
    return trip;
  }
}

final driverOffersControllerProvider =
    AsyncNotifierProvider<DriverOffersController, List<DriverOffer>>(
  DriverOffersController.new,
);
