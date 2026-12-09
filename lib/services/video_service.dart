import '../core/network/api_client.dart';
import '../models/video_model.dart';

class VideoService {
  final ApiClient _apiClient;

  VideoService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  static const String _endpoint = '/videos';

  /// Obtener lista de videos informativos y educativos
  Future<List<VideoModel>> getVideos() async {
    final response = await _apiClient.get(_endpoint);

    List<dynamic> items = [];

    if (response is List) {
      items = response;
    } else if (response is Map) {
      if (response['ok'] == false) {
        throw Exception(
          response['message'] ??
              response['error'] ??
              'Error al obtener los videos',
        );
      }

      final data = response['data'] ?? response['videos'];

      if (data is List) {
        items = data;
      } else if (data is Map && data['videos'] is List) {
        items = data['videos'];
      } else {
        throw FormatException('Formato de videos no reconocido');
      }
    } else {
      throw FormatException('Respuesta de videos inválida');
    }

    return items
        .map((item) => VideoModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
