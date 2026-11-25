import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_data.dart';
import '../../core/demo/demo_session.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/post.dart';
import '../../data/models/profile.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/network_media.dart';
import '../../shared/widgets/user_avatar.dart';

final profileProvider =
    FutureProvider.autoDispose.family<Profile?, String?>((ref, userId) async {
  final demo = ref.watch(demoSessionProvider);
  if (!SupabaseConfig.isConfigured) {
    final store = ref.watch(demoStoreProvider);
    final id = userId ?? demo.profile.id;
    final posts = store.posts.where((p) => p.userId == id).length;
    if (id == demo.profile.id || userId == null) {
      return demo.profile.copyWith(
        postsCount: posts,
        followersCount: 248,
        followingCount: 186 + store.followingIds.length,
      );
    }
    final following = store.followingIds.contains(id);
    final base = DemoData.profileById(id);
    return base.copyWith(
      postsCount: posts,
      followersCount: base.followersCount + (following ? 1 : 0),
      isFollowing: following,
    );
  }
  final me = ref.watch(currentUserProvider);
  final id = userId ?? me?.id;
  if (id == null) return null;
  return ref.watch(profileRepositoryProvider).getProfile(id, viewerId: me?.id);
});

final userPostsProvider =
    FutureProvider.autoDispose.family<List<Post>, String?>((ref, userId) async {
  final demo = ref.watch(demoSessionProvider);
  if (!SupabaseConfig.isConfigured) {
    final id = userId ?? demo.profile.id;
    return ref
        .watch(demoStoreProvider)
        .posts
        .where((p) => p.userId == id)
        .toList();
  }
  final me = ref.watch(currentUserProvider);
  final id = userId ?? me?.id;
  if (id == null) return [];
  return ref.watch(postRepositoryProvider).getUserPosts(id, viewerId: me?.id);
});

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, this.userId});

  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider);
    final demo = ref.watch(demoSessionProvider);
    final profileAsync = ref.watch(profileProvider(userId));
    final postsAsync = ref.watch(userPostsProvider(userId));
    final isOwn = userId == null ||
        userId == me?.id ||
        userId == demo.profile.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          profileAsync.valueOrNull?.username ?? 'Profile',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          if (isOwn) ...[
            IconButton(
              onPressed: () => context.push('/messages'),
              icon: const Icon(Icons.menu),
            ),
            IconButton(
              onPressed: () async {
                if (SupabaseConfig.isConfigured && me != null) {
                  await ref.read(authRepositoryProvider).signOut();
                }
                await ref.read(demoSessionProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout),
            ),
          ],
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Could not load profile',
          subtitle: e.toString(),
        ),
        data: (profile) {
          if (profile == null) {
            return EmptyState(
              icon: Icons.person_outline,
              title: 'Sign in to view profile',
              action: ElevatedButton(
                onPressed: () => context.go('/login'),
                child: const Text('Log in'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(profileProvider(userId));
              ref.invalidate(userPostsProvider(userId));
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _Header(profile: profile, isOwn: isOwn)),
                postsAsync.when(
                  data: (posts) {
                    if (posts.isEmpty) {
                      return const SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          icon: Icons.grid_on_outlined,
                          title: 'No posts yet',
                        ),
                      );
                    }
                    return SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 1,
                        mainAxisSpacing: 1,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (_, i) {
                          final post = posts[i];
                          final url = post.mediaUrls.isNotEmpty
                              ? post.mediaUrls.first
                              : null;
                          return GestureDetector(
                            onTap: () => context.push('/post/${post.id}'),
                            child: url == null
                                ? const ColoredBox(color: AppColors.surface)
                                : NetworkImageView(url: url),
                          );
                        },
                        childCount: posts.length,
                      ),
                    );
                  },
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: LoadingView(),
                    ),
                  ),
                  error: (e, _) => SliverToBoxAdapter(child: Text('$e')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.profile, required this.isOwn});

  final Profile profile;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider);

    Future<void> toggleFollow() async {
      if (!SupabaseConfig.isConfigured || me == null) {
        ref.read(demoStoreProvider.notifier).toggleFollow(profile.id);
        ref.invalidate(profileProvider(profile.id));
        ref.invalidate(profileProvider(null));
        return;
      }
      final repo = ref.read(profileRepositoryProvider);
      if (profile.isFollowing) {
        await repo.unfollow(me.id, profile.id);
      } else {
        await repo.follow(me.id, profile.id);
      }
      ref.invalidate(profileProvider(profile.id));
    }

    Future<void> openMessage() async {
      if (!SupabaseConfig.isConfigured) {
        final id = ref
            .read(demoStoreProvider.notifier)
            .getOrCreateConversation(profile);
        if (context.mounted) {
          context.push('/chat/$id?other=${profile.id}');
        }
        return;
      }
      if (context.mounted) context.push('/messages');
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(url: profile.avatarUrl, size: 86),
              const SizedBox(width: 24),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Stat(label: 'Posts', value: profile.postsCount),
                    GestureDetector(
                      onTap: () => context.push('/followers/${profile.id}'),
                      child: _Stat(
                        label: 'Followers',
                        value: profile.followersCount,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/following/${profile.id}'),
                      child: _Stat(
                        label: 'Following',
                        value: profile.followingCount,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (profile.fullName != null && profile.fullName!.isNotEmpty)
            Text(
              profile.fullName!,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          if (profile.bio != null && profile.bio!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(profile.bio!),
            ),
          const SizedBox(height: 12),
          if (isOwn)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.push('/edit-profile'),
                child: const Text('Edit profile'),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: profile.isFollowing
                      ? OutlinedButton(
                          onPressed: toggleFollow,
                          child: const Text('Following'),
                        )
                      : ElevatedButton(
                          onPressed: toggleFollow,
                          child: const Text('Follow'),
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: openMessage,
                    child: const Text('Message'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        Text(label, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}
