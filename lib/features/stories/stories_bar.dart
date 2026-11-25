import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/demo/demo_session.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/story.dart';
import '../../data/repositories/auth_repository.dart';
import '../../shared/widgets/user_avatar.dart';

class StoriesBar extends ConsumerWidget {
  const StoriesBar({super.key, required this.groups});

  final List<StoryGroup> groups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supabaseMe = ref.watch(currentProfileProvider).valueOrNull;
    final demoMe = ref.watch(demoSessionProvider).profile;
    final me = supabaseMe ?? demoMe;
    final myId = me.id;

    // Build visible list: Your story first, then others
    final others = groups.where((g) => g.user.id != myId).toList();
    final own = groups.where((g) => g.user.id == myId).toList();
    final hasOwn = own.isNotEmpty;

    return Container(
      height: 118,
      padding: const EdgeInsets.only(top: 6),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        itemCount: 1 + others.length,
        itemBuilder: (_, i) {
          if (i == 0) {
            return _StoryBubble(
              label: hasOwn ? 'Your story' : 'Add story',
              url: hasOwn
                  ? (own.first.stories.last.mediaUrl.startsWith('http')
                      ? me.avatarUrl
                      : me.avatarUrl)
                  : me.avatarUrl,
              showRing: hasOwn,
              showAdd: true,
              onTap: () {
                if (hasOwn) {
                  final idx = groups.indexWhere((g) => g.user.id == myId);
                  context.push('/story/${idx < 0 ? 0 : idx}');
                } else {
                  context.push('/add-story');
                }
              },
              onAdd: () => context.push('/add-story'),
            );
          }
          final group = others[i - 1];
          // Map to actual index in full groups list
          final realIndex = groups.indexWhere((g) => g.user.id == group.user.id);
          return _StoryBubble(
            label: group.user.username,
            url: group.user.avatarUrl,
            showRing: true,
            onTap: () => context.push('/story/${realIndex < 0 ? 0 : realIndex}'),
          );
        },
      ),
    );
  }
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble({
    required this.label,
    this.url,
    this.showRing = false,
    this.showAdd = false,
    required this.onTap,
    this.onAdd,
  });

  final String label;
  final String? url;
  final bool showRing;
  final bool showAdd;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: onTap,
                  child: UserAvatar(url: url, size: 68, showRing: showRing),
                ),
                if (showAdd)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: GestureDetector(
                      onTap: onAdd ?? onTap,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
