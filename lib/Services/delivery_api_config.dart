class DeliveryApiConfig {
  DeliveryApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'DELIVERY_API_BASE_URL',
    defaultValue: 'http://10.168.129.247:8080/api',
  );
}
