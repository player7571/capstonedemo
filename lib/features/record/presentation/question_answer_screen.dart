import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import '../../../core/services/speech_to_text_service.dart';
import '../../../core/services/text_to_speech_service.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loading_view.dart';
import '../data/record_repository_impl.dart';
import '../models/record_message.dart';
import 'record_controller.dart';

class QuestionAnswerScreen extends StatefulWidget {
  const QuestionAnswerScreen({
    super.key,
    this.conversationId,
  });

  final String? conversationId;

  @override
  State<QuestionAnswerScreen> createState() => _QuestionAnswerScreenState();
}

class _QuestionAnswerScreenState extends State<QuestionAnswerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _answerController = TextEditingController();
  late final RecordController _controller;
  late final TextToSpeechService _textToSpeechService;
  late final SpeechToTextService _speechToTextService;

  String? _lastQuestionRead;
  String _speechStatus = '질문을 듣거나 말로 답변할 수 있습니다.';
  String _speechBaseText = '';
  bool _isSpeaking = false;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _textToSpeechService = TextToSpeechService();
    _speechToTextService = SpeechToTextService();
    _controller = RecordController(repository: RecordRepositoryImpl())
      ..addListener(_onChanged)
      ..openConversation(widget.conversationId);
  }

  @override
  void dispose() {
    _stopVoiceFeatures();
    _answerController.dispose();
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _onChanged() {
    final question = _controller.currentQuestion;
    final shouldReadQuestion = question.isNotEmpty &&
        !(_controller.currentConversation?.isCompleted ?? true) &&
        question != _lastQuestionRead;

    if (mounted) {
      setState(() {});
    }

    if (shouldReadQuestion) {
      _lastQuestionRead = question;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _readCurrentQuestion();
        }
      });
    }
  }

  Future<void> _submit() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final wasCompleted = _controller.currentConversation?.isCompleted ?? false;
    final messenger = ScaffoldMessenger.of(context);
    await _speechToTextService.stopListening();
    setState(() {
      _isListening = false;
      _speechStatus = '답변을 저장하는 중입니다.';
    });
    final success = await _controller.submitAnswer(_answerController.text);
    if (!mounted || !success) {
      return;
    }

    _answerController.clear();

    if (!wasCompleted && (_controller.currentConversation?.isCompleted ?? false)) {
      await _textToSpeechService.stop();
      messenger.showSnackBar(
        const SnackBar(content: Text('모든 질문에 답했습니다. 기록이 완료되었습니다.')),
      );
    }
  }

  Future<void> _readCurrentQuestion() async {
    final question = _controller.currentQuestion;
    if (question.isEmpty) {
      return;
    }

    await _speechToTextService.stopListening();
    if (!mounted) {
      return;
    }

    setState(() {
      _isListening = false;
      _isSpeaking = true;
      _speechStatus = '질문을 읽어드리고 있습니다.';
    });

    try {
      await _textToSpeechService.speak(question);
      if (!mounted) {
        return;
      }
      setState(() {
        _speechStatus = '질문 읽기가 끝났습니다. 답변을 말하거나 직접 적어 주세요.';
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _speechStatus = '질문 읽기에 실패했습니다. 기기 음성 설정을 확인해 주세요.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }
    }
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechToTextService.stopListening();
      if (!mounted) {
        return;
      }
      setState(() {
        _isListening = false;
        _speechStatus = '음성 입력을 멈췄습니다. 내용을 확인해 주세요.';
      });
      return;
    }

    await _textToSpeechService.stop();
    _speechBaseText = _answerController.text.trim();

    if (mounted) {
      setState(() {
        _isSpeaking = false;
        _speechStatus = '듣고 있습니다. 천천히 말씀해 주세요.';
      });
    }

    try {
      await _speechToTextService.startListening(
        onResult: _handleSpeechResult,
        onStatus: _handleSpeechStatus,
        onError: _handleSpeechError,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isListening = true;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isListening = false;
        _speechStatus = '마이크 권한 또는 음성 인식 설정을 확인해 주세요.';
      });
    }
  }

  Future<void> _stopVoiceFeatures() async {
    await _speechToTextService.stopListening();
    await _textToSpeechService.stop();
  }

  void _handleSpeechResult(SpeechRecognitionResult result) {
    final recognizedWords = result.recognizedWords.trim();
    final combinedText = recognizedWords.isEmpty
        ? _speechBaseText
        : _speechBaseText.isEmpty
            ? recognizedWords
            : '$_speechBaseText $recognizedWords';

    _answerController.value = TextEditingValue(
      text: combinedText,
      selection: TextSelection.collapsed(offset: combinedText.length),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _speechStatus = result.finalResult
          ? '음성 입력이 반영되었습니다. 내용을 확인해 주세요.'
          : '듣고 있습니다. 계속 말씀해 주세요.';
      if (result.finalResult) {
        _isListening = false;
      }
    });
  }

  void _handleSpeechStatus(String status) {
    if (!mounted) {
      return;
    }

    final normalized = status.toLowerCase();
    setState(() {
      if (normalized == 'listening') {
        _isListening = true;
        _speechStatus = '듣고 있습니다. 천천히 말씀해 주세요.';
      } else if (normalized == 'done' || normalized == 'notlistening') {
        _isListening = false;
        _speechStatus = '음성 입력이 끝났습니다. 내용을 확인해 주세요.';
      }
    });
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    if (!mounted) {
      return;
    }

    setState(() {
      _isListening = false;
      _speechStatus = '음성 입력 중 문제가 발생했습니다: ${error.errorMsg}';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isLoading) {
      return const Scaffold(
        body: LoadingView(message: '질문을 준비하는 중입니다...'),
      );
    }

    if (_controller.currentConversation == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('질문에 답하기')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _controller.errorMessage ?? '기록 대화를 열지 못했습니다.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => _controller.openConversation(widget.conversationId),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final conversation = _controller.currentConversation!;

    return Scaffold(
      appBar: AppBar(title: const Text('질문에 답하기')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              conversation.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: _controller.progressValue),
            const SizedBox(height: 8),
            Text(
              '${conversation.answeredCount}/${conversation.questionCount} 질문 완료',
            ),
            const SizedBox(height: 24),
            if (_controller.historyMessages.isNotEmpty) ...[
              Text(
                '이전 답변',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              ..._controller.historyMessages.map(_MessageCard.new),
              const SizedBox(height: 24),
            ],
            if (conversation.isCompleted)
              _CompletedCard(
                onBack: () => Navigator.of(context).pop(true),
              )
            else ...[
              Text(
                '현재 질문',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    _controller.currentQuestion,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _VoiceHelperCard(
                isSpeaking: _isSpeaking,
                isListening: _isListening,
                statusText: _speechStatus,
                onReadQuestion: _isListening ? null : _readCurrentQuestion,
                onToggleListening: _isSpeaking ? null : _toggleListening,
              ),
              const SizedBox(height: 16),
              Form(
                key: _formKey,
                child: AppTextField(
                  controller: _answerController,
                  labelText: '답변',
                  hintText: '생각나는 이야기를 천천히 적어 주세요.',
                  maxLines: 6,
                  validator: Validators.requiredText,
                ),
              ),
              if (_controller.errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  _controller.errorMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              AppButton(
                label: _controller.isSubmitting ? '저장 중...' : '답변 저장 후 다음 질문',
                onPressed: _controller.isSubmitting ? null : _submit,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message);

  final RecordMessage message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: message.isQuestion
          ? Theme.of(context).colorScheme.surfaceContainerHighest
          : Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.isQuestion ? '질문' : '답변',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Text(message.content),
          ],
        ),
      ),
    );
  }
}

class _CompletedCard extends StatelessWidget {
  const _CompletedCard({
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '기록이 완료되었습니다.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            const Text(
              '이 대화는 자서전 생성에 활용할 수 있습니다. 기록 홈으로 돌아가 다른 대화를 시작하거나 이어서 확인해 보세요.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onBack,
              child: const Text('기록 홈으로 돌아가기'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceHelperCard extends StatelessWidget {
  const _VoiceHelperCard({
    required this.isSpeaking,
    required this.isListening,
    required this.statusText,
    required this.onReadQuestion,
    required this.onToggleListening,
  });

  final bool isSpeaking;
  final bool isListening;
  final String statusText;
  final VoidCallback? onReadQuestion;
  final VoidCallback? onToggleListening;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '말로 듣고 말로 답하기',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(statusText),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReadQuestion,
                    icon: Icon(
                      isSpeaking ? Icons.volume_up : Icons.play_circle_outline,
                    ),
                    label: Text(isSpeaking ? '읽는 중...' : '질문 다시 듣기'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onToggleListening,
                    icon: Icon(isListening ? Icons.stop_circle : Icons.mic),
                    label: Text(isListening ? '듣기 멈추기' : '말로 답변하기'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
