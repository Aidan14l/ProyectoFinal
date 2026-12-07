import '../core/network/api_client.dart';
import '../models/product_model.dart';

class ProductService {
  final ApiClient _apiClient;

  ProductService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener productos con búsqueda opcional
  Future<List<ProductModel>> getProducts({String? query}) async {
    final queryParams = query != null && query.isNotEmpty ? {'q': query, 'search': query} : null;
    final response = await _apiClient.get('/products', queryParameters: queryParams);

    List dynamicList = [];
    if (response is List) {
      dynamicList = response;
    } else if (response is Map && response.containsKey('data') && response['data'] is List) {
      dynamicList = response['data'];
    } else if (response is Map && response.containsKey('products') && response['products'] is List) {
      dynamicList = response['products'];
    }

    return dynamicList.map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  /// Crear producto
  Future<ProductModel> createProduct(ProductModel product) async {
    final response = await _apiClient.post('/products', body: product.toJson());
    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }
    return ProductModel.fromJson(data);
  }

  /// Editar producto
  Future<ProductModel> updateProduct(String id, ProductModel product) async {
    final response = await _apiClient.put('/products/$id', body: product.toJson());
    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }
    return ProductModel.fromJson(data);
  }

  /// Eliminar producto
  Future<bool> deleteProduct(String id) async {
    final response = await _apiClient.delete('/products/$id');
    return response != null;
  }
}
