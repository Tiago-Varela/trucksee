import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:truck_see/core/config/env_config.dart';
import 'package:truck_see/core/network/auth_interceptor.dart';
import 'package:truck_see/core/storage/secure_token_storage.dart';

BaseOptions _baseOptions() => BaseOptions(
      baseUrl: EnvConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

/// Cliente sin interceptor usado internamente para /api/v1/auth/refresh.
final rawDioProvider = Provider<Dio>((ref) => Dio(_baseOptions()));

final sessionExpiredSignalProvider = StateProvider<int>((ref) => 0);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(_baseOptions());
  final refreshDio = ref.watch(rawDioProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

  dio.interceptors.add(
    AuthInterceptor(
      dio: dio,
      refreshDio: refreshDio,
      tokenStorage: tokenStorage,
      onSessionExpired: () {
        ref.read(sessionExpiredSignalProvider.notifier).state++;
      },
    ),
  );

  return dio;
});
