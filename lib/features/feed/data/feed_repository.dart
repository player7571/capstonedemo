import '../../auth/models/user_profile.dart';
import '../models/feed_comment.dart';
import '../models/feed_post.dart';

abstract class FeedRepository {
  Future<List<FeedPost>> fetchFeed();
  Future<List<FeedComment>> fetchComments({
    required String postId,
  });
  Future<void> addComment({
    required String postId,
    required UserProfile currentUser,
    required String content,
  });
  Future<void> deleteComment({
    required String postId,
    required String commentId,
    required String currentUserId,
  });
}
