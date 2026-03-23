import '../../../core/services/firestore_service.dart';
import '../../auth/models/user_profile.dart';
import '../../feed/models/feed_post.dart';
import '../models/reading_log.dart';
import 'recommendation_repository.dart';

class RecommendationRepositoryImpl implements RecommendationRepository {
  RecommendationRepositoryImpl({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  final FirestoreService _firestoreService;

  @override
  Future<List<FeedPost>> fetchPopularRecommendations({
    int limit = 10,
  }) async {
    final posts = await _firestoreService.fetchFeedPosts();
    final sorted = [...posts]
      ..sort((a, b) {
        final popularityA = (a.commentCount * 3) + a.recordCount;
        final popularityB = (b.commentCount * 3) + b.recordCount;
        final scoreCompare = popularityB.compareTo(popularityA);
        if (scoreCompare != 0) {
          return scoreCompare;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
    return sorted.take(limit).toList();
  }

  @override
  Future<List<FeedPost>> fetchTagBasedRecommendations({
    required String userId,
    int limit = 10,
  }) async {
    final logs = await _firestoreService.fetchReadingLogs(userId: userId);
    final posts = await _firestoreService.fetchFeedPosts();
    if (logs.isEmpty || posts.isEmpty) {
      return const [];
    }

    final tagWeights = _buildTagWeights(logs);
    final readPostIds = logs.map((log) => log.postId).toSet();

    final scored = posts
        .where((post) => !readPostIds.contains(post.id))
        .map((post) {
          var score = 0;
          for (final tag in post.tags) {
            score += tagWeights[tag.toLowerCase()] ?? 0;
          }
          return _ScoredPost(post: post, score: score);
        })
        .where((item) => item.score > 0)
        .toList()
      ..sort((a, b) {
        final scoreCompare = b.score.compareTo(a.score);
        if (scoreCompare != 0) {
          return scoreCompare;
        }
        return b.post.createdAt.compareTo(a.post.createdAt);
      });

    return scored.take(limit).map((item) => item.post).toList();
  }

  @override
  Future<void> saveReadingLog({
    required UserProfile currentUser,
    required FeedPost post,
    required int readSeconds,
  }) {
    return _firestoreService.saveReadingLog(
      currentUser: currentUser,
      post: post,
      readSeconds: readSeconds,
    );
  }

  @override
  Future<List<FeedPost>> searchTopicRecommendations({
    required String topic,
    int limit = 10,
  }) async {
    final normalizedTopic = topic.trim().toLowerCase();
    if (normalizedTopic.isEmpty) {
      return const [];
    }

    final posts = await _firestoreService.fetchFeedPosts();
    final scored = posts
        .map((post) {
          var score = 0;
          for (final tag in post.tags) {
            if (tag.toLowerCase().contains(normalizedTopic)) {
              score += 5;
            }
          }
          if (post.title.toLowerCase().contains(normalizedTopic)) {
            score += 4;
          }
          if (post.summary.toLowerCase().contains(normalizedTopic)) {
            score += 3;
          }
          if (post.preview.toLowerCase().contains(normalizedTopic)) {
            score += 2;
          }
          if (post.content.toLowerCase().contains(normalizedTopic)) {
            score += 1;
          }
          return _ScoredPost(post: post, score: score);
        })
        .where((item) => item.score > 0)
        .toList()
      ..sort((a, b) {
        final scoreCompare = b.score.compareTo(a.score);
        if (scoreCompare != 0) {
          return scoreCompare;
        }
        return b.post.createdAt.compareTo(a.post.createdAt);
      });

    return scored.take(limit).map((item) => item.post).toList();
  }

  Map<String, int> _buildTagWeights(List<ReadingLog> logs) {
    final weights = <String, int>{};
    for (final log in logs) {
      for (final tag in log.tags) {
        final normalized = tag.toLowerCase();
        weights[normalized] = (weights[normalized] ?? 0) + log.readSeconds;
      }
    }
    return weights;
  }
}

class _ScoredPost {
  const _ScoredPost({
    required this.post,
    required this.score,
  });

  final FeedPost post;
  final int score;
}
