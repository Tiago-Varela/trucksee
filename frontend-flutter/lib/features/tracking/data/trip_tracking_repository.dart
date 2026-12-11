import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';
import 'package:truck_see/features/tracking/domain/trip_tracking_models.dart';

class TripTrackingApiException implements Exception {
  const TripTrackingApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TripTrackingRepository {
  const TripTrackingRepository(this._dio);

  final Dio _dio;

  Future<List<TripDetail>> getDriverActiveTrips() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/v1/trips/active');
      final list = response.data ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(TripDetail.fromJson)
          .toList();
    } on DioException catch (e) {
      throw TripTrackingApiException(
        _extractMessage(e, 'No se pudo cargar el viaje activo'),
      );
    }
  }

  Future<List<TripDetail>> getCompanyActiveTrips() async {
    try {
      final response =
          await _dio.get<List<dynamic>>('/api/v1/trips/company/active');
      final list = response.data ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(TripDetail.fromJson)
          .toList();
    } on DioException catch (e) {
      throw TripTrackingApiException(
        _extractMessage(e, 'No se pudieron cargar los viajes activos'),
      );
    }
  }

  Future<TripDetail> getTripDetail(String tripId) async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/v1/trips/$tripId');
      return TripDetail.fromJson(response.data!);
    } on DioException catch (e) {
      throw TripTrackingApiException(
        _extractMessage(e, 'No se pudo consultar el detalle del viaje'),
      );
    }
  }

  Future<List<TripLocationPoint>> getTripLocations(String tripId) async {
    try {
      final response =
          await _dio.get<List<dynamic>>('/api/v1/trips/$tripId/locations');
      final list = response.data ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(TripLocationPoint.fromJson)
          .toList();
    } on DioException catch (e) {
      throw TripTrackingApiException(
        _extractMessage(e, 'No se pudo cargar el recorrido del viaje'),
      );
    }
  }

  Future<TripDetail> advanceStatus({
    required String tripId,
    required TripStatus nextStatus,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/v1/trips/$tripId/status',
        data: {'status': nextStatus.toApi()},
      );
      return TripDetail.fromJson(response.data!);
    } on DioException catch (e) {
      throw TripTrackingApiException(
        _extractMessage(e, 'No se pudo actualizar el estado del viaje'),
      );
    }
  }

  Future<TripLocationPoint> sendLocation({
    required String tripId,
    required double latitude,
    required double longitude,
    double? speedKmh,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/trips/$tripId/location',
        data: {
          'latitude': latitude,
          'longitude': longitude,
          'speedKmh': ?speedKmh,
        },
      );
      return TripLocationPoint.fromJson(response.data!);
    } on DioException catch (e) {
      throw TripTrackingApiException(
        _extractMessage(e, 'No se pudo enviar la telemetría GPS'),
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

final tripTrackingRepositoryProvider = Provider<TripTrackingRepository>((ref) {
  return TripTrackingRepository(ref.watch(dioProvider));
});
