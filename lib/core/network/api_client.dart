import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/app_config.dart';
import '../services/storage_service.dart';
import 'api_exception.dart';

class ApiClient {
  final StorageService _storageService = StorageService();

  static Function()? _unauthorized;
  set onUnauthorized(Function()? callback) => _unauthorized = callback;
  Function()? get onUnauthorized => _unauthorized;
  static final cachedReads = ValueNotifier<Set<String>>({});
  static final networkUnavailable = ValueNotifier<bool>(false);

  static bool _isNetworkFailure(Object e) => e is SocketException ||
      e is http.ClientException || e is TimeoutException || e is HttpException || e is HandshakeException;

  static ApiException _networkError(Object e, {bool write = false}) {
    networkUnavailable.value = true;
    return ApiException(message: write && e is TimeoutException
        ? 'No se recibió confirmación del servidor. Revise los registros antes de repetir la operación.'
        : write ? 'No hay conexión con el servidor. Compruebe internet y revise si se guardó antes de reintentar.'
        : 'No hay conexión con el servidor. Compruebe internet e inténtelo nuevamente.', isNetworkError: true);
  }

  // Shared by every ApiClient instance in this isolate. Reserve before sending,
  // including failed/uncertain requests, so concurrent calls cannot exceed limits.
  static final _allCalls = <DateTime>[];
  static final _loginCalls = <DateTime>[];
  static final _emissions = <DateTime>[];
  static DateTime? _blockedUntil;
  static const _minute = Duration(minutes: 1);
  static const _day = Duration(days: 1);

