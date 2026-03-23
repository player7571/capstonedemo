import 'package:flutter/material.dart';

import '../../../core/widgets/loading_view.dart';
import '../../auth/models/user_profile.dart';
import '../../autobiography/presentation/autobiography_detail_screen.dart';
import '../../autobiography/presentation/autobiography_generate_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../recommendation/presentation/recommendation_screen.dart';
import '../../record/presentation/record_home_screen.dart';
import '../data/feed_repository_impl.dart';
import '../models/feed_post.dart';
import 'feed_controller.dart';
import 'feed_post_detail_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    required this.currentUser,
    required this.isBusy,
    required this.onSignOut,
  });

  final UserProfile currentUser;
  final bool isBusy;
  final Future<void> Function() onSignOut;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late final FeedController _controller;

  @override
  void initState() {
    super.initState();
    _controller = FeedController(repository: FeedRepositoryImpl())
      ..addListener(_onChanged)
      ..loadFeed();
  }

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('피드'),
        actions: [
          TextButton(
            onPressed: widget.isBusy ? null : () => widget.onSignOut(),
            child: const Text('로그아웃'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _controller.loadFeed,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              '${widget.currentUser.name}님, 다시 오셨네요.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              widget.currentUser.isAnonymous
                  ? '현재는 익명 사용자 상태입니다.'
                  : '현재 로그인된 이메일: ${widget.currentUser.email ?? '-'}',
            ),
            const SizedBox(height: 24),
            const Text('핵심 흐름'),
            const SizedBox(height: 12),
            _MenuCard(
              title: '기록 작성',
              description: '삶의 기록을 질문 단위로 남깁니다.',
              onTap: () => _openAndRefresh(context, const RecordHomeScreen()),
            ),
            _MenuCard(
              title: '내 기록 보기',
              description: '진행 중인 대화를 이어쓰고 지난 기록을 확인합니다.',
              onTap: () => _openAndRefresh(context, const RecordHomeScreen()),
            ),
            _MenuCard(
              title: 'AI 자서전 생성',
              description: '기록을 바탕으로 자서전 초안을 만듭니다.',
              onTap: () =>
                  _openAndRefresh(context, const AutobiographyGenerateScreen()),
            ),
            _MenuCard(
              title: '생성된 자서전',
              description: '생성본을 확인하고 피드에 공유합니다.',
              onTap: () =>
                  _openAndRefresh(context, const AutobiographyDetailScreen()),
            ),
            _MenuCard(
              title: '내 정보',
              description: '프로필과 향후 설정 영역입니다.',
              onTap: () => _open(context, const ProfileScreen()),
            ),
            _MenuCard(
              title: '추천 탐색',
              description: '오래 읽은 글과 관심 주제를 바탕으로 추천을 확인합니다.',
              onTap: () => _open(
                context,
                RecommendationScreen(currentUser: widget.currentUser),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              '공개 피드',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (_controller.isLoading && _controller.posts.isEmpty)
              const SizedBox(
                height: 180,
                child: LoadingView(message: '공유된 자서전을 불러오는 중입니다...'),
              )
            else if (_controller.errorMessage != null && _controller.posts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  _controller.errorMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              )
            else if (_controller.posts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('아직 공유된 자서전이 없습니다. 첫 번째 자서전을 공유해 보세요.'),
              )
            else
              ..._controller.posts.map(
                (post) => _FeedPostCard(
                  post: post,
                    onTap: () => _open(
                      context,
                      FeedPostDetailScreen(
                        post: post,
                        currentUser: widget.currentUser,
                      ),
                      refreshAfterPop: true,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    Widget screen, {
    bool refreshAfterPop = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );

    if (refreshAfterPop) {
      await _controller.loadFeed();
    }
  }

  Future<void> _openAndRefresh(BuildContext context, Widget screen) async {
    await _open(context, screen);
    await _controller.loadFeed();
  }
}

class _FeedPostCard extends StatelessWidget {
  const _FeedPostCard({
    required this.post,
    required this.onTap,
  });

  final FeedPost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                post.preview,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              if (post.tags.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: post.tags
                      .take(4)
                      .map<Widget>((tag) => Chip(label: Text('#$tag')))
                      .toList(),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      post.authorName,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.title,
    required this.description,
    required this.onTap,
  });

  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        title: Text(title),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
