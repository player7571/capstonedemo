import 'record_conversation.dart';
import 'record_message.dart';

class RecordConversationDetail {
  const RecordConversationDetail({
    required this.conversation,
    required this.messages,
  });

  final RecordConversation conversation;
  final List<RecordMessage> messages;
}
