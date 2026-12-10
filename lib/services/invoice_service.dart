import 'dart:typed_data';
import '../core/network/api_client.dart';
import '../models/invoice_model.dart';

class InvoiceService {
  final ApiClient _apiClient;

  InvoiceService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Calcular totales antes de emitir
  Future<Map<String, dynamic>> calculateInvoice({
    required String encfType,
    String clientRnc = '',
    String clientName = '',
    required List<InvoiceItemModel> items,
  }) async {
    final response = _parseResponse(await _apiClient.post('/facturas/calcular', body: {
      'tipo_ecf': encfType,
      if (clientRnc.trim().isNotEmpty) 'rnc_receptor': clientRnc.trim(),
      if (clientName.trim().isNotEmpty) 'razon_social_receptor': clientName.trim(),
      'items': items.map((i) => <String, dynamic>{...i.toJson(), if (encfType == '44') 'tasa_itbis': 0}).toList(),
    }));
    final raw = response['calculo'];
    if (raw is! Map) throw FormatException('Cálculo inválido');
    final result = Map<String, dynamic>.from(raw);
    if (result['valida_para_emitir'] != true) {
      throw Exception('Factura no válida: ${result['avisos']}');
    }
    return {...result, 'itbis': result['total_itbis']};
  }

  /// Emitir factura electrónica ante DGII
  Future<InvoiceModel> emitInvoice({
    required String encfType,
    required String clientRnc,
    required String clientName,
    required List<InvoiceItemModel> items,
    required double subtotal,
    required double itbis,
    required double total,
    required double latitude,
    required double longitude,
  }) async {
    final body = {
      'tipo_ecf': encfType,
      if (clientRnc.isNotEmpty) 'rnc_receptor': clientRnc,
      if (clientName.isNotEmpty) 'razon_social_receptor': clientName,
      'latitud': latitude,
      'longitud': longitude,
      'items': items.map((i) => <String, dynamic>{...i.toJson(), if (encfType == '44') 'tasa_itbis': 0}).toList(),
    };

    final response = await _apiClient.post('/facturas', body: body);

    return InvoiceModel.fromJson(_parseResponse(response));
  }

  /// Consultar estado de la factura en DGII
  Future<InvoiceModel> checkDgiiStatus(String invoiceId, {required InvoiceModel current}) async {
    final response = _parseResponse(await _apiClient.get('/facturas/${Uri.encodeComponent(invoiceId)}/estado'));
    if (response['estado_dgii'] == null || response['es_final'] is! bool) {
      throw FormatException('Estado DGII inválido');
    }
    return current.withStatus(response);
  }

  /// Obtener lista de facturas paginada
  Future<List<InvoiceModel>> getInvoices({
    int page = 1,
    int limit = 15,
    String? query,
  }) async {
    final queryParams = {
      'pagina': page.toString(),
      'por_pagina': limit.toString(),
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };

    final response = await _apiClient.get(
      '/facturas',
      queryParameters: queryParams,
    );

    List dynamicList = [];

    if (response is List) {
      dynamicList = response;
    } else if (response is Map) {
      if (response['ok'] == false) {
        throw Exception(response['error'] ?? 'Error al obtener facturas');
      }

      if (response['data'] is List) {
        dynamicList = response['data'];
      } else if (response['facturas'] is List) {
        dynamicList = response['facturas'];
      }
    }

    return dynamicList
        .map((item) => InvoiceModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Map<String, dynamic>> verifyInvoice(String code) async {
    final isNcf = RegExp(r'^E\d{12}$', caseSensitive: false).hasMatch(code);
    final result = await _apiClient.get('/facturas/verificar', queryParameters: {
      if (isNcf) 'ncf': code.toUpperCase() else 'qr': code,
    });
    if (result is! Map || result['ok'] != true) throw Exception('Verificación fallida: $result');
    return Map<String, dynamic>.from(result);
  }

  Future<List<Map<String, dynamic>>> getAttachments(String id) async {
    final r = await _apiClient.get('/facturas/${Uri.encodeComponent(id)}/adjuntos');
    if (r is! Map || r['ok'] != true || r['adjuntos'] is! List) throw Exception('No se pudieron cargar los adjuntos');
    return (r['adjuntos'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }
  Future<Map<String, dynamic>> uploadAttachment(String id, String path) async {
    final r = await _apiClient.uploadImage('/facturas/${Uri.encodeComponent(id)}/adjuntos', path, 'archivo', fields: {'categoria':'foto', 'descripcion':'Foto de factura'});
    if (r is! Map || r['ok'] != true || r['adjunto'] is! Map) throw Exception('No se guardó el adjunto');
    return Map<String, dynamic>.from(r['adjunto']);
  }
  Future<String> shareLink(String id) async {
    final r = await _apiClient.post('/facturas/${Uri.encodeComponent(id)}/compartir', body: {'horas':24});
    if (r is! Map || r['ok'] != true || r['url'] == null) throw Exception('No se generó el enlace');
    return r['url'].toString();
  }
  Future<Uint8List> downloadPdf(String id) => _apiClient.getPdf('/facturas/${Uri.encodeComponent(id)}/pdf');

  /// Obtener detalle de factura
  Future<InvoiceModel> getInvoiceById(String id) async {
    final response = await _apiClient.get('/facturas/${Uri.encodeComponent(id)}');

    return InvoiceModel.fromJson(_parseResponse(response));
  }

  /// Procesar respuestas de la API
  Map<String, dynamic> _parseResponse(dynamic response) {
    if (response is Map<String, dynamic>) {
      if (response['ok'] == false) {
        throw Exception(response['error'] ?? 'Error en la API');
      }

      if (response['data'] is Map) {
        return Map<String, dynamic>.from(response['data']);
      }

      if (response['factura'] is Map) {
        return Map<String, dynamic>.from(response['factura']);
      }

      return response;
    }

    throw FormatException('Respuesta inválida de la API');
  }
}
