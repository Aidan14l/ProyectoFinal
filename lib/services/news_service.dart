import '../core/network/api_client.dart';
import '../models/news_model.dart';

class NewsService {
  final ApiClient _apiClient;

  NewsService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  static const String _endpoint = '/noticias';

  /// Obtener listado de noticias
  Future<List<NewsModel>> getNews() async {
    final response = await _apiClient.get(_endpoint);

    List<dynamic> items = [];

    if (response is List) {
      items = response;
    } else if (response is Map) {
      final data = response['data'] ?? response['noticias'] ?? response['news'];

      if (data is List) {
        items = data;
      } else if (data is Map && data['noticias'] is List) {
        items = data['noticias'];
      } else {
        throw FormatException('Formato de noticias no reconocido');
      }
    } else {
      throw FormatException('Respuesta de noticias inválida');
    }

    return items
        .map((item) => NewsModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  /// Obtener detalle de una noticia
  Future<NewsModel> getNewsById(String id) async {
    final response = await _apiClient.get('$_endpoint/$id');

    if (response is! Map) {
      throw FormatException('Respuesta de noticia inválida');
    }

    if (response['ok'] == false) {
      throw Exception(
        response['message'] ?? response['error'] ?? 'Error al obtener noticia',
      );
    }

    dynamic data = response['data'] ?? response;

    if (data is Map && data['noticia'] is Map) {
      data = data['noticia'];
    }

    if (data is! Map) {
      throw FormatException('Formato de noticia inválido');
    }

    return NewsModel.fromJson(Map<String, dynamic>.from(data));
  }
}
