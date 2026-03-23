import 'package:flutter/material.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/loading_view.dart';
import '../data/record_repository_impl.dart';
import '../models/record_conversation.dart';
import 'question_answer_screen.dart';
import 'record_controller.dart';

class RecordHomeScreen extends StatefulWidget {
  const RecordHomeScreen({super.key});

  @override
  State<RecordHomeScreen> createState() => _RecordHomeScreenState();
}

class _RecordHomeScreenState extends State<RecordHomeScreen> {
  late final RecordController _controller;

  @override
  void initState() {
    super.initState();
    _controller = RecordController(repository: RecordRepositoryImpl())
      ..addListener(_onChanged)
      ..loadHome();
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

  Future<void> _openConversation({String? conversationId}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => QuestionAnswerScreen(
          conversationId: conversationId,
        ),
      ),
    );

    await _controller.loadHome();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('기록 시작')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _controller.isLoading ? null : () => _openConversation(),
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('새 기록 시작'),
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_controller.isLoading) {
      return const LoadingView(message: '기록 대화를 불러오는 중입니다...');
    }

    return RefreshIndicator(
      onRefresh: _controller.loadHome,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '질문에 답하며 삶의 이야기를 기록합니다.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            '이전에 작성 중이던 기록이 있으면 이어서 답할 수 있고, 새 기록도 바로 시작할 수 있습니다.',
          ),
          const SizedBox(height: 24),
          if (_controller.errorMessage != null) ...[
            Text(
              _controller.errorMessage!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_controller.inProgressConversation != null)
            _ConversationHighlightCard(
              conversation: _controller.inProgressConversation!,
              onTap: () => _openConversation(
                conversationId: _controller.inProgressConversation!.id,
              ),
            ),
          if (_controller.conversations.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Text('아직 시작한 기록이 없습니다. 첫 번째 질문부터 시작해 보세요.'),
            )
          else ...[
            const SizedBox(height: 24),
            Text(
              '내 기록 대화',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ..._controller.conversations.map(
              (conversation) => _ConversationListTile(
                conversation: conversation,
                onTap: () => _openConversation(
                  conversationId: conversation.id,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConversationHighlightCard extends StatelessWidget {
  const _ConversationHighlightCard({
    required this.conversation,
    required this.onTap,
  });

  final RecordConversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = conversation.questionCount == 0
        ? 0.0
        : conversation.answeredCount / conversation.questionCount;

    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '이어서 작성하기',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(conversation.title),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            Text(
              '${conversation.answeredCount}/${conversation.questionCount} 질문 완료',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onTap,
              child: const Text('이어서 답하기'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationListTile extends StatelessWidget {
  const _ConversationListTile({
    required this.conversation,
    required this.onTap,
  });

  final RecordConversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle =
        '${conversation.answeredCount}/${conversation.questionCount} 질문 · ${formatDateLabel(conversation.createdAt)}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        title: Text(conversation.title),
        subtitle: Text(subtitle),
        trailing: conversation.isCompleted
            ? const Chip(label: Text('완료'))
            : const Chip(label: Text('진행 중')),
      ),
    );
  }
}
