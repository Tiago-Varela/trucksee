import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';
import 'package:truck_see/features/company_loads/domain/matching_models.dart';

class MatchingApiException implements Exception {
  const MatchingApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MatchingRepository {
  const MatchingRepository(this._dio);

  final Dio _dio;

  Future<MatchingCandidatesResult> getCandidates(String loadId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/loads/$loadId/candidates',
      );
      return MatchingCandidatesResult.fromJson(response.data!);
    } on DioException catch (e) {
      throw MatchingApiException(
        _extractMessage(e, 'No se pudieron obtener los camioneros recomendados'),
      );
    }
  }

  Future<OfferResult> sendDirectedOffer({
    required String loadId,
    required String driverId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/loads/$loadId/offers',
        data: {'driverId': driverId, 'broadcastToTopN': false},
      );
      return OfferResult.fromJson(response.data!);
    } on DioException catch (e) {
      throw MatchingApiException(
        _extractMessage(e, 'No se pudo enviar la oferta al chofer'),
      );
    }
  }

  Future<OfferResult> openToTopN(String loadId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/loads/$loadId/offers',
        data: {'broadcastToTopN': true},
      );
      return OfferResult.fromJson(response.data!);
    } on DioException catch (e) {
      throw MatchingApiException(
        _extractMessage(e, 'No se pudo abrir la carga al Top N cercano'),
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

final matchingRepositoryProvider = Provider<MatchingRepository>((ref) {
  return MatchingRepository(ref.watch(dioProvider));
});

final loadCandidatesProvider =
    FutureProvider.family<MatchingCandidatesResult, String>((ref, loadId) {
  return ref.watch(matchingRepositoryProvider).getCandidates(loadId);
});
