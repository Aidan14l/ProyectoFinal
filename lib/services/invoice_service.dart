import '../core/network/api_client.dart';
import '../models/invoice_model.dart';

class InvoiceService {
  final ApiClient _apiClient;

  InvoiceService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Calcular totales antes de emitir
  Future<Map<String, dynamic>> calculateInvoice({
    required String encfType,
    required List<InvoiceItemModel> items,
  }) async {
    final response = await _apiClient.post(
      '/facturas/calcular',
      body: {
        'tipo_ecf': encfType,
        'items': items.map((i) => i.toJson()).toList(),
      },
    );

    return _parseResponse(response);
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
      if (clientRnc.isNotEmpty) 'rnc': clientRnc,
      if (clientName.isNotEmpty) 'razon_social': clientName,
      'latitud': latitude,
      'longitud': longitude,
      'items': items.map((i) => i.toJson()).toList(),
    };

    final response = await _apiClient.post('/facturas', body: body);

    return InvoiceModel.fromJson(_parseResponse(response));
  }

  /// Consultar estado de la factura en DGII
  Future<InvoiceModel> checkDgiiStatus(String invoiceId) async {
    final response = await _apiClient.get('/facturas/$invoiceId/estado');

    return InvoiceModel.fromJson(_parseResponse(response));
  }

  /// Obtener lista de facturas paginada
  Future<List<InvoiceModel>> getInvoices({
    int page = 1,
    int limit = 15,
    String? query,
  }) async {
    final queryParams = {
      'page': page.toString(),
      'limit': limit.toString(),
      if (query != null && query.isNotEmpty) 'q': query,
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

  /// Obtener detalle de factura
  Future<InvoiceModel> getInvoiceById(String id) async {
    final response = await _apiClient.get('/facturas/$id');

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
