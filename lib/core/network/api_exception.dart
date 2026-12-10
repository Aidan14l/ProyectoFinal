/// Excepción personalizada para manejar respuestas de la API
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;
  final bool isUnauthorized; // HTTP 401
  final bool isRateLimited;  // HTTP 429
  final int? retryAfter; // Tiempo en segundos para reintentar después de un 429

  ApiException({
    required this.message,
    this.statusCode,
    this.isNetworkError = false,
    this.isUnauthorized = false,
    this.isRateLimited = false,
    this.retryAfter,
  });

  @override
  String toString() => message;
}
