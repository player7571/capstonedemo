import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/models/user_profile.dart';
import '../data/feed_repository_impl.dart';
import '../models/feed_comment.dart';
import '../models/feed_post.dart';
import '../../recommendation/data/recommendation_repository_impl.dart';
import 'feed_detail_controller.dart';

class FeedPostDetailScreen extends StatefulWidget {
  const FeedPostDetailScreen({
    super.key,
    required this.post,
    required this.currentUser,
  });

  final FeedPost post;
  final UserProfile currentUser;

  @override
  State<FeedPostDetailScreen> createState() => _FeedPostDetailScreenState();
}

class _FeedPostDetailScreenState extends State<FeedPostDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  late final FeedDetailController _controller;
  late final RecommendationRepositoryImpl _recommendationRepository;
  late int _commentCount;
  late final Stopwatch _readingStopwatch;

  @override
  void initState() {
    super.initState();
    _commentCount = widget.post.commentCount;
    _readingStopwatch = Stopwatch()..start();
    _recommendationRepository = RecommendationRepositoryImpl();
    _controller = FeedDetailController(repository: FeedRepositoryImpl())
      ..addListener(_onChanged)
      ..loadComments(widget.post.id);
  }

  @override
  void dispose() {
    _readingStopwatch.stop();
    if (_readingStopwatch.elapsed.inSeconds >= 15) {
      unawaited(
        _recommendationRepository.saveReadingLog(
          currentUser: widget.currentUser,
          post: widget.post,
          readSeconds: _readingStopwatch.elapsed.inSeconds,
        ),
      );
    }
    _commentController.dispose();
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {
        _commentCount = _controller.comments.length;
      });
    }
  }

  Future<void> _submitComment() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final success = await _controller.addComment(
      postId: widget.post.id,
      currentUser: widget.currentUser,
      content: _commentController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      _commentController.clear();
      FocusScope.of(context).unfocus();
    }
  }

  Future<void> _deleteComment(FeedComment comment) async {
    final success = await _controller.deleteComment(
      postId: widget.post.id,
      commentId: comment.id,
      currentUserId: widget.currentUser.id,
    );

    if (!mounted || success) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_controller.errorMessage ?? '댓글 삭제에 실패했습니다.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('공유된 자서전')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              widget.post.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.post.authorName} · ${formatDateLabel(widget.post.createdAt)} · ${widget.post.recordCount}개 기록',
            ),
            if (widget.post.summary.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                widget.post.summary,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
            if (widget.post.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.post.tags
                    .map((tag) => Chip(label: Text('#$tag')))
                    .toList(),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              widget.post.content,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 32),
            Text(
              '댓글 $_commentCount개',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  AppTextField(
                    controller: _commentController,
                    labelText: '댓글',
                    hintText: '이 자서전에 남기고 싶은 말을 적어 주세요.',
                    maxLines: 3,
                    validator: Validators.requiredText,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: _controller.isSubmitting ? '등록 중...' : '댓글 작성',
                    onPressed: _controller.isSubmitting ? null : _submitComment,
                  ),
                ],
              ),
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
            const SizedBox(height: 24),
            if (_controller.isLoading)
              const LoadingView(message: '댓글을 불러오는 중입니다...')
            else if (_controller.comments.isEmpty)
              const Text('아직 댓글이 없습니다. 첫 번째 댓글을 남겨 보세요.')
            else
              ..._controller.comments.map(
                (comment) => _CommentCard(
                  comment: comment,
                  canDelete: comment.authorId == widget.currentUser.id,
                  isBusy: _controller.isSubmitting,
                  onDelete: () => _deleteComment(comment),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    required this.comment,
    required this.canDelete,
    required this.isBusy,
    required this.onDelete,
  });

  final FeedComment comment;
  final bool canDelete;
  final bool isBusy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    comment.authorName,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(
                  formatDateTimeLabel(comment.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (canDelete) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: isBusy ? null : onDelete,
                    icon: const Icon(Icons.delete_outline),
                    tooltip: '댓글 삭제',
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(comment.content),
          ],
        ),
      ),
    );
  }
}
