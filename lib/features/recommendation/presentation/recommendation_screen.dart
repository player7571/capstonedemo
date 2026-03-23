import 'package:flutter/material.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/models/user_profile.dart';
import '../../feed/models/feed_post.dart';
import '../../feed/presentation/feed_post_detail_screen.dart';
import '../data/recommendation_repository_impl.dart';
import 'recommendation_controller.dart';

class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({
    super.key,
    required this.currentUser,
  });

  final UserProfile currentUser;

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  final _topicController = TextEditingController();
  late final RecommendationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = RecommendationController(
      repository: RecommendationRepositoryImpl(),
    )
      ..addListener(_onChanged)
      ..load(userId: widget.currentUser.id);
  }

  @override
  void dispose() {
    _topicController.dispose();
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _search() {
    return _controller.searchTopic(_topicController.text);
  }

  Future<void> _openPost(FeedPost post) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FeedPostDetailScreen(
          post: post,
          currentUser: widget.currentUser,
        ),
      ),
    );
    await _controller.load(userId: widget.currentUser.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('추천 탐색')),
      body: _controller.isLoading
          ? const LoadingView(message: '추천을 불러오는 중입니다...')
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  '읽은 글과 관심 주제를 바탕으로 자서전을 추천합니다.',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'MVP에서는 오래 읽은 글의 태그와 인기 순서를 기준으로 단순하고 설명 가능한 추천만 제공합니다.',
                ),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _topicController,
                  labelText: '관심 주제',
                  hintText: '예: 가족, 고향, 전쟁, 학교생활',
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: (_) => _search(),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: _controller.isSearching ? '탐색 중...' : '주제로 탐색',
                  onPressed: _controller.isSearching ? null : _search,
                ),
                if (_controller.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _controller.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                _Section(
                  title: '태그 기반 추천',
                  description: '오래 읽은 글의 태그와 겹치는 자서전을 추천합니다.',
                  posts: _controller.tagRecommendations,
                  onTap: _openPost,
                  emptyText: '아직 충분한 읽기 기록이 없어 태그 기반 추천이 없습니다.',
                ),
                const SizedBox(height: 24),
                _Section(
                  title: '인기 자서전',
                  description: '댓글 수와 기록 수를 기준으로 인기 글을 추천합니다.',
                  posts: _controller.popularRecommendations,
                  onTap: _openPost,
                  emptyText: '공개된 인기 자서전이 아직 없습니다.',
                ),
                const SizedBox(height: 24),
                _Section(
                  title: '주제 탐색 추천',
                  description: _controller.currentTopic.isEmpty
                      ? '주제를 입력하면 관련 자서전을 탐색해 보여줍니다.'
                      : '입력한 주제와 태그/제목/요약이 겹치는 자서전입니다.',
                  posts: _controller.topicRecommendations,
                  onTap: _openPost,
                  emptyText: _controller.currentTopic.isEmpty
                      ? '주제를 입력해 보세요.'
                      : '입력한 주제와 관련된 자서전이 없습니다.',
                ),
              ],
            ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.description,
    required this.posts,
    required this.onTap,
    required this.emptyText,
  });

  final String title;
  final String description;
  final List<FeedPost> posts;
  final Future<void> Function(FeedPost post) onTap;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(description),
        const SizedBox(height: 12),
        if (posts.isEmpty)
          Text(emptyText)
        else
          ...posts.take(10).map(
            (post) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                onTap: () => onTap(post),
                title: Text(post.title),
                subtitle: Text(post.preview),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),
      ],
    );
  }
}