  static int _secondsUntil(DateTime until, DateTime now) {
    final ms = until.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  static void _checkWindow(List<DateTime> calls, int limit,
      Duration window, DateTime now, String label) {
    final active = calls.where((t) => t.add(window).isAfter(now)).toList();
    if (active.length >= limit) {
      final seconds = _secondsUntil(active[active.length - limit].add(window), now);
      throw ApiException(message: '$label. Espere $seconds s antes de reintentar.',
          isRateLimited: true, statusCode: 429, retryAfter: seconds);
    }
  }

  static void _reserve(String method, String endpoint) {
    final now = DateTime.now().toUtc();
    final until = _blockedUntil;
    if (until != null && until.isAfter(now)) {
      final seconds = _secondsUntil(until, now);
      throw ApiException(message: 'Límite de la API alcanzado. Espere $seconds s antes de reintentar.',
          isRateLimited: true, statusCode: 429, retryAfter: seconds);
    }
    _allCalls.removeWhere((t) => !t.add(_minute).isAfter(now));
    _loginCalls.removeWhere((t) => !t.add(_minute).isAfter(now));
    _emissions.removeWhere((t) => !t.add(_day).isAfter(now));
    final path = Uri.parse(endpoint).path.replaceFirst(RegExp(r'/+$'), '');
    final login = method == 'POST' && path == '/auth/login';
    final emission = method == 'POST' && (path == '/facturas' ||
        RegExp(r'^/facturas/[^/]+/nota-(credito|debito)$').hasMatch(path) ||
        RegExp(r'^/borradores/[^/]+/emitir$').hasMatch(path));
    _checkWindow(_allCalls, 120, _minute, now, 'Límite de 120 llamadas por minuto');
    if (login) _checkWindow(_loginCalls, 20, _minute, now, 'Límite de 20 inicios de sesión por minuto');
    if (emission) {
      _checkWindow(_emissions, 10, _minute, now, 'Límite de 10 emisiones por minuto');
      _checkWindow(_emissions, 200, _day, now, 'Límite de 200 emisiones por día');
    }
    _allCalls.add(now);
    if (login) _loginCalls.add(now);
    if (emission) _emissions.add(now);
  }

  static int _applyRetryAfter(http.Response response) {
    final now = DateTime.now().toUtc();
    final header = response.headers['retry-after'];
    int? seconds = int.tryParse(header ?? '');
    if (seconds == null && header != null) {
      try { seconds = _secondsUntil(HttpDate.parse(header), now); } catch (_) {}
    }
    try {
      final body = jsonDecode(response.body);
      if (body is Map) {
        final value = double.tryParse('${body['reintentar_en']}');
        if (value != null && value.isFinite && value >= 0) {
          final bodySeconds = value.ceil();
          if (seconds == null || bodySeconds > seconds) seconds = bodySeconds;
        }
      }
    } catch (_) {}
    final wait = seconds == null || seconds <= 0 ? 60 : seconds;
    final candidate = now.add(Duration(seconds: wait));
    if (_blockedUntil == null || candidate.isAfter(_blockedUntil!)) {
      _blockedUntil = candidate;
    }
    return _secondsUntil(_blockedUntil!, now);
  }

  Future<http.Response> _request(String method, String endpoint,
      Future<http.Response> Function() action) async {
    _reserve(method, endpoint);
    final response = await action().timeout(AppConfig.requestTimeout);
    networkUnavailable.value = false;
    if (response.statusCode == 429) _applyRetryAfter(response);
    return response;
  }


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
    final key = 'offline_private_pdf_$endpoint';
    final prefs = await SharedPreferences.getInstance();
    final token = await _storageService.getToken();
    if (token != headers['Authorization']) throw ApiException(message: 'Sesión no disponible.');
    try {
      final response = await _request('GET', endpoint, () => http.get(Uri.parse('${AppConfig.baseUrl}$endpoint'), headers: headers));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await _processResponse(response);
      }
      final bytes = response.bodyBytes;
      if (bytes.length < 5 || ascii.decode(bytes.take(5).toList(), allowInvalid: true) != '%PDF-') {
        throw FormatException('La API no devolvió un PDF válido');
      }
      if (token != null && token == await _storageService.getToken() && bytes.length <= 2 * 1024 * 1024) {
        try {
          final keys = prefs.getKeys().where((k) => k.startsWith('offline_private_pdf_') && k != key).toList();
          while (keys.length >= 5) { await prefs.remove(keys.removeAt(0)); }
          await prefs.setString(key, base64Encode(bytes));
        } catch (_) {}
      }
      cachedReads.value = {...cachedReads.value}..remove(endpoint);
      return bytes;
    } catch (e) {
      if (!_isNetworkFailure(e)) rethrow;
      final failure = _networkError(e);
      final cached = prefs.getString(key);
      if (cached != null && token != null && token == await _storageService.getToken()) {
        try {
          final bytes = base64Decode(cached);
          cachedReads.value = {...cachedReads.value, endpoint};
          return bytes;
        } catch (_) {}
      }
      throw failure;
    }
  }

  Future<dynamic> uploadImage(String endpoint, String path, String field, {Map<String, String> fields = const {}}) async {
    final file = await http.MultipartFile.fromPath(field, path);
    if (file.length > 6 * 1024 * 1024) throw ApiException(message: 'La imagen supera 6 MB');
    final request = http.MultipartRequest('POST', Uri.parse('${AppConfig.baseUrl}$endpoint'));
    request.headers.addAll(await _getHeaders(isMultipart: true));
    request.fields.addAll(fields);
    request.files.add(file);
    try {
      final response = await _request('POST', endpoint, () async => http.Response.fromStream(await request.send()));
      return await _processResponse(response);
    } catch (e) {
      if (_isNetworkFailure(e)) throw _networkError(e, write: true);
      rethrow;
    }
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

    final public = ['/tasas','/catalogos'].any((p) => endpoint == p || endpoint.startsWith('$p/'));
    final private = !useMatricula && (await _storageService.getToken())?.isNotEmpty == true &&
        (['/clientes','/productos','/facturas','/estadisticas','/borradores','/empresa','/noticias','/videos','/foro/preguntas'].contains(endpoint) ||
        RegExp(r'^/(clientes|productos|borradores|noticias|videos)/[^/]+$').hasMatch(endpoint) ||
        RegExp(r'^/foro/preguntas/[^/]+$').hasMatch(endpoint) ||
        (RegExp(r'^/facturas/[^/]+(/adjuntos)?$').hasMatch(endpoint) && !['/facturas/verificar','/facturas/cercanas'].contains(endpoint)));
    final cacheable = public || private;
    final cacheKey = 'offline_${private ? 'private' : 'public'}_$uri';
    dynamic result;
    try {
      final response = await _request('GET', endpoint, () => http.get(uri, headers: headers));
      result = await _processResponse(response, usesSession: !useMatricula);
    } catch (e) {
      if (!_isNetworkFailure(e)) rethrow;
      final failure = _networkError(e);
      if (cacheable) {
        final p = await SharedPreferences.getInstance();
        final cached = p.getString(cacheKey);
        if (cached != null && (!private || await _storageService.getToken() == headers['Authorization'])) {
          try {
            final data = jsonDecode(cached);
            cachedReads.value = {...cachedReads.value, endpoint};
            return data;
          } catch (_) {}
        }
      }
      throw failure;
    }
    if (cachedReads.value.contains(endpoint)) {
      cachedReads.value = {...cachedReads.value}..remove(endpoint);
    }
    if (cacheable && result != null && !(result is Map && result['ok'] == false)) {
      try {
        final p = await SharedPreferences.getInstance();
        if (!private || await _storageService.getToken() == headers['Authorization']) {
          await p.setString(cacheKey, jsonEncode(result));
        }
      } catch (_) {}
    }
    return result;
  }

  /// POST
  Future<dynamic> post(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');

    final headers = await _getHeaders();

    try {
      final response = await _request('POST', endpoint, () => http
          .post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          ));

      return await _processResponse(response);
    } catch (e) {
      if (_isNetworkFailure(e)) throw _networkError(e, write: true);
      rethrow;
    }
  }

  /// PUT
  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');

    final headers = await _getHeaders();

    try {
      final response = await _request('PUT', endpoint, () => http
          .put(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          ));

      return await _processResponse(response);
    } catch (e) {
      if (_isNetworkFailure(e)) throw _networkError(e, write: true);
      rethrow;
    }
  }

  /// DELETE
  Future<dynamic> delete(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$endpoint');

    final headers = await _getHeaders();

    try {
      final response = await _request('DELETE', endpoint, () => http
          .delete(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          ));

      return await _processResponse(response);
    } catch (e) {
      if (_isNetworkFailure(e)) throw _networkError(e, write: true);
      rethrow;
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
        cachedReads.value = {};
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
      final retrySeconds = _secondsUntil(
          _blockedUntil ?? DateTime.now().toUtc().add(const Duration(seconds: 60)),
          DateTime.now().toUtc());
      String message = 'Límite de peticiones alcanzado (429).';
      if (decoded is Map) {
        final detail = decoded['error'] ?? decoded['mensaje'] ?? decoded['message'] ?? decoded['detail'];
        if (detail is String && detail.trim().isNotEmpty) message = detail;
      }
      throw ApiException(
        message: '$message Espere $retrySeconds s antes de reintentar.',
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
