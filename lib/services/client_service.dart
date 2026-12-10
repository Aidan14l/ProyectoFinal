import '../core/network/api_exception.dart';
import '../core/network/api_client.dart';
import '../models/client_model.dart';

class ClientService {
  final ApiClient _apiClient;

  ClientService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  static const String _endpoint = '/clientes';

  /// Obtener lista de clientes con búsqueda opcional.
  Future<List<ClientModel>> getClients({String? query}) async {
    final queryParams = query != null && query.trim().isNotEmpty
        ? {'q': query.trim()}
        : null;

    dynamic response;
    try {
      response = await _apiClient.get(_endpoint, queryParameters: queryParams);
    } on ApiException catch (e) {
      if (!e.isNetworkError || queryParams == null) rethrow;
      final all = await getClients();
      final needle = query!.trim().toLowerCase();
      return all.where((item) => [item.name, item.rnc].any((value) => value.toLowerCase().contains(needle))).toList();
    }

    List<dynamic> items = [];

    if (response is List) {
      items = response;
    } else if (response is Map) {
      if (response['ok'] == false) {
        throw Exception(
          response['error'] ??
              response['message'] ??
              'Error al obtener clientes',
        );
      }

      if (response['clientes'] is List) {
        items = response['clientes'];
      } else if (response['data'] is List) {
        items = response['data'];
      } else if (response['data'] is Map &&
          response['data']['clientes'] is List) {
        items = response['data']['clientes'];
      } else {
        throw FormatException('Formato de clientes inválido');
      }
    } else {
      throw FormatException('Respuesta de clientes inválida');
    }

    return items
        .map((item) => ClientModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  /// Consultar RNC o cédula en la DGII.
  Future<Map<String, dynamic>?> consultRncDgii(String rnc) async {
    final cleanRnc = rnc.replaceAll(RegExp(r'[\s-]'), '');

    // RNC de 9 dígitos o cédula de 11 dígitos.
    if (!RegExp(r'^(\d{9}|\d{11})$').hasMatch(cleanRnc)) {
      throw Exception('Introduce un RNC o cédula válida');
    }

    // Este endpoint requiere matrícula, no token.
    final response = await _apiClient.get('/rnc/$cleanRnc', useMatricula: true);

    if (response is! Map) {
      throw FormatException('Respuesta de DGII inválida');
    }

    if (response['ok'] == false) {
      throw Exception(
        response['error'] ??
            response['message'] ??
            'No se encontró el contribuyente',
      );
    }

    final contribuyente = response['contribuyente'];

    if (contribuyente is! Map) {
      throw FormatException('Datos del contribuyente inválidos');
    }

    return Map<String, dynamic>.from(contribuyente);
  }

  /// Crear cliente.
  Future<ClientModel> createClient(ClientModel client) async {
    final response = await _apiClient.post(_endpoint, body: client.toJson());

    return _parseClient(response);
  }

  /// Editar cliente.
  Future<ClientModel> updateClient(String id, ClientModel client) async {
    final response = await _apiClient.put(
      '$_endpoint/$id',
      body: client.toJson(),
    );

    return _parseClient(response);
  }

  /// Eliminar cliente.
  Future<bool> deleteClient(String id) async {
    final response = await _apiClient.delete('$_endpoint/$id');

    if (response is Map && response['ok'] == false) {
      throw Exception(
        response['error'] ?? response['message'] ?? 'Error al eliminar cliente',
      );
    }

    return true;
  }

  /// Convertir respuesta de la API en ClientModel.
  ClientModel _parseClient(dynamic response) {
    if (response is! Map) {
      throw FormatException('Respuesta de cliente inválida');
    }

    if (response['ok'] == false) {
      throw Exception(
        response['error'] ?? response['message'] ?? 'Error al procesar cliente',
      );
    }

    dynamic data = response['cliente'] ?? response['data'] ?? response;

    if (data is Map && data['cliente'] is Map) {
      data = data['cliente'];
    }

    if (data is! Map) {
      throw FormatException('Formato de cliente inválido');
    }

    return ClientModel.fromJson(Map<String, dynamic>.from(data));
  }
}
