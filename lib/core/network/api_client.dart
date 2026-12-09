import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/app_config.dart';
import '../services/storage_service.dart';
import 'api_exception.dart';

class ApiClient {
  final StorageService _storageService = StorageService();

  Function()? onUnauthorized;

  /// Obtener encabezados según el tipo de autenticación.
  Future<Map<String, String>> _getHeaders({
    bool isMultipart = false,
    bool useMatricula = false,
  }) async {
    final token = await _storageService.getToken();
    final authorization = useMatricula || token == null || token.isEmpty
        ? AppConfig.captainMatricula : token;

    final Map<String, String> headers = {'Authorization': authorization};

    if (!isMultipart) {
      headers['Content-Type'] = 'application/json';
      headers['Accept'] = 'application/json';
    }

    return headers;
  }

  Future<Uint8List> getPdf(String endpoint) async {
    final headers = await _getHeaders();
    headers['Accept'] = 'application/pdf';
    final response = await http.get(Uri.parse('${AppConfig.baseUrl}$endpoint'), headers: headers).timeout(AppConfig.requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await _processResponse(response);
    }
    final bytes = response.bodyBytes;
    if (bytes.length < 5 || ascii.decode(bytes.take(5).toList(), allowInvalid: true) != '%PDF-') {
      throw FormatException('La API no devolvió un PDF válido');
    }
    return bytes;
  }

  Future<dynamic> uploadImage(String endpoint, String path, String field, {Map<String, String> fields = const {}}) async {
    final file = await http.MultipartFile.fromPath(field, path);
    if (file.length > 6 * 1024 * 1024) throw ApiException(message: 'La imagen supera 6 MB');
    final request = http.MultipartRequest('POST', Uri.parse('${AppConfig.baseUrl}$endpoint'));
    request.headers.addAll(await _getHeaders(isMultipart: true));
    request.fields.addAll(fields);
    request.files.add(file);
    final response = await http.Response.fromStream(await request.send().timeout(AppConfig.requestTimeout)).timeout(AppConfig.requestTimeout);
    return _processResponse(response);
  }

  /// GET
  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? queryParameters,
    bool useMatricula = false,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint')
        .replace(queryParameters: queryParameters);

    final headers = await _getHeaders(useMatricula: useMatricula);

    try {
      final response = await http
          .get(uri, headers: headers)
          .timeout(AppConfig.requestTimeout);

      return _processResponse(response, usesSession: !useMatricula);
    } catch (e) {
      if (e is ApiException) rethrow;

      throw ApiException(message: 'Error de conexión a la red: $e');
    }
  }

  /// POST
  Future<dynamic> post(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');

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

  /// PUT
  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');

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

  /// DELETE
  Future<dynamic> delete(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');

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

  /// Procesar las respuestas de la API.
  Future<dynamic> _processResponse(
    http.Response response, {
    bool usesSession = true,
  }) async {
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
        if (decoded['error'] != null) {
          return decoded['error'].toString();
        }

        if (decoded['message'] != null) {
          return decoded['message'].toString();
        }

        if (decoded['detail'] != null) {
          return decoded['detail'].toString();
        }
      }

      return response.body.isNotEmpty ? response.body : fallback;
    }

    // Error de autenticación.
    if (response.statusCode == 401) {
      if (usesSession) {
        await _storageService.clearSession();
        onUnauthorized?.call();
      }

      throw ApiException(
        message: extractErrorMessage(
          usesSession
              ? 'No autorizado o sesión expirada (401).'
              : 'Matrícula no autorizada (401).',
        ),
        statusCode: 401,
        isUnauthorized: usesSession,
      );
    }

    // Límite de peticiones.
    if (response.statusCode == 429) {
      int? retrySeconds;

      if (decoded is Map && decoded['reintentar_en'] != null) {
        retrySeconds = int.tryParse(decoded['reintentar_en'].toString());
      }

      retrySeconds ??= int.tryParse(response.headers['retry-after'] ?? '');

      throw ApiException(
        message: extractErrorMessage(
          'Límite de peticiones alcanzado (429). '
          'Espere ${retrySeconds ?? 60}s antes de reintentar.',
        ),
        statusCode: 429,
        isRateLimited: true,
        retryAfter: retrySeconds,
      );
    }

    // Respuesta exitosa.
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    // Otros errores.
    throw ApiException(
      message: extractErrorMessage(
        'Error en el servidor (${response.statusCode})',
      ),
      statusCode: response.statusCode,
    );
  }
}
