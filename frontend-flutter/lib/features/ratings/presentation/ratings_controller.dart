import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/features/auth/presentation/auth_controller.dart';
import 'package:truck_see/features/driver_home/presentation/driver_operations_controller.dart';
import 'package:truck_see/features/ratings/data/rating_repository.dart';
import 'package:truck_see/features/ratings/domain/rating_models.dart';

class TripHistoryController extends AsyncNotifier<List<TripHistoryItem>> {
  @override
  Future<List<TripHistoryItem>> build() async {
    return ref.read(ratingRepositoryProvider).getTripHistory();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(ratingRepositoryProvider).getTripHistory(),
    );
  }

  Future<void> submitRating({
    required String tripId,
    required int score,
    String? comment,
  }) async {
    await ref.read(ratingRepositoryProvider).submitRating(
          tripId: tripId,
          score: score,
          comment: comment,
        );
    ref.invalidate(tripRatingsProvider(tripId));
    ref.invalidate(authControllerProvider);
    ref.invalidate(driverProfileControllerProvider);
    final updated = await ref.read(ratingRepositoryProvider).getTripHistory();
    state = AsyncData(updated);
  }
}

final tripHistoryControllerProvider =
    AsyncNotifierProvider<TripHistoryController, List<TripHistoryItem>>(
  TripHistoryController.new,
);

final tripRatingsProvider =
    FutureProvider.family<TripRatingsSummary, String>((ref, tripId) {
  return ref.watch(ratingRepositoryProvider).getTripRatings(tripId);
});

final completedTripByLoadProvider =
    FutureProvider.family<TripHistoryItem?, String>((ref, loadId) {
  return ref.watch(ratingRepositoryProvider).getCompletedTripByLoad(loadId);
});
