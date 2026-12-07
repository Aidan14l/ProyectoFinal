import '../core/network/api_client.dart';
import '../models/video_model.dart';

class VideoService {
  final ApiClient _apiClient;

  VideoService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener lista de videos informativos/educativos
  Future<List<VideoModel>> getVideos() async {
    final response = await _apiClient.get('/videos');

    List dynamicList = [];
    if (response is List) {
      dynamicList = response;
    } else if (response is Map && response.containsKey('data') && response['data'] is List) {
      dynamicList = response['data'];
    } else if (response is Map && response.containsKey('videos') && response['videos'] is List) {
      dynamicList = response['videos'];
    }

    return dynamicList.map((item) => VideoModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }
}
