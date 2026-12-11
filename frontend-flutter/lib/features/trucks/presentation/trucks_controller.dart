import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/features/trucks/data/truck_repository.dart';
import 'package:truck_see/features/trucks/domain/truck_models.dart';

class TrucksController extends AsyncNotifier<List<Truck>> {
  @override
  Future<List<Truck>> build() async {
    return ref.read(truckRepositoryProvider).listMyTrucks();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(truckRepositoryProvider).listMyTrucks(),
    );
  }

  Future<void> addTruck(CreateTruckPayload payload) async {
    await ref.read(truckRepositoryProvider).createTruck(payload);
    final updated = await ref.read(truckRepositoryProvider).listMyTrucks();
    state = AsyncData(updated);
  }

  Future<void> activateTruck(String truckId) async {
    await ref.read(truckRepositoryProvider).activateTruck(truckId);
    final updated = await ref.read(truckRepositoryProvider).listMyTrucks();
    state = AsyncData(updated);
  }
}

final trucksControllerProvider =
    AsyncNotifierProvider<TrucksController, List<Truck>>(TrucksController.new);
