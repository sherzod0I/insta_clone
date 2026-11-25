import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/post.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../../shared/widgets/network_media.dart';
import '../../shared/widgets/user_avatar.dart';
import 'comments_sheet.dart';
import 'home_page.dart';

class PostCard extends ConsumerStatefulWidget {
  const PostCard({super.key, required this.post, this.onChanged});

  final Post post;
  final VoidCallback? onChanged;

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  late Post _post;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
  }

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.id != widget.post.id ||
        oldWidget.post.likedByMe != widget.post.likedByMe) {
      _post = widget.post;
    }
  }

  Future<void> _toggleLike() async {
    final liked = _post.likedByMe;
    setState(() {
      _post = _post.copyWith(
        likedByMe: !liked,
        likesCount: _post.likesCount + (liked ? -1 : 1),
      );
    });
    if (!SupabaseConfig.isConfigured) {
      ref.read(demoStoreProvider.notifier).toggleLike(_post.id);
      ref.invalidate(feedProvider);
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      await ref.read(postRepositoryProvider).toggleLike(_post.id, user.id, liked);
      widget.onChanged?.call();
    } catch (_) {
      setState(() {
        _post = _post.copyWith(
          likedByMe: liked,
          likesCount: _post.likesCount + (liked ? 1 : -1),
        );
      });
    }
  }

  Future<void> _toggleSave() async {
    final saved = _post.savedByMe;
    setState(() => _post = _post.copyWith(savedByMe: !saved));
    if (!SupabaseConfig.isConfigured) {
      ref.read(demoStoreProvider.notifier).toggleSave(_post.id);
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      await ref.read(postRepositoryProvider).toggleSave(_post.id, user.id, saved);
    } catch (_) {
      setState(() => _post = _post.copyWith(savedByMe: saved));
    }
  }

  @override
  Widget build(BuildContext context) {
    final author = _post.author;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 10),
          child: Row(
            children: [
              UserAvatar(
                url: author?.avatarUrl,
                size: 38,
                showRing: true,
                onTap: () => context.push('/profile/${_post.userId}'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => context.push('/profile/${_post.userId}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        author?.username ?? 'user',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      if (author?.fullName != null)
                        Text(
                          author!.fullName!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.more_horiz_rounded),
              ),
            ],
          ),
        ),
        AspectRatio(
          aspectRatio: 1,
          child: PageView.builder(
            itemCount: _post.mediaUrls.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              final url = _post.mediaUrls[i];
              if (_post.isVideo) {
                return NetworkVideoPlayer(url: url, showControls: true);
              }
              return NetworkImageView(url: url);
            },
          ),
        ),
        if (_post.mediaUrls.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _post.mediaUrls.length,
                (i) => Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _page ? AppColors.accent : AppColors.border,
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
          child: Row(
            children: [
              IconButton(
                onPressed: _toggleLike,
                icon: Icon(
                  _post.likedByMe ? Icons.favorite : Icons.favorite_border,
                  color: _post.likedByMe ? AppColors.like : AppColors.dark,
                ),
              ),
              IconButton(
                onPressed: () => showCommentsSheet(context, ref, _post.id),
                icon: const Icon(Icons.mode_comment_outlined),
              ),
              IconButton(
                onPressed: () {
                  Share.share(
                    _post.caption?.isNotEmpty == true
                        ? _post.caption!
                        : 'Check out this post on Insta',
                  );
                },
                icon: const Icon(Icons.send_outlined),
              ),
              const Spacer(),
              IconButton(
                onPressed: _toggleSave,
                icon: Icon(
                  _post.savedByMe ? Icons.bookmark : Icons.bookmark_border,
                ),
              ),
            ],
          ),
        ),
        if (_post.likesCount > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              '${_post.likesCount} likes',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        if (_post.caption != null && _post.caption!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                children: [
                  TextSpan(
                    text: '${author?.username ?? 'user'} ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: _post.caption),
                ],
              ),
            ),
          ),
        if (_post.commentsCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
            child: GestureDetector(
              onTap: () => showCommentsSheet(context, ref, _post.id),
              child: Text(
                'View all ${_post.commentsCount} comments',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
          child: Text(
            formatRelative(_post.createdAt).toUpperCase(),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
  }
}
