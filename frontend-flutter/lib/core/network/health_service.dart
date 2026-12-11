import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/network/dio_client.dart';

class BackendHealthStatus {
  const BackendHealthStatus({
    required this.isHealthy,
    required this.statusLabel,
    this.details,
  });

  final bool isHealthy;
  final String statusLabel;
  final String? details;
}

class HealthService {
  const HealthService(this._dio);

  final Dio _dio;

  Future<BackendHealthStatus> checkHealth() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/actuator/health');
      final status = response.data?['status']?.toString() ?? 'UNKNOWN';
      return BackendHealthStatus(
        isHealthy: status.toUpperCase() == 'UP',
        statusLabel: status,
        details: 'HTTP ${response.statusCode}',
      );
    } on DioException catch (e) {
      return BackendHealthStatus(
        isHealthy: false,
        statusLabel: 'OFFLINE',
        details: e.message ?? 'No se pudo conectar al servidor',
      );
    }
  }
}

final healthServiceProvider = Provider<HealthService>((ref) {
  return HealthService(ref.watch(dioProvider));
});

final backendHealthProvider = FutureProvider<BackendHealthStatus>((ref) {
  return ref.watch(healthServiceProvider).checkHealth();
});
