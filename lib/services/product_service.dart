import '../core/network/api_exception.dart';
import '../core/network/api_client.dart';
import '../models/product_model.dart';

class ProductService {
  final ApiClient _apiClient;

  ProductService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Obtener productos con búsqueda opcional
  Future<List<ProductModel>> getProducts({String? query}) async {
    final queryParams = query != null && query.isNotEmpty ? {'q': query} : null;

    dynamic response;
    try {
      response = await _apiClient.get('/productos', queryParameters: queryParams);
    } on ApiException catch (e) {
      if (!e.isNetworkError || queryParams == null) rethrow;
      final all = await getProducts();
      final needle = query!.trim().toLowerCase();
      return all.where((item) => [item.name, item.code].any((value) => value.toLowerCase().contains(needle))).toList();
    }

    List dynamicList = [];

    if (response is List) {
      dynamicList = response;
    } else if (response is Map) {
      if (response['data'] is List) {
        dynamicList = response['data'];
      } else if (response['productos'] is List) {
        dynamicList = response['productos'];
      }
    }

    return dynamicList
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  /// Crear producto
  Future<ProductModel> createProduct(ProductModel product) async {
    final response = await _apiClient.post(
      '/productos',
      body: product.toJson(),
    );

    return _parseProduct(response);
  }

  /// Editar producto
  Future<ProductModel> updateProduct(String id, ProductModel product) async {
    final response = await _apiClient.put(
      '/productos/$id',
      body: product.toJson(),
    );

    return _parseProduct(response);
  }

  /// Eliminar producto
  Future<bool> deleteProduct(String id) async {
    await _apiClient.delete('/productos/$id');
    return true;
  }

  /// Convertir respuesta de la API en ProductModel
  ProductModel _parseProduct(dynamic response) {
    if (response is Map<String, dynamic>) {
      if (response['data'] is Map) {
        return ProductModel.fromJson(
          Map<String, dynamic>.from(response['data']),
        );
      }

      if (response['producto'] is Map) {
        return ProductModel.fromJson(
          Map<String, dynamic>.from(response['producto']),
        );
      }

      return ProductModel.fromJson(response);
    }

    throw FormatException('Respuesta de producto inválida');
  }
}
