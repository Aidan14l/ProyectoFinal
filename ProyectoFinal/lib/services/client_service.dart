import '../core/network/api_client.dart';
import '../models/client_model.dart';

class ClientService {
  final ApiClient _apiClient;

  ClientService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener lista de clientes con búsqueda opcional
  Future<List<ClientModel>> getClients({String? query}) async {
    final queryParams = query != null && query.isNotEmpty ? {'q': query, 'search': query} : null;
    final response = await _apiClient.get('/clients', queryParameters: queryParams);

    List dynamicList = [];
    if (response is List) {
      dynamicList = response;
    } else if (response is Map && response.containsKey('data') && response['data'] is List) {
      dynamicList = response['data'];
    } else if (response is Map && response.containsKey('clients') && response['clients'] is List) {
      dynamicList = response['clients'];
    }

    return dynamicList.map((item) => ClientModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  /// Consultar RNC en DGII vía API
  Future<Map<String, dynamic>?> consultRncDgii(String rnc) async {
    try {
      final response = await _apiClient.get('/dgii/rnc/$rnc');
      if (response is Map<String, dynamic>) {
        return response;
      }
    } catch (_) {
      // Intentar endpoint alternativo si varía la ruta
      try {
        final altResponse = await _apiClient.get('/rnc/$rnc');
        if (altResponse is Map<String, dynamic>) {
          return altResponse;
        }
      } catch (e) {
        rethrow;
      }
    }
    return null;
  }

  /// Crear cliente
  Future<ClientModel> createClient(ClientModel client) async {
    final response = await _apiClient.post('/clients', body: client.toJson());
    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }
    return ClientModel.fromJson(data);
  }

  /// Editar cliente
  Future<ClientModel> updateClient(String id, ClientModel client) async {
    final response = await _apiClient.put('/clients/$id', body: client.toJson());
    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }
    return ClientModel.fromJson(data);
  }

  /// Eliminar cliente
  Future<bool> deleteClient(String id) async {
    final response = await _apiClient.delete('/clients/$id');
    return response != null;
  }
}
