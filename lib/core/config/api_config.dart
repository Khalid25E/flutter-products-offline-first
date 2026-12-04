class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'http://productapi.runasp.net';

  static const String registerEndpoint = '/api/Auth/register';
  static const String loginEndpoint = '/api/Auth/login';
  static const String productsEndpoint = '/api/Products';

  static String productByIdEndpoint(int id) => '$productsEndpoint/$id';

  static const Duration connectTimeout = Duration(seconds: 25);
  static const Duration receiveTimeout = Duration(seconds: 25);
  static const Duration sendTimeout = Duration(seconds: 25);
}
