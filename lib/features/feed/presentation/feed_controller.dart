import 'package:flutter/foundation.dart';

import '../data/feed_repository.dart';
import '../data/feed_repository_impl.dart';
import '../models/feed_post.dart';

class FeedController extends ChangeNotifier {
  FeedController({FeedRepository? repository})
      : _repository = repository ?? FeedRepositoryImpl();

  final FeedRepository _repository;

  List<FeedPost> posts = const [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> loadFeed() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      posts = await _repository.fetchFeed();
    } catch (_) {
      errorMessage = '피드를 불러오지 못했습니다.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
