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
    return NewsModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? json['titulo']?.toString() ?? '',
      content: json['content']?.toString() ?? json['contenido']?.toString() ?? json['cuerpo']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? json['imagen']?.toString() ?? json['url_imagen']?.toString(),
      date: json['date'] != null
          ? DateTime.tryParse(json['date'].toString()) ?? DateTime.now()
          : (json['fecha'] != null ? DateTime.tryParse(json['fecha'].toString()) ?? DateTime.now() : DateTime.now()),
    );
  }
}
