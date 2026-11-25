import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_data.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/message.dart';
import '../../data/models/profile.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/message_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/user_avatar.dart';

final conversationsProvider =
    FutureProvider.autoDispose<List<Conversation>>((ref) async {
  if (!SupabaseConfig.isConfigured) {
    return ref.watch(demoStoreProvider).conversations;
  }
  final user = ref.watch(currentUserProvider);
  if (user == null) return ref.watch(demoStoreProvider).conversations;
  return ref.watch(messageRepositoryProvider).getConversations(user.id);
});

class MessagesPage extends ConsumerStatefulWidget {
  const MessagesPage({super.key});

  @override
  ConsumerState<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends ConsumerState<MessagesPage> {
  final _search = TextEditingController();
  List<Profile> _results = [];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _searchUsers(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    if (!SupabaseConfig.isConfigured) {
      final lower = q.trim().toLowerCase();
      setState(() {
        _results = DemoData.profiles
            .where((u) =>
                u.id != 'demo-user-1' &&
                (u.username.contains(lower) ||
                    (u.fullName?.toLowerCase().contains(lower) ?? false)))
            .toList();
      });
      return;
    }
    try {
      final users = await ref.read(profileRepositoryProvider).searchUsers(q);
      if (mounted) setState(() => _results = users);
    } catch (_) {}
  }

  void _openChat(Profile user) {
    if (!SupabaseConfig.isConfigured) {
      final id =
          ref.read(demoStoreProvider.notifier).getOrCreateConversation(user);
      context.push('/chat/$id?other=${user.id}');
      return;
    }
    final me = ref.read(currentUserProvider);
    if (me == null) return;
    ref.read(messageRepositoryProvider).getOrCreateConversation(user.id).then(
      (id) {
        if (mounted) context.push('/chat/$id?other=${user.id}');
      },
      onError: (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(conversationsProvider);
    final suggested = DemoData.profiles
        .where((u) => u.id != 'demo-user-1')
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              onChanged: _searchUsers,
              decoration: const InputDecoration(
                hintText: 'Search users to message',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (_results.isNotEmpty)
            ..._results.map(
              (u) => ListTile(
                leading: UserAvatar(url: u.avatarUrl, size: 44),
                title: Text(
                  u.username,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(u.fullName ?? ''),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openChat(u),
              ),
            )
          else if (!SupabaseConfig.isConfigured) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Start a chat',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: suggested.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final u = suggested[i];
                  return GestureDetector(
                    onTap: () => _openChat(u),
                    child: SizedBox(
                      width: 72,
                      child: Column(
                        children: [
                          UserAvatar(url: u.avatarUrl, size: 56, showRing: true),
                          const SizedBox(height: 6),
                          Text(
                            u.username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(),
          ],
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => EmptyState(
                icon: Icons.error_outline,
                title: 'Could not load messages',
                subtitle: e.toString(),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: 'No messages yet',
                    subtitle: 'Tap a user above to start chatting.',
                  );
                }
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final c = list[i];
                    final other = c.otherUser;
                    return ListTile(
                      leading: UserAvatar(url: other?.avatarUrl),
                      title: Text(
                        other?.username ?? 'User',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        c.lastMessage ?? 'Say hello',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: c.lastMessageAt == null
                          ? null
                          : Text(
                              formatChatTime(c.lastMessageAt!),
                              style: const TextStyle(fontSize: 12),
                            ),
                      onTap: () => context.push(
                        '/chat/${c.id}?other=${other?.id ?? ''}',
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
