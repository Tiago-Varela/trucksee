import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';
import 'package:truck_see/features/company_loads/domain/load_models.dart';

class LoadApiException implements Exception {
  const LoadApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LoadRepository {
  const LoadRepository(this._dio);

  final Dio _dio;

  Future<List<LoadItem>> listMyLoads() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/v1/loads/me');
      final items = response.data ?? const [];
      return items
          .whereType<Map<String, dynamic>>()
          .map(LoadItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw LoadApiException(
        _extractMessage(e, 'No se pudieron obtener tus cargas'),
      );
    }
  }

  Future<LoadItem> createLoad(CreateLoadPayload payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/loads',
        data: payload.toJson(),
      );
      return LoadItem.fromJson(response.data!);
    } on DioException catch (e) {
      throw LoadApiException(
        _extractMessage(e, 'No se pudo publicar la carga'),
      );
    }
  }

  String _extractMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final fieldErrors = data['fieldErrors'];
      if (fieldErrors is Map && fieldErrors.isNotEmpty) {
        return fieldErrors.values.first.toString();
      }
      final msg = data['message']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return fallback;
  }
}

final loadRepositoryProvider = Provider<LoadRepository>((ref) {
  return LoadRepository(ref.watch(dioProvider));
});
