import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/app_config.dart';
import '../services/storage_service.dart';
import 'api_exception.dart';

class ApiClient {
  final StorageService _storageService = StorageService();
  
  /// Callback opcional invocado cuando la API retorna HTTP 401 (token expirado)
  Function()? onUnauthorized;

  /// Retorna los headers necesarios con el formato de autorización requerido:
  /// - Sin token: Matrícula del capitán en el header Authorization
  /// - Con token: Token de sesión SIN prefijo "Bearer"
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

  /// Petición GET
  Future<dynamic> get(String endpoint, {Map<String, String>? queryParameters}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint').replace(queryParameters: queryParameters);
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers).timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  /// Petición POST
  Future<dynamic> post(String endpoint, {dynamic body}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    final headers = await _getHeaders();

    try {
      final response = await http
          .post(uri, headers: headers, body: body != null ? jsonEncode(body) : null)
          .timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  /// Petición PUT
  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    final headers = await _getHeaders();

    try {
      final response = await http
          .put(uri, headers: headers, body: body != null ? jsonEncode(body) : null)
          .timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  /// Petición DELETE
  Future<dynamic> delete(String endpoint, {dynamic body}) async {
    final Uri uri = Uri.parse('${AppConfig.baseUrl}$endpoint');
    final headers = await _getHeaders();

    try {
      final response = await http
          .delete(uri, headers: headers, body: body != null ? jsonEncode(body) : null)
          .timeout(AppConfig.requestTimeout);
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  /// Procesamiento y validación centralizada de respuestas
  dynamic _processResponse(http.Response response) {
    dynamic decoded;
    try {
      if (response.body.isNotEmpty) {
        decoded = jsonDecode(response.body);
      }
    } catch (_) {
      decoded = response.body;
    }

    // Regla crítica: Manejo de HTTP 401 (Sesión o token expirado)
    if (response.statusCode == 401) {
      _storageService.clearSession();
      if (onUnauthorized != null) {
        onUnauthorized!();
      }
      final msg = (decoded is Map && decoded.containsKey('message'))
          ? decoded['message']
          : 'Sesión expirada o token inválido (401).';
      throw ApiException(message: msg, statusCode: 401, isUnauthorized: true);
    }

    // Regla crítica: Manejo de HTTP 429 (Límite de peticiones alcanzado)
    if (response.statusCode == 429) {
      final msg = (decoded is Map && decoded.containsKey('message'))
          ? decoded['message']
          : 'Límite de peticiones alcanzado (Rate Limit 429). Por favor espere antes de reintentar.';
      throw ApiException(message: msg, statusCode: 429, isRateLimited: true);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    // Manejo de errores con mensaje retornado por el servidor
    String errorMessage = 'Error en el servidor (${response.statusCode})';
    if (decoded is Map && decoded.containsKey('message')) {
      errorMessage = decoded['message'].toString();
    } else if (decoded is Map && decoded.containsKey('error')) {
      errorMessage = decoded['error'].toString();
    } else if (response.body.isNotEmpty) {
      errorMessage = response.body;
    }

    throw ApiException(message: errorMessage, statusCode: response.statusCode);
  }
}
