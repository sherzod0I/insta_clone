import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/supabase_config.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/user_avatar.dart';

final notificationsProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) async {
  if (!SupabaseConfig.isConfigured) return [];
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final repo = ref.watch(notificationRepositoryProvider);
  final list = await repo.getNotifications(user.id);
  await repo.markAllRead(user.id);
  return list;
});

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Could not load notifications',
          subtitle: e.toString(),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.favorite_border,
              title: 'No notifications',
              subtitle: 'Likes, comments and follows will show up here.',
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (_, i) {
              final n = list[i];
              return ListTile(
                leading: UserAvatar(
                  url: n.actor?.avatarUrl,
                  onTap: () => context.push('/profile/${n.actorId}'),
                ),
                title: Text(n.message),
                subtitle: Text(formatRelative(n.createdAt)),
                trailing: n.isRead
                    ? null
                    : Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0095F6),
                          shape: BoxShape.circle,
                        ),
                      ),
                onTap: () {
                  if (n.postId != null) {
                    context.push('/post/${n.postId}');
                  } else {
                    context.push('/profile/${n.actorId}');
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
