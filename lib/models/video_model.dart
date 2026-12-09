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
    final rawUrl =
        (json['url_video'] ??
                json['video_url'] ??
                json['youtube_url'] ??
                json['videoUrl'] ??
                json['url'] ??
                '')
            .toString()
            .trim();

    final youtubeId =
        _validateYoutubeId(
          json['youtube_id']?.toString() ?? json['youtubeId']?.toString(),
        ) ??
        _extractYoutubeId(rawUrl);

    final videoUrl = rawUrl.isEmpty && youtubeId != null
        ? 'https://www.youtube.com/watch?v=$youtubeId'
        : rawUrl;

    final thumbnail =
        (json['miniatura'] ??
                json['url_miniatura'] ??
                json['thumbnail_url'] ??
                json['thumbnailUrl'] ??
                '')
            .toString()
            .trim();

    return VideoModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),

      title: (json['titulo'] ?? json['title'] ?? '').toString(),

      description: (json['descripcion'] ?? json['description'])?.toString(),

      thumbnailUrl: thumbnail.isNotEmpty
          ? thumbnail
          : youtubeId != null
          ? 'https://img.youtube.com/vi/$youtubeId/hqdefault.jpg'
          : null,

      videoUrl: videoUrl,
      youtubeId: youtubeId,
    );
  }

  /// Extraer el ID de diferentes enlaces de YouTube.
  static String? _extractYoutubeId(String url) {
    final uri = Uri.tryParse(url);

    if (uri == null) return null;

    final host = uri.host.toLowerCase();

    if (host == 'youtu.be' && uri.pathSegments.isNotEmpty) {
      return _validateYoutubeId(uri.pathSegments.first);
    }

    if (host == 'youtube.com' || host.endsWith('.youtube.com')) {
      final queryId = uri.queryParameters['v'];

      if (queryId != null) {
        return _validateYoutubeId(queryId);
      }

      final segments = uri.pathSegments;

      if (segments.length >= 2 &&
          ['embed', 'shorts', 'live'].contains(segments.first)) {
        return _validateYoutubeId(segments[1]);
      }
    }

    return null;
  }

  /// Validar el formato del ID de YouTube.
  static String? _validateYoutubeId(String? id) {
    if (id == null) return null;

    final value = id.trim();

    return RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(value) ? value : null;
  }
}
