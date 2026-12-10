import '../core/network/api_client.dart';
import '../models/product_model.dart';

class ProductService {
  final ApiClient _apiClient;

  ProductService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<List<ProductModel>> getProducts({String? query}) async {
    final queryParams =
    query != null && query.trim().isNotEmpty ? {'q': query.trim()} : null;

    final response = await _apiClient.get(
      '/productos',
      queryParameters: queryParams,
    );

    List<dynamic> dynamicList = [];

    if (response is List) {
      dynamicList = response;
    } else if (response is Map) {
      if (response['ok'] == false) {
        throw Exception(
          response['error'] ?? response['message'] ?? 'Error al obtener productos',
        );
      }
      if (response['data'] is List) {
        dynamicList = response['data'];
      } else if (response['productos'] is List) {
        dynamicList = response['productos'];
      } else {
        throw FormatException('Formato de productos no reconocido');
      }
    } else {
      throw FormatException('Respuesta de productos inválida');
    }

    return dynamicList
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<ProductModel> createProduct(ProductModel product) async {
    final response = await _apiClient.post('/productos', body: product.toJson());
    return _parseProduct(response);
  }

  Future<ProductModel> updateProduct(String id, ProductModel product) async {
    final response =
    await _apiClient.put('/productos/${Uri.encodeComponent(id)}', body: product.toJson());
    return _parseProduct(response);
  }

  Future<bool> deleteProduct(String id) async {
    final response =
    await _apiClient.delete('/productos/${Uri.encodeComponent(id)}');
    if (response is Map && response['ok'] == false) {
      throw Exception(
        response['error'] ?? response['message'] ?? 'Error al eliminar producto',
      );
    }
    return true;
  }

  ProductModel _parseProduct(dynamic response) {
    if (response is Map<String, dynamic>) {
      if (response['ok'] == false) {
        throw Exception(
          response['error'] ?? response['message'] ?? 'Error al procesar producto',
        );
      }
      if (response['data'] is Map) {
        return ProductModel.fromJson(Map<String, dynamic>.from(response['data']));
      }
      if (response['producto'] is Map) {
        return ProductModel.fromJson(Map<String, dynamic>.from(response['producto']));
      }
      return ProductModel.fromJson(response);
    }
    throw FormatException('Respuesta de producto inválida');
  }
}