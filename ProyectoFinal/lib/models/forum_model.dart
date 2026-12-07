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
      id: json['id']?.toString() ?? json['_id']?.toString(),
      authorName: json['authorName']?.toString() ?? json['autor']?.toString() ?? json['usuario']?.toString() ?? 'Anónimo',
      answer: json['answer']?.toString() ?? json['respuesta']?.toString() ?? json['contenido']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : (json['fecha'] != null ? DateTime.tryParse(json['fecha'].toString()) ?? DateTime.now() : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'authorName': authorName,
      'answer': answer,
      'respuesta': answer,
    };
  }
}

class ForumPostModel {
  final String id;
  final String authorName;
  final String title;
  final String question;
  final List<ForumAnswerModel> answers;
  final DateTime createdAt;

  ForumPostModel({
    required this.id,
    required this.authorName,
    required this.title,
    required this.question,
    required this.answers,
    required this.createdAt,
  });

  factory ForumPostModel.fromJson(Map<String, dynamic> json) {
    List rawAnswers = [];
    if (json['answers'] is List) {
      rawAnswers = json['answers'];
    } else if (json['respuestas'] is List) {
      rawAnswers = json['respuestas'];
    }

    final parsedAnswers = rawAnswers
        .map((a) => ForumAnswerModel.fromJson(Map<String, dynamic>.from(a)))
        .toList();

    return ForumPostModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? json['autor']?.toString() ?? json['usuario']?.toString() ?? 'Anónimo',
      title: json['title']?.toString() ?? json['titulo']?.toString() ?? '',
      question: json['question']?.toString() ?? json['pregunta']?.toString() ?? json['contenido']?.toString() ?? '',
      answers: parsedAnswers,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : (json['fecha'] != null ? DateTime.tryParse(json['fecha'].toString()) ?? DateTime.now() : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'titulo': title,
      'question': question,
      'pregunta': question,
    };
  }
}
