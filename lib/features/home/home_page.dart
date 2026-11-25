import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/post.dart';
import '../../data/models/story.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../../data/repositories/story_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../stories/stories_bar.dart';
import 'post_card.dart';

final feedProvider = FutureProvider.autoDispose<List<Post>>((ref) async {
  if (!SupabaseConfig.isConfigured) {
    return ref.watch(demoStoreProvider).posts;
  }
  final user = ref.watch(currentUserProvider);
  if (user == null) return ref.watch(demoStoreProvider).posts;
  return ref.watch(postRepositoryProvider).getFeed(user.id);
});

final storiesProvider =
    FutureProvider.autoDispose<List<StoryGroup>>((ref) async {
  if (!SupabaseConfig.isConfigured) {
    return ref.watch(demoStoreProvider).storyGroups;
  }
  final user = ref.watch(currentUserProvider);
  if (user == null) return ref.watch(demoStoreProvider).storyGroups;
  return ref.watch(storyRepositoryProvider).getActiveStories(user.id);
});

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(feedProvider);
    final stories = ref.watch(storiesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Instagram',
          style: GoogleFonts.grandHotel(
            fontSize: 34,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push('/notifications'),
            icon: const Icon(Icons.favorite_border_rounded),
          ),
          IconButton(
            tooltip: 'Messages / Chat',
            onPressed: () => context.push('/messages'),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              onRefresh: () async {
                ref.invalidate(feedProvider);
                ref.invalidate(storiesProvider);
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: stories.when(
                      data: (groups) => StoriesBar(groups: groups),
                      loading: () => const SizedBox(height: 108),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Divider(height: 1),
                    ),
                  ),
                  feed.when(
                    data: (posts) {
                      if (posts.isEmpty) {
                        return const SliverFillRemaining(
                          child: EmptyState(
                            icon: Icons.photo_outlined,
                            title: 'Welcome to Insta',
                            subtitle:
                                'Follow people or create your first post to see the feed.',
                          ),
                        );
                      }
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(milliseconds: 280 + (i * 40)),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, child) => Opacity(
                              opacity: value,
                              child: Transform.translate(
                                offset: Offset(0, 12 * (1 - value)),
                                child: child,
                              ),
                            ),
                            child: PostCard(
                              post: posts[i],
                              onChanged: () => ref.invalidate(feedProvider),
                            ),
                          ),
                          childCount: posts.length,
                        ),
                      );
                    },
                    loading: () => const SliverFillRemaining(
                      child: LoadingView(),
                    ),
                    error: (e, _) => SliverFillRemaining(
                      child: EmptyState(
                        icon: Icons.error_outline,
                        title: 'Could not load feed',
                        subtitle: e.toString(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
