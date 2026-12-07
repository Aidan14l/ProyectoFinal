class VideoModel {
  final String id;
  final String title;
  final String? description;
  final String? thumbnailUrl;
  final String videoUrl;
  final String? youtubeId;

  VideoModel({
    required this.id,
    required this.title,
    this.description,
    this.thumbnailUrl,
    required this.videoUrl,
    this.youtubeId,
  });

  factory VideoModel.fromJson(Map<String, dynamic> json) {
    final vUrl = json['videoUrl']?.toString() ?? json['url']?.toString() ?? json['youtube_url']?.toString() ?? '';
    
    // Extraer ID de YouTube si aplica
    String? ytId = json['youtubeId']?.toString();
    if (ytId == null && vUrl.contains('v=')) {
      ytId = Uri.parse(vUrl).queryParameters['v'];
    } else if (ytId == null && vUrl.contains('youtu.be/')) {
      ytId = vUrl.split('youtu.be/').last.split('?').first;
    }

    final thumb = json['thumbnailUrl']?.toString() ?? json['miniatura']?.toString() ?? 
        (ytId != null ? 'https://img.youtube.com/vi/$ytId/hqdefault.jpg' : null);

    return VideoModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? json['titulo']?.toString() ?? '',
      description: json['description']?.toString() ?? json['descripcion']?.toString(),
      thumbnailUrl: thumb,
      videoUrl: vUrl,
      youtubeId: ytId,
    );
  }
}
