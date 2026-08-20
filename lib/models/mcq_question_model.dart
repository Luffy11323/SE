// lib/models/mcq_question_model.dart

class MCQQuestion {
  final String id;
  final String question;
  final List<String> options;
  final String? recordId;

  const MCQQuestion({
    required this.id,
    required this.question,
    required this.options,
    this.recordId,
  });

  factory MCQQuestion.fromMap(Map<String, dynamic> map) {
    List<String> opts = [];
    if (map['options'] != null) {
      if (map['options'] is List) {
        opts = List<String>.from(map['options'].map((o) => o.toString()));
      }
    }
    return MCQQuestion(
      id: map['id']?.toString() ?? '',
      question: map['question']?.toString() ?? '',
      options: opts,
      recordId: map['record_id']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'question': question,
        'options': options,
        if (recordId != null) 'record_id': recordId,
      };
}
