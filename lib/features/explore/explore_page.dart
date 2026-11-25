import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_data.dart';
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

final explorePostsProvider =
    FutureProvider.autoDispose<List<Post>>((ref) async {
  if (!SupabaseConfig.isConfigured) return ref.watch(demoStoreProvider).posts;
  final user = ref.watch(currentUserProvider);
  return ref.watch(postRepositoryProvider).getExplorePosts(viewerId: user?.id);
});

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key});

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final _search = TextEditingController();
  List<Profile> _users = [];
  List<Post> _postResults = [];
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _onSearch(String q) async {
    if (q.trim().isEmpty) {
      setState(() {
        _users = [];
        _postResults = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    try {
      if (!SupabaseConfig.isConfigured) {
        final lower = q.trim().toLowerCase();
        if (mounted) {
          setState(() {
            _users = DemoData.profiles
                .where((u) =>
                    u.username.contains(lower) ||
                    (u.fullName?.toLowerCase().contains(lower) ?? false))
                .toList();
            _postResults = ref
                .read(demoStoreProvider)
                .posts
                .where((p) =>
                    (p.caption?.toLowerCase().contains(lower) ?? false) ||
                    (p.author?.username.contains(lower) ?? false))
                .toList();
          });
        }
        return;
      }
      final users =
          await ref.read(profileRepositoryProvider).searchUsers(q);
      final posts = await ref.read(postRepositoryProvider).searchPosts(q);
      if (mounted) {
        setState(() {
          _users = users;
          _postResults = posts;
        });
      }
    } catch (_) {
      // ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    final explore = ref.watch(explorePostsProvider);
    final query = _search.text.trim();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: TextField(
          controller: _search,
          onChanged: _onSearch,
          decoration: InputDecoration(
            hintText: 'Search',
            prefixIcon: const Icon(Icons.search, size: 20),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 0),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (!SupabaseConfig.isConfigured) const SetupBanner(),
          Expanded(
            child: query.isNotEmpty
                ? _searchResults()
                : explore.when(
                    data: (posts) {
                      if (posts.isEmpty) {
                        return const EmptyState(
                          icon: Icons.explore_outlined,
                          title: 'Discover',
                          subtitle: 'Popular posts will appear here.',
                        );
                      }
                      return GridView.builder(
                        padding: const EdgeInsets.all(1),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 1,
                          mainAxisSpacing: 1,
                        ),
                        itemCount: posts.length,
                        itemBuilder: (_, i) {
                          final post = posts[i];
                          final url = post.mediaUrls.isNotEmpty
                              ? post.mediaUrls.first
                              : null;
                          return GestureDetector(
                            onTap: () => context.push('/post/${post.id}'),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (url != null)
                                  NetworkImageView(url: url)
                                else
                                  const ColoredBox(color: AppColors.surface),
                                if (post.isVideo)
                                  const Positioned(
                                    top: 6,
                                    right: 6,
                                    child: Icon(
                                      Icons.play_circle_fill,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    loading: () => const LoadingView(),
                    error: (e, _) => EmptyState(
                      icon: Icons.error_outline,
                      title: 'Could not load explore',
                      subtitle: e.toString(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _searchResults() {
    if (!_searching && _users.isEmpty && _postResults.isEmpty) {
      return const EmptyState(
        icon: Icons.search,
        title: 'No results',
      );
    }
    return ListView(
      children: [
        if (_users.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Users',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ..._users.map(
            (u) => ListTile(
              leading: UserAvatar(url: u.avatarUrl),
              title: Text(u.username,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(u.fullName ?? ''),
              onTap: () => context.push('/profile/${u.id}'),
            ),
          ),
        ],
        if (_postResults.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Posts',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ..._postResults.map(
            (p) => ListTile(
              leading: p.mediaUrls.isNotEmpty
                  ? SizedBox(
                      width: 48,
                      height: 48,
                      child: NetworkImageView(url: p.mediaUrls.first),
                    )
                  : null,
              title: Text(p.caption ?? 'Post'),
              subtitle: Text(p.author?.username ?? ''),
              onTap: () => context.push('/post/${p.id}'),
            ),
          ),
        ],
      ],
    );
  }
}
