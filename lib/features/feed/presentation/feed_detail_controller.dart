import 'package:flutter/foundation.dart';

import '../../auth/models/user_profile.dart';
import '../data/feed_repository.dart';
import '../data/feed_repository_impl.dart';
import '../models/feed_comment.dart';

class FeedDetailController extends ChangeNotifier {
  FeedDetailController({FeedRepository? repository})
      : _repository = repository ?? FeedRepositoryImpl();

  final FeedRepository _repository;

  List<FeedComment> comments = const [];
  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;

  Future<void> loadComments(String postId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      comments = await _repository.fetchComments(postId: postId);
    } catch (_) {
      errorMessage = '댓글을 불러오지 못했습니다.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addComment({
    required String postId,
    required UserProfile currentUser,
    required String content,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.addComment(
        postId: postId,
        currentUser: currentUser,
        content: content,
      );
      comments = await _repository.fetchComments(postId: postId);
      return true;
    } catch (_) {
      errorMessage = '댓글 작성에 실패했습니다.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteComment({
    required String postId,
    required String commentId,
    required String currentUserId,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteComment(
        postId: postId,
        commentId: commentId,
        currentUserId: currentUserId,
      );
      comments = await _repository.fetchComments(postId: postId);
      return true;
    } catch (_) {
      errorMessage = '댓글 삭제에 실패했습니다.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }
}
