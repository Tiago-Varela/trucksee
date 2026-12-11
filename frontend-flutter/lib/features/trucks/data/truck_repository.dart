import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';
import 'package:truck_see/features/trucks/domain/truck_models.dart';

class TruckApiException implements Exception {
  const TruckApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TruckRepository {
  const TruckRepository(this._dio);

  final Dio _dio;

  Future<List<Truck>> listMyTrucks() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/v1/trucks/me');
      final items = response.data ?? const [];
      return items
          .whereType<Map<String, dynamic>>()
          .map(Truck.fromJson)
          .toList();
    } on DioException catch (e) {
      throw TruckApiException(
        _extractMessage(e, 'No se pudo cargar tu flota de camiones'),
      );
    }
  }

  Future<Truck> createTruck(CreateTruckPayload payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/trucks',
        data: payload.toJson(),
      );
      return Truck.fromJson(response.data!);
    } on DioException catch (e) {
      throw TruckApiException(
        _extractMessage(e, 'No se pudo registrar el camión'),
      );
    }
  }

  Future<Truck> activateTruck(String truckId) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/trucks/$truckId/activate',
      );
      return Truck.fromJson(response.data!);
    } on DioException catch (e) {
      throw TruckApiException(
        _extractMessage(e, 'No se pudo activar el camión'),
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

final truckRepositoryProvider = Provider<TruckRepository>((ref) {
  return TruckRepository(ref.watch(dioProvider));
});
