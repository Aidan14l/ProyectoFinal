import '../core/network/api_client.dart';
import '../models/news_model.dart';

class NewsService {
  final ApiClient _apiClient;

  NewsService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener listado de noticias de la comunidad / DGII
  Future<List<NewsModel>> getNews() async {
    final response = await _apiClient.get('/news');

    List dynamicList = [];
    if (response is List) {
      dynamicList = response;
    } else if (response is Map && response.containsKey('data') && response['data'] is List) {
      dynamicList = response['data'];
    } else if (response is Map && response.containsKey('news') && response['news'] is List) {
      dynamicList = response['news'];
    }

    return dynamicList.map((item) => NewsModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  /// Obtener detalle de noticia por ID
  Future<NewsModel> getNewsById(String id) async {
    final response = await _apiClient.get('/news/$id');
    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }
    return NewsModel.fromJson(data);
  }
}
