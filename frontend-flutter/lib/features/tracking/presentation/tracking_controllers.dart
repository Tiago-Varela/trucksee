import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';
import 'package:truck_see/features/tracking/data/trip_tracking_repository.dart';
import 'package:truck_see/features/tracking/domain/trip_tracking_models.dart';

class DriverActiveTripController extends AsyncNotifier<TripDetail?> {
  @override
  Future<TripDetail?> build() async {
    final trips =
        await ref.read(tripTrackingRepositoryProvider).getDriverActiveTrips();
    return trips.isNotEmpty ? trips.first : null;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final trips =
          await ref.read(tripTrackingRepositoryProvider).getDriverActiveTrips();
      return trips.isNotEmpty ? trips.first : null;
    });
  }

  Future<TripDetail> advanceStatus(String tripId, TripStatus nextStatus) async {
    final updated = await ref
        .read(tripTrackingRepositoryProvider)
        .advanceStatus(tripId: tripId, nextStatus: nextStatus);

    if (updated.status == TripStatus.completed) {
      state = const AsyncData(null);
      ref.invalidate(driverProfileControllerProvider);
      ref.invalidate(driverOffersControllerProvider);
    } else {
      state = AsyncData(updated);
    }
    return updated;
  }

  Future<TripLocationPoint> sendLocation({
    required String tripId,
    required double latitude,
    required double longitude,
    double? speedKmh,
  }) async {
    final point = await ref.read(tripTrackingRepositoryProvider).sendLocation(
          tripId: tripId,
          latitude: latitude,
          longitude: longitude,
          speedKmh: speedKmh,
        );
    final current = state.valueOrNull;
    if (current != null && current.id == tripId) {
      state = AsyncData(current.copyWith(driverLocation: point.location));
    }
    return point;
  }
}

final driverActiveTripControllerProvider =
    AsyncNotifierProvider<DriverActiveTripController, TripDetail?>(
  DriverActiveTripController.new,
);

class CompanyActiveTripsController extends AsyncNotifier<List<TripDetail>> {
  @override
  Future<List<TripDetail>> build() async {
    return ref.read(tripTrackingRepositoryProvider).getCompanyActiveTrips();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(tripTrackingRepositoryProvider).getCompanyActiveTrips(),
    );
  }
}

final companyActiveTripsControllerProvider =
    AsyncNotifierProvider<CompanyActiveTripsController, List<TripDetail>>(
  CompanyActiveTripsController.new,
);

final tripLocationsProvider =
    FutureProvider.family<List<TripLocationPoint>, String>((ref, tripId) {
  return ref.watch(tripTrackingRepositoryProvider).getTripLocations(tripId);
});
