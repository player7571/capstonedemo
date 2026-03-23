import 'package:flutter/material.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_view.dart';
import '../data/autobiography_repository_impl.dart';
import '../models/autobiography.dart';
import 'autobiography_controller.dart';

class AutobiographyDetailScreen extends StatefulWidget {
  const AutobiographyDetailScreen({super.key});

  @override
  State<AutobiographyDetailScreen> createState() =>
      _AutobiographyDetailScreenState();
}

class _AutobiographyDetailScreenState extends State<AutobiographyDetailScreen> {
  late final AutobiographyController _controller;
  String? _selectedAutobiographyId;

  @override
  void initState() {
    super.initState();
    _controller = AutobiographyController(
      repository: AutobiographyRepositoryImpl(),
    )
      ..addListener(_onChanged)
      ..loadAutobiographies();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _onChanged() {
    final items = _controller.autobiographies;
    if (_selectedAutobiographyId == null && items.isNotEmpty) {
      _selectedAutobiographyId = items.first.id;
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _publish(Autobiography autobiography) async {
    final success = await _controller.publish(autobiography);
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? '피드에 공유되었습니다.' : (_controller.errorMessage ?? '공유에 실패했습니다.'),
        ),
      ),
    );

    if (success) {
      await _controller.loadAutobiographies();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isLoading) {
      return const Scaffold(
        body: LoadingView(message: '자서전을 불러오는 중입니다...'),
      );
    }

    if (_controller.autobiographies.isEmpty) {
      return const Scaffold(
        body: EmptyState(
          title: '생성된 자서전이 없습니다',
          description: '기록을 충분히 쌓은 뒤 자서전을 생성하면 여기에서 확인할 수 있습니다.',
        ),
      );
    }

    final selected = _controller.autobiographies.firstWhere(
      (item) => item.id == _selectedAutobiographyId,
      orElse: () => _controller.autobiographies.first,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('생성된 자서전')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            selected.title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${selected.recordCount}개의 기록으로 생성됨 · ${formatDateLabel(selected.createdAt)}',
          ),
          if (selected.summary.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              selected.summary,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(
                onPressed: _controller.isPublishing
                    ? null
                    : () => _publish(selected),
                icon: const Icon(Icons.ios_share),
                label: Text(
                  selected.isPublished ? '다시 공유하기' : '피드에 공유',
                ),
              ),
              const SizedBox(width: 12),
              if (selected.isPublished)
                const Chip(label: Text('공유됨')),
            ],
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
          if (selected.tags.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: selected.tags
                  .map((tag) => Chip(label: Text('#$tag')))
                  .toList(),
            ),
            const SizedBox(height: 24),
          ],
          Text(
            selected.content,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          Text(
            '이전 생성 기록',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          ..._controller.autobiographies.map(
            (item) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                selected: item.id == selected.id,
                onTap: () {
                  setState(() {
                    _selectedAutobiographyId = item.id;
                  });
                },
                title: Text(item.title),
                subtitle: Text(
                  '${formatDateLabel(item.createdAt)} · ${item.recordCount}개 기록',
                ),
                trailing: item.isPublished
                    ? const Chip(label: Text('공유됨'))
                    : const Icon(Icons.chevron_right),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
