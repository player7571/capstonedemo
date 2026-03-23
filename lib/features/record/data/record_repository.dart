import '../models/life_record.dart';
import '../models/record_conversation.dart';
import '../models/record_conversation_detail.dart';

abstract class RecordRepository {
  Future<List<RecordConversation>> fetchConversations();
  Future<RecordConversation> createConversation({
    required int questionCount,
  });
  Future<RecordConversationDetail> fetchConversation(String conversationId);
  Future<RecordConversationDetail> submitAnswer({
    required String conversationId,
    required int questionIndex,
    required String question,
    required String answer,
    required int questionCount,
  });
  Future<List<LifeRecord>> fetchMyRecords();
}
