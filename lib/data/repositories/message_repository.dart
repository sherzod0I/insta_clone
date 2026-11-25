import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/message.dart';
import 'supabase_client_provider.dart';

final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  return MessageRepository(ref.watch(supabaseClientProvider));
});

class MessageRepository {
  MessageRepository(this._client);

  final SupabaseClient? _client;

  Future<List<Conversation>> getConversations(String myId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('conversations')
        .select(
          '*, user1:profiles!conversations_user1_id_fkey(*), user2:profiles!conversations_user2_id_fkey(*)',
        )
        .or('user1_id.eq.$myId,user2_id.eq.$myId')
        .order('last_message_at', ascending: false);
    return (rows as List)
        .map((e) => Conversation.fromJson(
              e as Map<String, dynamic>,
              myId: myId,
            ))
        .toList();
  }

  Future<String> getOrCreateConversation(String otherUserId) async {
    final client = requireClient(_client);
    final result =
        await client.rpc('get_or_create_conversation', params: {
      'other_user': otherUserId,
    });
    return result as String;
  }

  Future<List<ChatMessage>> getMessages(String conversationId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);
    return (rows as List)
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
    required String recipientId,
  }) async {
    final client = requireClient(_client);
    final row = await client
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': senderId,
          'content': content.trim(),
        })
        .select()
        .single();

    await client.from('conversations').update({
      'last_message': content.trim(),
      'last_message_at': DateTime.now().toIso8601String(),
    }).eq('id', conversationId);

    await client.from('notifications').insert({
      'user_id': recipientId,
      'actor_id': senderId,
      'type': 'message',
      'content': content.trim(),
    });

    return ChatMessage.fromJson(row);
  }

  RealtimeChannel? subscribeMessages({
    required String conversationId,
    required void Function(ChatMessage) onInsert,
  }) {
    final client = _client;
    if (client == null) return null;
    return client
        .channel('messages:$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            onInsert(ChatMessage.fromJson(payload.newRecord));
          },
        )
        .subscribe();
  }
}
