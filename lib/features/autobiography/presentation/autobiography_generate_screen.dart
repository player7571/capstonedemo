import 'package:flutter/material.dart';

import '../../../core/widgets/app_button.dart';
import '../data/autobiography_repository_impl.dart';
import 'autobiography_controller.dart';
import 'autobiography_detail_screen.dart';

class AutobiographyGenerateScreen extends StatefulWidget {
  const AutobiographyGenerateScreen({super.key});

  @override
  State<AutobiographyGenerateScreen> createState() =>
      _AutobiographyGenerateScreenState();
}

class _AutobiographyGenerateScreenState
    extends State<AutobiographyGenerateScreen> {
  late final AutobiographyController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AutobiographyController(
      repository: AutobiographyRepositoryImpl(),
    )..loadAutobiographies();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final success = await _controller.generate();
    if (!mounted || !success || _controller.autobiography == null) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AutobiographyDetailScreen(),
      ),
    );
    await _controller.loadAutobiographies();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final latest = _controller.autobiography;

        return Scaffold(
          appBar: AppBar(title: const Text('AI 자서전 생성')),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                '기록을 바탕으로 자서전 초안을 만듭니다.',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              const Text(
                '현재 저장된 기록들을 Cloud Functions로 보내 초안을 생성하고 Firestore에 저장합니다.',
              ),
              const SizedBox(height: 24),
              if (latest != null) ...[
                Card(
                  child: ListTile(
                    title: Text(latest.title),
                    subtitle: Text(
                      latest.summary.isEmpty
                          ? '${latest.recordCount}개의 기록으로 생성된 최신 자서전'
                          : latest.summary,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AutobiographyDetailScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_controller.errorMessage != null) ...[
                Text(
                  _controller.errorMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              AppButton(
                label: _controller.isGenerating ? '생성 중...' : '자서전 생성하기',
                onPressed: _controller.isGenerating ? null : _generate,
              ),
            ],
          ),
        );
      },
    );
  }
}
