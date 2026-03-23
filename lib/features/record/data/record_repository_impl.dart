import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/services/firebase_auth_service.dart';
import '../../../core/services/firestore_service.dart';
import '../../auth/models/user_profile.dart';
import '../models/life_record.dart';
import '../models/record_conversation.dart';
import '../models/record_conversation_detail.dart';
import '../models/record_message.dart';
import 'record_repository.dart';

class RecordRepositoryImpl implements RecordRepository {
  RecordRepositoryImpl({
    FirebaseAuthService? authService,
    FirebaseFirestore? firestore,
    FirestoreService? firestoreService,
  })  : _authService = authService ?? FirebaseAuthService(),
        _firestore = firestore ?? FirebaseFirestore.instance,
        _firestoreService = firestoreService ?? FirestoreService();

  final FirebaseAuthService _authService;
  final FirebaseFirestore _firestore;
  final FirestoreService _firestoreService;

  @override
  Future<RecordConversation> createConversation({
    required int questionCount,
  }) async {
    final currentUser = await _requireUser();
    final document = _firestore.collection(FirestorePaths.conversations).doc();
    final now = FieldValue.serverTimestamp();

    await document.set({
      'id': document.id,
      'userId': currentUser.id,
      'title': '새로운 삶의 기록',
      'status': 'in_progress',
      'currentQuestionIndex': 0,
      'answeredCount': 0,
      'questionCount': questionCount,
      'createdAt': now,
      'updatedAt': now,
    });

    final snapshot = await document.get();
    final data = snapshot.data();
    if (data == null) {
      throw StateError('대화 기록을 생성하지 못했습니다.');
    }

    return _conversationFromMap(
      id: snapshot.id,
      data: data,
    );
  }

  @override
  Future<RecordConversationDetail> fetchConversation(String conversationId) async {
    final currentUser = await _requireUser();
    final conversationRef =
        _firestore.collection(FirestorePaths.conversations).doc(conversationId);

    final snapshot = await conversationRef.get();
    final data = snapshot.data();
    if (data == null) {
      throw StateError('기록 대화를 찾을 수 없습니다.');
    }

    final conversation = _conversationFromMap(
      id: snapshot.id,
      data: data,
    );
    if (conversation.userId != currentUser.id) {
      throw StateError('다른 사용자의 기록에는 접근할 수 없습니다.');
    }

    final messagesSnapshot =
        await conversationRef.collection(FirestorePaths.messages).get();
    final messages = messagesSnapshot.docs
        .map(
          (doc) => _messageFromMap(
            id: doc.id,
            data: doc.data(),
          ),
        )
        .toList()
      ..sort(_compareMessages);

    return RecordConversationDetail(
      conversation: conversation,
      messages: messages,
    );
  }

