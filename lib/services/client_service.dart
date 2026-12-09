import '../core/network/api_client.dart';
import '../models/client_model.dart';

class ClientService {
  final ApiClient _apiClient;

  ClientService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener lista de clientes con búsqueda opcional
  Future<List<ClientModel>> getClients({String? query}) async {
    final queryParams = query != null && query.isNotEmpty ? {'q': query} : null;

    final response = await _apiClient.get(
      '/clientes',
      queryParameters: queryParams,
    );

    List dynamicList = [];

    if (response is List) {
      dynamicList = response;
    } else if (response is Map) {
      if (response['data'] is List) {
        dynamicList = response['data'];
      } else if (response['clientes'] is List) {
        dynamicList = response['clientes'];
      }
    }

    return dynamicList
        .map((item) => ClientModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  /// Consultar RNC en DGII
  Future<Map<String, dynamic>?> consultRncDgii(String rnc) async {
    final response = await _apiClient.get('/rnc/$rnc');

    if (response is Map<String, dynamic>) {
      return response;
    }

    return null;
  }

  /// Crear cliente
  Future<ClientModel> createClient(ClientModel client) async {
    final response = await _apiClient.post('/clientes', body: client.toJson());

    return _parseClient(response);
  }

  /// Editar cliente
  Future<ClientModel> updateClient(String id, ClientModel client) async {
    final response = await _apiClient.put(
      '/clientes/$id',
      body: client.toJson(),
    );

    return _parseClient(response);
  }

  /// Eliminar cliente
  Future<bool> deleteClient(String id) async {
    await _apiClient.delete('/clientes/$id');
    return true;
  }

  /// Convertir respuesta de la API en ClientModel
  ClientModel _parseClient(dynamic response) {
    if (response is Map<String, dynamic>) {
      if (response['data'] is Map) {
        return ClientModel.fromJson(
          Map<String, dynamic>.from(response['data']),
        );
      }

      if (response['cliente'] is Map) {
        return ClientModel.fromJson(
          Map<String, dynamic>.from(response['cliente']),
        );
      }

      return ClientModel.fromJson(response);
    }

    throw FormatException('Respuesta de cliente inválida');
  }
}
