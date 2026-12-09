import '../core/network/api_client.dart';
import '../models/forum_model.dart';

class ForumService {
  final ApiClient _apiClient;

  ForumService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  static const String _endpoint = '/foro/preguntas';

  /// Listar preguntas
  Future<List<ForumPostModel>> getForumPosts() async {
    final response = await _apiClient.get(_endpoint);

    if (response is! Map || response['ok'] == false) {
      throw Exception('Error al obtener las preguntas');
    }

    final preguntas = response['preguntas'];

    if (preguntas is! List) {
      throw FormatException('Formato de preguntas inválido');
    }

    return preguntas
        .map((item) => ForumPostModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  /// Obtener detalle de una pregunta
  Future<ForumPostModel> getPostById(String postId) async {
    final response = await _apiClient.get('$_endpoint/$postId');

    return ForumPostModel.fromJson(_parseResponse(response, 'pregunta'));
  }

  /// Publicar una respuesta
  Future<ForumAnswerModel> replyPost({
    required String postId,
    required String answer,
  }) async {
    if (answer.trim().isEmpty) {
      throw Exception('El contenido es obligatorio');
    }

    final response = await _apiClient.post(
      '$_endpoint/$postId/respuestas',
      body: {'contenido': answer.trim()},
    );

    return ForumAnswerModel.fromJson(_parseResponse(response, 'respuesta'));
  }

  /// Crear una pregunta
  Future<ForumPostModel> createPost({
    required String title,
    required String question,
  }) async {
    if (title.trim().isEmpty || question.trim().isEmpty) {
      throw Exception('Completa todos los campos');
    }

    final response = await _apiClient.post(
      _endpoint,
      body: {'titulo': title.trim(), 'contenido': question.trim()},
    );

    return ForumPostModel.fromJson(_parseResponse(response, 'pregunta'));
  }

  Map<String, dynamic> _parseResponse(dynamic response, String key) {
    if (response is! Map) {
      throw FormatException('Respuesta inválida');
    }

    if (response['ok'] == false) {
      throw Exception(
        response['error'] ?? response['message'] ?? 'Error en el foro',
      );
    }

    dynamic data = response['data'] ?? response;

    if (data is Map && data[key] is Map) {
      data = data[key];
    }

    if (data is! Map) {
      throw FormatException('Formato de respuesta inválido');
    }

    return Map<String, dynamic>.from(data);
  }
}
