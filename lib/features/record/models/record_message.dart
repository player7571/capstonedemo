class RecordMessage {
  const RecordMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.questionIndex,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String content;
  final int questionIndex;
  final DateTime createdAt;

  bool get isQuestion => role == 'question';
  bool get isAnswer => role == 'answer';
}
