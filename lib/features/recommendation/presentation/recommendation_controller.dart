import 'package:flutter/foundation.dart';

import '../../feed/models/feed_post.dart';
import '../data/recommendation_repository.dart';
import '../data/recommendation_repository_impl.dart';

class RecommendationController extends ChangeNotifier {
  RecommendationController({RecommendationRepository? repository})
      : _repository = repository ?? RecommendationRepositoryImpl();

  final RecommendationRepository _repository;

  List<FeedPost> tagRecommendations = const [];
  List<FeedPost> popularRecommendations = const [];
  List<FeedPost> topicRecommendations = const [];
  bool isLoading = false;
  bool isSearching = false;
  String? errorMessage;
  String currentTopic = '';

  Future<void> load({
    required String userId,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      tagRecommendations =
          await _repository.fetchTagBasedRecommendations(userId: userId);
      popularRecommendations = await _repository.fetchPopularRecommendations();
    } catch (_) {
      errorMessage = '추천 결과를 불러오지 못했습니다.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchTopic(String topic) async {
    currentTopic = topic.trim();
    if (currentTopic.isEmpty) {
      topicRecommendations = const [];
      notifyListeners();
      return;
    }

    isSearching = true;
    errorMessage = null;
    notifyListeners();

    try {
      topicRecommendations = await _repository.searchTopicRecommendations(
        topic: currentTopic,
      );
    } catch (_) {
      errorMessage = '주제 기반 추천을 불러오지 못했습니다.';
    } finally {
      isSearching = false;
      notifyListeners();
    }
  }
}
