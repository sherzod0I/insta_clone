import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_store.dart';
import '../../data/models/post.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../../shared/widgets/loading_view.dart';
import 'post_card.dart';

final postDetailProvider =
    FutureProvider.autoDispose.family<Post, String>((ref, id) async {
  if (!SupabaseConfig.isConfigured) {
    final posts = ref.watch(demoStoreProvider).posts;
    return posts.firstWhere(
      (p) => p.id == id,
      orElse: () => posts.first,
    );
  }
  final user = ref.watch(currentUserProvider);
  return ref.watch(postRepositoryProvider).getPost(id, viewerId: user?.id);
});

class PostDetailPage extends ConsumerWidget {
  const PostDetailPage({super.key, required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(postDetailProvider(postId));
    return Scaffold(
      appBar: AppBar(title: const Text('Post')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Post unavailable',
          subtitle: e.toString(),
        ),
        data: (post) => ListView(
          children: [
            PostCard(
              post: post,
              onChanged: () => ref.invalidate(postDetailProvider(postId)),
            ),
          ],
        ),
      ),
    );
  }
}
