import '../../auth/models/user_profile.dart';
import '../../feed/models/feed_post.dart';

abstract class RecommendationRepository {
  Future<void> saveReadingLog({
    required UserProfile currentUser,
    required FeedPost post,
    required int readSeconds,
  });

  Future<List<FeedPost>> fetchTagBasedRecommendations({
    required String userId,
    int limit = 10,
  });

  Future<List<FeedPost>> fetchPopularRecommendations({
    int limit = 10,
  });

  Future<List<FeedPost>> searchTopicRecommendations({
    required String topic,
    int limit = 10,
  });
}
