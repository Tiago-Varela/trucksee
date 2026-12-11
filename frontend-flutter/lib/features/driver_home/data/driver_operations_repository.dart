import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';
import 'package:truck_see/features/auth/domain/auth_models.dart';
import 'package:truck_see/features/driver_home/domain/driver_offer_models.dart';

class DriverApiException implements Exception {
  const DriverApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DriverOperationsRepository {
  const DriverOperationsRepository(this._dio);

  final Dio _dio;

  Future<DriverProfile> getMyProfile() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/drivers/me');
      return DriverProfile.fromJson(response.data!);
    } on DioException catch (e) {
      throw DriverApiException(
        _extractMessage(e, 'No se pudo cargar tu perfil de chofer'),
      );
    }
  }

  Future<DriverProfile> updateAvailability(String status) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/drivers/me/availability',
        data: {'status': status},
      );
      return DriverProfile.fromJson(response.data!);
    } on DioException catch (e) {
      throw DriverApiException(
        _extractMessage(e, 'No se pudo cambiar tu disponibilidad'),
      );
    }
  }

  Future<DriverProfile> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/drivers/me/location',
        data: {'latitude': latitude, 'longitude': longitude},
      );
      return DriverProfile.fromJson(response.data!);
    } on DioException catch (e) {
      throw DriverApiException(
        _extractMessage(e, 'No se pudo actualizar tu ubicación GPS'),
      );
    }
  }

  Future<List<DriverOffer>> listOffers() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/v1/trips/offers');
      final raw = response.data ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(DriverOffer.fromJson)
          .toList();
    } on DioException catch (e) {
      throw DriverApiException(
        _extractMessage(e, 'No se pudieron obtener las ofertas disponibles'),
      );
    }
  }

  Future<AcceptedTrip> acceptLoad(String loadId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/loads/$loadId/accept',
      );
      return AcceptedTrip.fromJson(response.data!);
    } on DioException catch (e) {
      throw DriverApiException(
        _extractMessage(e, 'No se pudo aceptar el viaje'),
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

final driverOperationsRepositoryProvider =
    Provider<DriverOperationsRepository>((ref) {
  return DriverOperationsRepository(ref.watch(dioProvider));
});
