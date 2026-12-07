import '../core/network/api_client.dart';
import '../models/invoice_model.dart';

class InvoiceService {
  final ApiClient _apiClient;

  InvoiceService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Emitir factura electrónica ante DGII
  Future<InvoiceModel> emitInvoice({
    required String encfType, // '31' o '32'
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
      'encfType': encfType,
      'tipo': encfType,
      'clientRnc': clientRnc,
      'rnc': clientRnc,
      'clientName': clientName,
      'items': items.map((i) => i.toJson()).toList(),
      'subtotal': subtotal,
      'itbis': itbis,
      'total': total,
      'latitude': latitude,
      'lat': latitude,
      'longitude': longitude,
      'lng': longitude,
    };

    final response = await _apiClient.post('/invoices', body: body);

    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }

    return InvoiceModel.fromJson(data);
  }

  /// Consultar estado de la factura en DGII por ID o TrackId (sin polling agresivo)
  Future<InvoiceModel> checkDgiiStatus(String invoiceId) async {
    final response = await _apiClient.get('/invoices/$invoiceId/status');

    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }

    return InvoiceModel.fromJson(data);
  }

  /// Obtener lista de facturas paginada
  Future<List<InvoiceModel>> getInvoices({int page = 1, int limit = 15, String? query}) async {
    final queryParams = {
      'page': page.toString(),
      'limit': limit.toString(),
      if (query != null && query.isNotEmpty) 'q': query,
    };

    final response = await _apiClient.get('/invoices', queryParameters: queryParams);

    List dynamicList = [];
    if (response is List) {
      dynamicList = response;
    } else if (response is Map && response.containsKey('data') && response['data'] is List) {
      dynamicList = response['data'];
    } else if (response is Map && response.containsKey('invoices') && response['invoices'] is List) {
      dynamicList = response['invoices'];
    }

    return dynamicList.map((item) => InvoiceModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  /// Obtener detalle de factura
  Future<InvoiceModel> getInvoiceById(String id) async {
    final response = await _apiClient.get('/invoices/$id');
    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }
    return InvoiceModel.fromJson(data);
  }
}
