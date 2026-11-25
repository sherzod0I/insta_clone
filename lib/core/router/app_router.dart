import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/supabase_client_provider.dart';
import '../../features/auth/forgot_password_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/register_page.dart';
import '../../features/create/create_post_page.dart';
import '../../features/explore/explore_page.dart';
import '../../features/home/home_page.dart';
import '../../features/home/post_detail_page.dart';
import '../../features/messages/chat_page.dart';
import '../../features/messages/messages_page.dart';
import '../../features/notifications/notifications_page.dart';
import '../../features/profile/edit_profile_page.dart';
import '../../features/profile/follow_list_page.dart';
import '../../features/profile/profile_page.dart';
import '../../features/reels/reels_page.dart';
import '../../features/shell/main_shell.dart';
import '../../features/stories/add_story_page.dart';
import '../../features/stories/story_viewer_page.dart';
import '../config/supabase_config.dart';
import '../demo/demo_session.dart';

final _rootKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRefresh = _AuthRefresh(ref);
  ref.onDispose(authRefresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/login',
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final supabaseUser = ref.read(currentUserProvider) != null;
      final demoUser = ref.read(demoSessionProvider).isLoggedIn;
      final loggedIn = supabaseUser || demoUser;
      final loc = state.matchedLocation;
      final authRoute = loc == '/login' ||
          loc == '/register' ||
          loc == '/forgot-password';

      if (!loggedIn && !authRoute) return '/login';
      if (loggedIn && authRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, __) => const HomePage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/explore', builder: (_, __) => const ExplorePage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/create', builder: (_, __) => const CreatePostPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/reels', builder: (_, __) => const ReelsPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
          ]),
        ],
      ),
      GoRoute(
        path: '/profile/:userId',
        builder: (_, state) => ProfilePage(
          userId: state.pathParameters['userId'],
        ),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (_, __) => const EditProfilePage(),
      ),
      GoRoute(
        path: '/post/:postId',
        builder: (_, state) => PostDetailPage(
          postId: state.pathParameters['postId']!,
        ),
      ),
      GoRoute(
        path: '/story/:index',
        builder: (_, state) => StoryViewerPage(
          groupIndex: int.tryParse(state.pathParameters['index'] ?? '0') ?? 0,
        ),
      ),
      GoRoute(path: '/add-story', builder: (_, __) => const AddStoryPage()),
      GoRoute(path: '/messages', builder: (_, __) => const MessagesPage()),
      GoRoute(
        path: '/chat/:conversationId',
        builder: (_, state) => ChatPage(
          conversationId: state.pathParameters['conversationId']!,
          otherUserId: state.uri.queryParameters['other'],
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/followers/:userId',
        builder: (_, state) => FollowListPage(
          userId: state.pathParameters['userId']!,
          followers: true,
        ),
      ),
      GoRoute(
        path: '/following/:userId',
        builder: (_, state) => FollowListPage(
          userId: state.pathParameters['userId']!,
          followers: false,
        ),
      ),
    ],
  );
});

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(this.ref) {
    _subs = [
      ref.listen(authStateProvider, (_, __) => notifyListeners()),
      ref.listen(supabaseConfiguredProvider, (_, __) => notifyListeners()),
      ref.listen(demoSessionProvider, (_, __) => notifyListeners()),
    ];
  }

  final Ref ref;
  late final List<ProviderSubscription> _subs;

  @override
  void dispose() {
    for (final s in _subs) {
      s.close();
    }
    super.dispose();
  }
}
