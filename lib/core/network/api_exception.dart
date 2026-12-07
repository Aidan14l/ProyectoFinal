/// Excepción personalizada para manejar respuestas de la API
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isUnauthorized; // HTTP 401
  final bool isRateLimited;  // HTTP 429

  ApiException({
    required this.message,
    this.statusCode,
    this.isUnauthorized = false,
    this.isRateLimited = false,
  });

  @override
  String toString() => message;
}
