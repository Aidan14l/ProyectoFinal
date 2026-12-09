import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/app_config.dart';
import '../services/storage_service.dart';
import 'api_exception.dart';

class ApiClient {
  final StorageService _storageService = StorageService();

  /// Se invoca cuando la API responde 401
  Function()? onUnauthorized;

  /// Sin token envia la matricula del capitan, con token envia el token sin Bearer
  Future<Map<String, String>> _getHeaders({bool isMultipart = false}) async {
    final token = await _storageService.getToken();
    final matriculaSaved = await _storageService.getMatricula();
    final matricula = (matriculaSaved != null && matriculaSaved.isNotEmpty)
        ? matriculaSaved
        : AppConfig.captainMatricula;

    final Map<String, String> headers = {
      'Authorization': (token != null && token.isNotEmpty) ? token : matricula,
    };

    if (!isMultipart) {
      headers['Content-Type'] = 'application/json';
      headers['Accept'] = 'application/json';
    }

    return headers;
  }

  Future<dynamic> get(String endpoint, {Map<String, String>? queryParameters}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint')
        .replace(queryParameters: queryParameters);
    final headers = await _getHeaders();

    try {
      final response =
          await http.get(uri, headers: headers).timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  Future<dynamic> post(String endpoint, {dynamic body}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    final headers = await _getHeaders();

    try {
      final response = await http
          .post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    final headers = await _getHeaders();

    try {
      final response = await http
          .put(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  Future<dynamic> delete(String endpoint, {dynamic body}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    final headers = await _getHeaders();

    try {
      final response = await http
          .delete(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  dynamic _processResponse(http.Response response) {
    dynamic decoded;
    try {
      if (response.body.isNotEmpty) {
        decoded = jsonDecode(response.body);
      }
    } catch (_) {
      decoded = response.body;
    }

    String extractErrorMessage(String fallback) {
      if (decoded is Map) {
        if (decoded['error'] != null) return decoded['error'].toString();
        if (decoded['message'] != null) return decoded['message'].toString();
      }
      return response.body.isNotEmpty ? response.body : fallback;
    }

    if (response.statusCode == 401) {
      _storageService.clearSession();
      if (onUnauthorized != null) {
        onUnauthorized!();
      }
      throw ApiException(
        message: extractErrorMessage('No autorizado o sesión expirada (401).'),
        statusCode: 401,
        isUnauthorized: true,
      );
    }

    if (response.statusCode == 429) {
      int? retrySeconds;
      if (decoded is Map && decoded['reintentar_en'] != null) {
        retrySeconds = int.tryParse(decoded['reintentar_en'].toString());
      }
      retrySeconds ??= int.tryParse(response.headers['retry-after'] ?? '');

      throw ApiException(
        message: extractErrorMessage(
          'Límite de peticiones alcanzado (429). Espere ${retrySeconds ?? 60}s antes de reintentar.',
        ),
        statusCode: 429,
        isRateLimited: true,
        retryAfter: retrySeconds,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    throw ApiException(
      message: extractErrorMessage('Error en el servidor (${response.statusCode})'),
      statusCode: response.statusCode,
    );
  }
}