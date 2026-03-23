class Autobiography {
  const Autobiography({
    required this.id,
    required this.userId,
    required this.title,
    required this.summary,
    required this.content,
    required this.tags,
    required this.createdAt,
    required this.recordCount,
    this.visibility = 'private',
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String summary;
  final String content;
  final List<String> tags;
  final DateTime createdAt;
  final int recordCount;
  final String visibility;
  final DateTime? updatedAt;

  bool get isPublished => visibility == 'public';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'summary': summary,
      'content': content,
      'tags': tags,
      'visibility': visibility,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'recordCount': recordCount,
    };
  }
}
