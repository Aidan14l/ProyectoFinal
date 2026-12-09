class ForumAnswerModel {
  final String? id;
  final String authorName;
  final String answer;
  final DateTime createdAt;

  ForumAnswerModel({
    this.id,
    required this.authorName,
    required this.answer,
    required this.createdAt,
  });

  factory ForumAnswerModel.fromJson(Map<String, dynamic> json) {
    return ForumAnswerModel(
      id: json['id']?.toString(),

      authorName: json['autor']?.toString() ?? 'Anónimo',

      answer: json['contenido']?.toString() ?? '',

      createdAt:
          DateTime.tryParse(json['creado']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'contenido': answer};
  }
}

class ForumPostModel {
  final String id;
  final String authorName;
  final String title;
  final String question;
  final List<ForumAnswerModel> answers;
  final DateTime createdAt;
  final int totalAnswers;

  ForumPostModel({
    required this.id,
    required this.authorName,
    required this.title,
    required this.question,
    required this.answers,
    required this.createdAt,
    this.totalAnswers = 0,
  });

  factory ForumPostModel.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['respuestas'];

    final answers = rawAnswers is List
        ? rawAnswers
              .whereType<Map>()
              .map(
                (item) =>
                    ForumAnswerModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <ForumAnswerModel>[];

    return ForumPostModel(
      id: json['id']?.toString() ?? '',

      authorName: json['autor']?.toString() ?? 'Anónimo',

      title: json['titulo']?.toString() ?? '',

      question: json['contenido']?.toString() ?? '',

      answers: answers,

      createdAt:
          DateTime.tryParse(json['creado']?.toString() ?? '') ?? DateTime.now(),

      totalAnswers:
          int.tryParse(json['total_respuestas']?.toString() ?? '') ??
          answers.length,
    );
  }

  Map<String, dynamic> toJson() {
    return {'titulo': title, 'contenido': question};
  }
}
