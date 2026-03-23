import 'package:flutter/foundation.dart';

import '../data/record_repository.dart';
import '../data/record_repository_impl.dart';
import '../models/life_record.dart';
import '../models/record_conversation.dart';
import '../models/record_message.dart';

class RecordController extends ChangeNotifier {
  RecordController({RecordRepository? repository})
      : _repository = repository ?? RecordRepositoryImpl();

  static const List<String> questions = [
    '어린 시절 가장 기억에 남는 장소는 어디였나요?',
    '가족과 관련해 가장 따뜻하게 떠오르는 기억은 무엇인가요?',
    '인생에서 스스로 가장 자랑스러웠던 순간은 언제였나요?',
    '힘들었던 시기를 어떻게 견뎌냈는지 이야기해 주세요.',
    '지금의 나를 만든 중요한 만남이나 사건이 있었나요?',
  ];

  final RecordRepository _repository;

  List<RecordConversation> conversations = const [];
  List<LifeRecord> records = const [];
  List<RecordMessage> historyMessages = const [];
  RecordConversation? currentConversation;
  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;

  RecordConversation? get inProgressConversation {
    try {
      return conversations.firstWhere((conversation) => conversation.isInProgress);
    } catch (_) {
      return null;
    }
  }

  String get currentQuestion {
    final index = currentConversation?.currentQuestionIndex ?? 0;
    if (index < 0 || index >= questions.length) {
      return '';
    }
    return questions[index];
  }

  double get progressValue {
    final conversation = currentConversation;
    if (conversation == null || conversation.questionCount == 0) {
      return 0;
    }
    return conversation.answeredCount / conversation.questionCount;
  }

  Future<void> loadHome() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      conversations = await _repository.fetchConversations();
      records = await _repository.fetchMyRecords();
    } catch (_) {
      errorMessage = '기록 목록을 불러오지 못했습니다.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> openConversation(String? conversationId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      if (conversationId == null) {
        currentConversation = await _repository.createConversation(
          questionCount: questions.length,
        );
        historyMessages = const [];
      } else {
        final detail = await _repository.fetchConversation(conversationId);
        currentConversation = detail.conversation;
        historyMessages = detail.messages;
      }
    } catch (_) {
      errorMessage = '기록 대화를 준비하지 못했습니다.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> submitAnswer(String answer) async {
    final conversation = currentConversation;
    if (conversation == null || conversation.isCompleted) {
      return false;
    }

    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final detail = await _repository.submitAnswer(
        conversationId: conversation.id,
        questionIndex: conversation.currentQuestionIndex,
        question: questions[conversation.currentQuestionIndex],
        answer: answer,
        questionCount: questions.length,
      );
      currentConversation = detail.conversation;
      historyMessages = detail.messages;
      return true;
    } catch (_) {
      errorMessage = '답변 저장에 실패했습니다.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }
}
