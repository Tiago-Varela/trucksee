import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/features/company_loads/data/load_repository.dart';
import 'package:truck_see/features/company_loads/domain/load_models.dart';

class CompanyLoadsController extends AsyncNotifier<List<LoadItem>> {
  @override
  Future<List<LoadItem>> build() async {
    return ref.read(loadRepositoryProvider).listMyLoads();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(loadRepositoryProvider).listMyLoads(),
    );
  }

  Future<LoadItem> publishLoad(CreateLoadPayload payload) async {
    final created = await ref.read(loadRepositoryProvider).createLoad(payload);
    final updated = await ref.read(loadRepositoryProvider).listMyLoads();
    state = AsyncData(updated);
    return created;
  }
}

final companyLoadsControllerProvider =
    AsyncNotifierProvider<CompanyLoadsController, List<LoadItem>>(
  CompanyLoadsController.new,
);
