import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/reel.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/reel_repository.dart';
import '../../data/repositories/storage_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/network_media.dart';
import '../../shared/widgets/user_avatar.dart';

final reelsProvider = FutureProvider.autoDispose<List<Reel>>((ref) async {
  if (!SupabaseConfig.isConfigured) return [];
  final user = ref.watch(currentUserProvider);
  return ref.watch(reelRepositoryProvider).getReels(viewerId: user?.id);
});

class ReelsPage extends ConsumerStatefulWidget {
  const ReelsPage({super.key});

  @override
  ConsumerState<ReelsPage> createState() => _ReelsPageState();
}

class _ReelsPageState extends ConsumerState<ReelsPage> {
  final _pageController = PageController();
  int _current = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _uploadReel() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final x = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (x == null) return;
    final captionController = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Reel'),
        content: TextField(
          controller: captionController,
          decoration: const InputDecoration(hintText: 'Caption (optional)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Upload')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      final url = await ref.read(storageRepositoryProvider).uploadReel(
            File(x.path),
            user.id,
          );
      await ref.read(reelRepositoryProvider).createReel(
            userId: user.id,
            videoUrl: url,
            caption: captionController.text.trim().isEmpty
                ? null
                : captionController.text.trim(),
          );
      ref.invalidate(reelsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reel uploaded')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(reelsProvider);
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Reels'),
        actions: [
          IconButton(
            onPressed: _uploadReel,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => Center(
          child: Text('$e', style: const TextStyle(color: Colors.white)),
        ),
        data: (reels) {
          if (reels.isEmpty) {
            return EmptyState(
              icon: Icons.video_collection_outlined,
              title: 'No reels yet',
              subtitle: 'Upload the first reel with +',
              action: ElevatedButton(
                onPressed: _uploadReel,
                child: const Text('Upload reel'),
              ),
            );
          }
          return PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: reels.length,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (_, i) => _ReelItem(
              reel: reels[i],
              active: i == _current,
              onChanged: () => ref.invalidate(reelsProvider),
            ),
          );
        },
      ),
    );
  }
}

class _ReelItem extends ConsumerStatefulWidget {
  const _ReelItem({
    required this.reel,
    required this.active,
    required this.onChanged,
  });

  final Reel reel;
  final bool active;
  final VoidCallback onChanged;

  @override
  ConsumerState<_ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends ConsumerState<_ReelItem> {
  late Reel _reel;

  @override
  void initState() {
    super.initState();
    _reel = widget.reel;
  }

  Future<void> _like() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final liked = _reel.likedByMe;
    setState(() {
      _reel = _reel.copyWith(
        likedByMe: !liked,
        likesCount: _reel.likesCount + (liked ? -1 : 1),
      );
    });
    await ref.read(reelRepositoryProvider).toggleLike(_reel.id, user.id, liked);
  }

  Future<void> _follow() async {
    final user = ref.read(currentUserProvider);
    if (_reel.userId == 'demo-user-1') return;
    final following = _reel.isFollowing;
    setState(() => _reel = _reel.copyWith(isFollowing: !following));
    if (!SupabaseConfig.isConfigured || user == null) {
      ref.read(demoStoreProvider.notifier).toggleFollow(_reel.userId);
      return;
    }
    final repo = ref.read(profileRepositoryProvider);
    if (following) {
      await repo.unfollow(user.id, _reel.userId);
    } else {
      await repo.follow(user.id, _reel.userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.active)
          NetworkVideoPlayer(url: _reel.videoUrl)
        else
          const ColoredBox(color: Colors.black),
        Positioned(
          left: 12,
          right: 70,
          bottom: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(
                    url: _reel.author?.avatarUrl,
                    size: 36,
                    onTap: () => context.push('/profile/${_reel.userId}'),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _reel.author?.username ?? 'user',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (!_reel.isFollowing)
                    OutlinedButton(
                      onPressed: _follow,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white),
                        minimumSize: const Size(0, 30),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('Follow'),
                    ),
                ],
              ),
              if (_reel.caption != null) ...[
                const SizedBox(height: 8),
                Text(
                  _reel.caption!,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        Positioned(
          right: 10,
          bottom: 40,
          child: Column(
            children: [
              IconButton(
                onPressed: _like,
                icon: Icon(
                  _reel.likedByMe ? Icons.favorite : Icons.favorite_border,
                  color: _reel.likedByMe ? AppColors.like : Colors.white,
                  size: 32,
                ),
              ),
              Text(
                '${_reel.likesCount}',
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              const Icon(Icons.mode_comment_outlined, color: Colors.white, size: 30),
              Text(
                '${_reel.commentsCount}',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
