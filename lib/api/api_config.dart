class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.100.112:5000/api',
  );

  static const Duration timeout = Duration(seconds: 15);
}
