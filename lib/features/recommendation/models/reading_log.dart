class ReadingLog {
  const ReadingLog({
    required this.id,
    required this.userId,
    required this.postId,
    required this.tags,
    required this.readSeconds,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String postId;
  final List<String> tags;
  final int readSeconds;
  final DateTime createdAt;
}
