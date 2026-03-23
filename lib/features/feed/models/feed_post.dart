class FeedPost {
  const FeedPost({
    required this.id,
    required this.autobiographyId,
    required this.authorId,
    required this.authorName,
    required this.title,
    required this.preview,
    required this.summary,
    required this.content,
    required this.tags,
    required this.recordCount,
    required this.commentCount,
    required this.visibility,
    required this.createdAt,
  });

  final String id;
  final String autobiographyId;
  final String authorId;
  final String authorName;
  final String title;
  final String preview;
  final String summary;
  final String content;
  final List<String> tags;
  final int recordCount;
  final int commentCount;
  final String visibility;
  final DateTime createdAt;

  bool get isPublic => visibility == 'public';
}
