import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import 'supabase_client_provider.dart';

final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(supabaseClientProvider));
});

class NotificationRepository {
  NotificationRepository(this._client);

  final SupabaseClient? _client;

  Future<List<AppNotification>> getNotifications(String userId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('notifications')
        .select('*, actor:profiles!notifications_actor_id_fkey(*)')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(50);
    return (rows as List).map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      if (map['actor'] != null) {
        map['profiles'] = map['actor'];
      }
      return AppNotification.fromJson(map);
    }).toList();
  }

  Future<void> markAllRead(String userId) async {
    final client = requireClient(_client);
    await client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  Future<int> unreadCount(String userId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false);
    return (rows as List).length;
  }
}
