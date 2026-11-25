import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/demo/demo_session.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/story.dart';
import '../../shared/widgets/network_media.dart';
import '../../shared/widgets/user_avatar.dart';
import '../home/home_page.dart';

class StoryViewerPage extends ConsumerStatefulWidget {
  const StoryViewerPage({super.key, required this.groupIndex});

  final int groupIndex;

  @override
  ConsumerState<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends ConsumerState<StoryViewerPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _progress;
  final _reply = TextEditingController();
  final _replyFocus = FocusNode();
  int _groupIndex = 0;
  int _storyIndex = 0;
  List<StoryGroup> _groups = [];
  bool _replying = false;
  bool _heartBurst = false;

  @override
  void initState() {
    super.initState();
    _groupIndex = widget.groupIndex;
    _progress = AnimationController(
      vsync: this,
      duration: AppConstants.storyDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_replying) _next();
      });
    _replyFocus.addListener(() {
      if (_replyFocus.hasFocus) {
        setState(() => _replying = true);
        _progress.stop();
      }
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    _reply.dispose();
    _replyFocus.dispose();
    super.dispose();
  }

  void _start() {
    if (_replying) return;
    _progress
      ..reset()
      ..forward();
  }

  void _next() {
    if (_groups.isEmpty) return;
    final stories = _groups[_groupIndex].stories;
    if (_storyIndex < stories.length - 1) {
      setState(() => _storyIndex++);
      _start();
    } else if (_groupIndex < _groups.length - 1) {
      setState(() {
        _groupIndex++;
        _storyIndex = 0;
      });
      _start();
    } else {
      context.pop();
    }
  }

  void _prev() {
    if (_storyIndex > 0) {
      setState(() => _storyIndex--);
      _start();
    } else if (_groupIndex > 0) {
      setState(() {
        _groupIndex--;
        _storyIndex = _groups[_groupIndex].stories.length - 1;
      });
      _start();
    } else {
      _start();
    }
  }

  void _like(Story story) {
    ref.read(demoStoreProvider.notifier).toggleStoryLike(story.id);
    setState(() {
      _heartBurst = true;
      // refresh groups from store
      _groups = ref.read(demoStoreProvider).storyGroups;
    });
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _heartBurst = false);
    });
  }

  void _sendReply(Story story) {
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    final me = ref.read(demoSessionProvider).profile;
    ref.read(demoStoreProvider.notifier).replyToStory(
          story: story,
          author: me,
          content: text,
        );
    _reply.clear();
    setState(() => _replying = false);
    _replyFocus.unfocus();
    _progress.forward();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reply sent to ${story.author?.username ?? 'user'}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(storiesProvider);
    // Keep store in sync for likes
    final storeGroups = ref.watch(demoStoreProvider).storyGroups;

    return async.when(
      loading: () => const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text('$e', style: const TextStyle(color: Colors.white)),
        ),
      ),
      data: (groups) {
        _groups = storeGroups.isNotEmpty ? storeGroups : groups;
        if (_groups.isEmpty) {
          return Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: TextButton(
                onPressed: () => context.pop(),
                child: const Text(
                  'No stories',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          );
        }
        if (_groupIndex >= _groups.length) _groupIndex = 0;
        final group = _groups[_groupIndex];
        if (_storyIndex >= group.stories.length) _storyIndex = 0;
        final story = group.stories[_storyIndex];

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_progress.isAnimating && !_replying) _start();
        });

        final bottomInset = MediaQuery.of(context).viewInsets.bottom;

        return Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: true,
          body: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                onTapDown: (d) {
                  if (_replying) {
                    _replyFocus.unfocus();
                    setState(() => _replying = false);
                    _progress.forward();
                    return;
                  }
                  final w = MediaQuery.of(context).size.width;
                  if (d.localPosition.dx < w / 3) {
                    _prev();
                  } else if (d.localPosition.dx > w * 2 / 3) {
                    _next();
                  } else {
                    // center tap = like
                    _like(story);
                  }
                },
                onLongPressStart: (_) => _progress.stop(),
                onLongPressEnd: (_) {
                  if (!_replying) _progress.forward();
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (story.isVideo)
                      NetworkVideoPlayer(url: story.mediaUrl)
                    else
                      NetworkImageView(url: story.mediaUrl),
                    // gradient overlays
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [Colors.black54, Colors.transparent],
                        ),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.center,
                          colors: [Colors.black54, Colors.transparent],
                        ),
                      ),
                    ),
                    if (_heartBurst)
                      const Center(
                        child: Icon(
                          Icons.favorite,
                          color: AppColors.like,
                          size: 96,
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: Row(
                        children: List.generate(group.stories.length, (i) {
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              child: AnimatedBuilder(
                                animation: _progress,
                                builder: (_, __) {
                                  double value = 0;
                                  if (i < _storyIndex) value = 1;
                                  if (i == _storyIndex) {
                                    value = _progress.value;
                                  }
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: value,
                                      backgroundColor: Colors.white24,
                                      color: Colors.white,
                                      minHeight: 2.5,
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 4, 0),
                      child: Row(
                        children: [
                          UserAvatar(url: group.user.avatarUrl, size: 34),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              group.user.username,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => context.pop(),
                            icon: const Icon(Icons.close, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: EdgeInsets.fromLTRB(12, 0, 12, 8 + bottomInset),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _reply,
                              focusNode: _replyFocus,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: 'Send message...',
                                hintStyle:
                                    const TextStyle(color: Colors.white60),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.12),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28),
                                  borderSide:
                                      const BorderSide(color: Colors.white38),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28),
                                  borderSide:
                                      const BorderSide(color: Colors.white38),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28),
                                  borderSide:
                                      const BorderSide(color: Colors.white),
                                ),
                              ),
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendReply(story),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () => _like(story),
                            icon: Icon(
                              story.likedByMe
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: story.likedByMe
                                  ? AppColors.like
                                  : Colors.white,
                              size: 30,
                            ),
                          ),
                          IconButton(
                            onPressed: () => _sendReply(story),
                            icon: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (story.likesCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          '${story.likesCount} likes',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
