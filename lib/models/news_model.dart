class NewsModel {
  final String id;
  final String title;
  final String content;
  final String? imageUrl;
  final DateTime date;

  NewsModel({
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.date,
  });

  factory NewsModel.fromJson(Map<String, dynamic> json) {
    final rawDate =
        json['fecha_publicacion'] ??
        json['fecha'] ??
        json['created_at'] ??
        json['createdAt'] ??
        json['date'];

    final rawImage =
        json['imagen_url'] ??
        json['url_imagen'] ??
        json['imagen'] ??
        json['image_url'] ??
        json['imageUrl'];

    final image = rawImage?.toString().trim();

    return NewsModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),

      title: (json['titulo'] ?? json['title'] ?? '').toString(),

      content:
          (json['contenido'] ??
                  json['cuerpo'] ??
                  json['descripcion'] ??
                  json['content'] ??
                  '')
              .toString(),

      imageUrl: image == null || image.isEmpty ? null : image,

      date: DateTime.tryParse(rawDate?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
