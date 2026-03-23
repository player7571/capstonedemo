import '../../auth/models/user_profile.dart';
import '../models/feed_comment.dart';
import '../../../core/services/firestore_service.dart';
import '../models/feed_post.dart';
import 'feed_repository.dart';

class FeedRepositoryImpl implements FeedRepository {
  FeedRepositoryImpl({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  final FirestoreService _firestoreService;

  @override
  Future<List<FeedPost>> fetchFeed() async {
    return _firestoreService.fetchFeedPosts();
  }

  @override
  Future<List<FeedComment>> fetchComments({
    required String postId,
  }) {
    return _firestoreService.fetchFeedComments(postId: postId);
  }

  @override
  Future<void> addComment({
    required String postId,
    required UserProfile currentUser,
    required String content,
  }) {
    return _firestoreService.addFeedComment(
      postId: postId,
      currentUser: currentUser,
      content: content,
    );
  }

  @override
  Future<void> deleteComment({
    required String postId,
    required String commentId,
    required String currentUserId,
  }) {
    return _firestoreService.deleteFeedComment(
      postId: postId,
      commentId: commentId,
      currentUserId: currentUserId,
    );
  }
}