  @override
  Future<List<RecordConversation>> fetchConversations() async {
    final currentUser = await _requireUser();
    final snapshot = await _firestore
        .collection(FirestorePaths.conversations)
        .where('userId', isEqualTo: currentUser.id)
        .get();

    final conversations = snapshot.docs
        .map(
          (doc) => _conversationFromMap(
            id: doc.id,
            data: doc.data(),
          ),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return conversations;
  }

  @override
  Future<List<LifeRecord>> fetchMyRecords() async {
    final currentUser = await _requireUser();
    final conversations = await fetchConversations();

    final aggregated = <LifeRecord>[];
    for (final conversation in conversations) {
      final detail = await fetchConversation(conversation.id);
      final questionMessages =
          detail.messages.where((message) => message.isQuestion).toList();
      final answerMessages =
          detail.messages.where((message) => message.isAnswer).toList();

      if (answerMessages.isEmpty) {
        continue;
      }

      final contentBuffer = StringBuffer();
      for (var i = 0; i < answerMessages.length; i++) {
        final answer = answerMessages[i];
        final question = questionMessages.where(
          (item) => item.questionIndex == answer.questionIndex,
        );
        final prompt = question.isEmpty ? '질문 ${answer.questionIndex + 1}' : question.first.content;

        if (contentBuffer.isNotEmpty) {
          contentBuffer.writeln();
          contentBuffer.writeln();
        }
        contentBuffer.write('질문: $prompt\n답변: ${answer.content}');
      }

      aggregated.add(
        LifeRecord(
          id: conversation.id,
          userId: currentUser.id,
          title: conversation.title,
          content: contentBuffer.toString(),
          createdAt: conversation.createdAt,
          updatedAt: conversation.updatedAt,
        ),
      );
    }

    if (aggregated.isNotEmpty) {
      aggregated.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return aggregated;
    }

    return _firestoreService.fetchRecords(userId: currentUser.id);
  }

  @override
  Future<RecordConversationDetail> submitAnswer({
    required String conversationId,
    required int questionIndex,
    required String question,
    required String answer,
    required int questionCount,
  }) async {
    final currentUser = await _requireUser();
    final conversationRef =
        _firestore.collection(FirestorePaths.conversations).doc(conversationId);
    final questionRef =
        conversationRef.collection(FirestorePaths.messages).doc('q_$questionIndex');
    final answerRef =
        conversationRef.collection(FirestorePaths.messages).doc('a_$questionIndex');

    final existingConversation = await conversationRef.get();
    final existingData = existingConversation.data();
    if (existingData == null) {
      throw StateError('이어쓸 기록을 찾을 수 없습니다.');
    }

    final conversation = _conversationFromMap(
      id: existingConversation.id,
      data: existingData,
    );
    if (conversation.userId != currentUser.id) {
      throw StateError('다른 사용자의 기록에는 저장할 수 없습니다.');
    }

    final now = FieldValue.serverTimestamp();
    final nextIndex = questionIndex + 1;
    final isCompleted = nextIndex >= questionCount;
    final updatedTitle = questionIndex == 0 ? _buildConversationTitle(answer) : conversation.title;

    final batch = _firestore.batch();
    batch.set(questionRef, {
      'id': questionRef.id,
      'role': 'question',
      'content': question.trim(),
      'questionIndex': questionIndex,
      'createdAt': now,
    });
    batch.set(answerRef, {
      'id': answerRef.id,
      'role': 'answer',
      'content': answer.trim(),
      'questionIndex': questionIndex,
      'createdAt': now,
    });
    batch.update(conversationRef, {
      'title': updatedTitle,
      'status': isCompleted ? 'completed' : 'in_progress',
      'currentQuestionIndex': nextIndex,
      'answeredCount': nextIndex,
      'updatedAt': now,
    });
    await batch.commit();

    return fetchConversation(conversationId);
  }

  String _buildConversationTitle(String answer) {
    final normalized = answer.replaceAll('\n', ' ').trim();
    if (normalized.isEmpty) {
      return '삶의 이야기 기록';
    }
    if (normalized.length <= 18) {
      return normalized;
    }
    return '${normalized.substring(0, 18)}...';
  }

  int _compareMessages(RecordMessage a, RecordMessage b) {
    final indexCompare = a.questionIndex.compareTo(b.questionIndex);
    if (indexCompare != 0) {
      return indexCompare;
    }
    if (a.role == b.role) {
      return a.createdAt.compareTo(b.createdAt);
    }
    return a.isQuestion ? -1 : 1;
  }

  RecordConversation _conversationFromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return RecordConversation(
      id: data['id'] as String? ?? id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? '삶의 이야기 기록',
      status: data['status'] as String? ?? 'in_progress',
      currentQuestionIndex: data['currentQuestionIndex'] as int? ?? 0,
      answeredCount: data['answeredCount'] as int? ?? 0,
      questionCount: data['questionCount'] as int? ?? 0,
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestampOrNull(data['updatedAt']),
    );
  }

  RecordMessage _messageFromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return RecordMessage(
      id: data['id'] as String? ?? id,
      role: data['role'] as String? ?? 'answer',
      content: data['content'] as String? ?? '',
      questionIndex: data['questionIndex'] as int? ?? 0,
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  DateTime _parseTimestamp(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  DateTime? _parseTimestampOrNull(Object? value) {
    if (value == null) {
      return null;
    }
    return _parseTimestamp(value);
  }

  Future<UserProfile> _requireUser() async {
    final currentUser = await _authService.currentUser();
    if (currentUser == null || currentUser.id.isEmpty) {
      throw StateError('로그인된 사용자가 없습니다.');
    }
    return currentUser;
  }
}
