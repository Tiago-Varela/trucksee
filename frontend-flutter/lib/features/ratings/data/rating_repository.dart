import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';
import 'package:truck_see/features/ratings/domain/rating_models.dart';

class RatingApiException implements Exception {
  const RatingApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RatingRepository {
  const RatingRepository(this._dio);

  final Dio _dio;

  Future<RatingItem> submitRating({
    required String tripId,
    required int score,
    String? comment,
  }) async {
    try {
      final trimmedComment =
          (comment != null && comment.trim().isNotEmpty) ? comment.trim() : null;
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/trips/$tripId/rating',
        data: {
          'score': score,
          'comment': ?trimmedComment,
        },
      );
      return RatingItem.fromJson(response.data!);
    } on DioException catch (e) {
      throw RatingApiException(
        _extractMessage(e, 'No se pudo enviar la calificación'),
      );
    }
  }

  Future<TripRatingsSummary> getTripRatings(String tripId) async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/v1/trips/$tripId/ratings');
      return TripRatingsSummary.fromJson(response.data!);
    } on DioException catch (e) {
      throw RatingApiException(
        _extractMessage(e, 'No se pudieron consultar las calificaciones'),
      );
    }
  }

  Future<List<TripHistoryItem>> getTripHistory() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/v1/trips/history');
      final list = response.data ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(TripHistoryItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw RatingApiException(
        _extractMessage(e, 'No se pudo cargar el historial de viajes'),
      );
    }
  }

  Future<TripHistoryItem?> getCompletedTripByLoad(String loadId) async {
    try {
      final response = await _dio
          .get<Map<String, dynamic>>('/api/v1/trips/by-load/$loadId');
      return TripHistoryItem.fromJson(response.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw RatingApiException(
        _extractMessage(e, 'No se pudo obtener el viaje de esta carga'),
      );
    }
  }

  String _extractMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final msg = data['message']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return fallback;
  }
}

final ratingRepositoryProvider = Provider<RatingRepository>((ref) {
  return RatingRepository(ref.watch(dioProvider));
});
