class RecordConversation {
  const RecordConversation({
    required this.id,
    required this.userId,
    required this.title,
    required this.status,
    required this.currentQuestionIndex,
    required this.answeredCount,
    required this.questionCount,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String status;
  final int currentQuestionIndex;
  final int answeredCount;
  final int questionCount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  bool get isCompleted => status == 'completed' || currentQuestionIndex >= questionCount;
  bool get isInProgress => !isCompleted;

  RecordConversation copyWith({
    String? id,
    String? userId,
    String? title,
    String? status,
    int? currentQuestionIndex,
    int? answeredCount,
    int? questionCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RecordConversation(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      status: status ?? this.status,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      answeredCount: answeredCount ?? this.answeredCount,
      questionCount: questionCount ?? this.questionCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
