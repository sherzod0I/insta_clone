import 'profile.dart';

class Conversation {
  final String id;
  final String user1Id;
  final String user2Id;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final DateTime createdAt;
  final Profile? otherUser;

  const Conversation({
    required this.id,
    required this.user1Id,
    required this.user2Id,
    this.lastMessage,
    this.lastMessageAt,
    required this.createdAt,
    this.otherUser,
  });

  factory Conversation.fromJson(Map<String, dynamic> json, {String? myId}) {
    Profile? other;
    final u1 = json['user1'] ?? json['profiles_user1'];
    final u2 = json['user2'] ?? json['profiles_user2'];
    if (myId != null) {
      final map1 = u1 is Map<String, dynamic> ? u1 : null;
      final map2 = u2 is Map<String, dynamic> ? u2 : null;
      if (map1 != null && map1['id'] != myId) {
        other = Profile.fromJson(map1);
      } else if (map2 != null && map2['id'] != myId) {
        other = Profile.fromJson(map2);
      } else if (map1 != null) {
        other = Profile.fromJson(map1);
      } else if (map2 != null) {
        other = Profile.fromJson(map2);
      }
    }

    return Conversation(
      id: json['id'] as String,
      user1Id: json['user1_id'] as String,
      user2Id: json['user2_id'] as String,
      lastMessage: json['last_message'] as String?,
      lastMessageAt: DateTime.tryParse(json['last_message_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      otherUser: other,
    );
  }
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final bool isRead;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    this.isRead = false,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String,
      content: json['content'] as String? ?? '',
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
