class EnvConfig {
  const EnvConfig._();

  /// URL base del backend Spring Boot.
  /// Sobrescribible al compilar con:
  /// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static String get apiV1BaseUrl => '$apiBaseUrl/api/v1';
}
