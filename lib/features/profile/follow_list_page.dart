import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/profile.dart';
import '../../data/repositories/profile_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/user_avatar.dart';

class FollowListPage extends ConsumerStatefulWidget {
  const FollowListPage({
    super.key,
    required this.userId,
    required this.followers,
  });

  final String userId;
  final bool followers;

  @override
  ConsumerState<FollowListPage> createState() => _FollowListPageState();
}

class _FollowListPageState extends ConsumerState<FollowListPage> {
  List<Profile> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(profileRepositoryProvider);
      final list = widget.followers
          ? await repo.getFollowers(widget.userId)
          : await repo.getFollowing(widget.userId);
      if (mounted) setState(() {
        _users = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.followers ? 'Followers' : 'Following'),
      ),
      body: _loading
          ? const LoadingView()
          : _users.isEmpty
              ? EmptyState(
                  icon: Icons.people_outline,
                  title: widget.followers ? 'No followers yet' : 'Not following anyone',
                )
              : ListView.builder(
                  itemCount: _users.length,
                  itemBuilder: (_, i) {
                    final u = _users[i];
                    return ListTile(
                      leading: UserAvatar(url: u.avatarUrl),
                      title: Text(
                        u.username,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(u.fullName ?? ''),
                      onTap: () => context.push('/profile/${u.id}'),
                    );
                  },
                ),
    );
  }
}
