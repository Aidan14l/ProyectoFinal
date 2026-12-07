import '../core/network/api_client.dart';
import '../models/forum_model.dart';

class ForumService {
  final ApiClient _apiClient;

  ForumService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener publicaciones del foro
  Future<List<ForumPostModel>> getForumPosts() async {
    final response = await _apiClient.get('/forum');

    List dynamicList = [];
    if (response is List) {
      dynamicList = response;
    } else if (response is Map && response.containsKey('data') && response['data'] is List) {
      dynamicList = response['data'];
    } else if (response is Map && response.containsKey('posts') && response['posts'] is List) {
      dynamicList = response['posts'];
    }

    return dynamicList.map((item) => ForumPostModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  /// Crear una pregunta en el foro
  Future<ForumPostModel> createPost({required String title, required String question}) async {
    final response = await _apiClient.post(
      '/forum',
      body: {
        'title': title,
        'titulo': title,
        'question': question,
        'pregunta': question,
      },
    );

    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }

    return ForumPostModel.fromJson(data);
  }

  /// Responder a una pregunta del foro
  Future<ForumAnswerModel> replyPost({required String postId, required String answer}) async {
    final response = await _apiClient.post(
      '/forum/$postId/reply',
      body: {
        'answer': answer,
        'respuesta': answer,
      },
    );

    Map<String, dynamic> data = {};
    if (response is Map<String, dynamic>) {
      data = response.containsKey('data') && response['data'] is Map
          ? Map<String, dynamic>.from(response['data'])
          : response;
    }

    return ForumAnswerModel.fromJson(data);
  }
}
