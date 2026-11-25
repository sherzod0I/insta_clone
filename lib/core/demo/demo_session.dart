import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/profile.dart';

const _kDemoLoggedIn = 'demo_logged_in';
const _kDemoUsername = 'demo_username';
const _kDemoFullName = 'demo_full_name';
const _kDemoBio = 'demo_bio';
const _kDemoAvatar = 'demo_avatar';

class DemoSession {
  const DemoSession({
    required this.isLoggedIn,
    required this.profile,
  });

  final bool isLoggedIn;
  final Profile profile;

  static final demoProfile = Profile(
    id: 'demo-user-1',
    username: 'you',
    fullName: 'Demo User',
    bio: 'Living the moment ✨',
    avatarUrl: 'https://i.pravatar.cc/150?img=12',
    createdAt: DateTime.now().subtract(const Duration(days: 120)),
    postsCount: 1,
    followersCount: 248,
    followingCount: 186,
  );
}

class DemoSessionNotifier extends StateNotifier<DemoSession> {
  DemoSessionNotifier()
      : super(DemoSession(isLoggedIn: false, profile: DemoSession.demoProfile)) {
    _restore();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool(_kDemoLoggedIn) ?? false;
    if (!loggedIn) return;
    state = DemoSession(
      isLoggedIn: true,
      profile: _profileFromPrefs(prefs),
    );
  }

  Profile _profileFromPrefs(SharedPreferences prefs) {
    return DemoSession.demoProfile.copyWith(
      username: prefs.getString(_kDemoUsername) ?? DemoSession.demoProfile.username,
      fullName: prefs.getString(_kDemoFullName) ?? DemoSession.demoProfile.fullName,
      bio: prefs.getString(_kDemoBio) ?? DemoSession.demoProfile.bio,
      avatarUrl: prefs.getString(_kDemoAvatar) ?? DemoSession.demoProfile.avatarUrl,
    );
  }

  Future<void> login({String? username}) async {
    final prefs = await SharedPreferences.getInstance();
    final name = (username == null || username.trim().isEmpty)
        ? 'you'
        : username.trim().toLowerCase().replaceAll(' ', '_');
    await prefs.setBool(_kDemoLoggedIn, true);
    await prefs.setString(_kDemoUsername, name);
    state = DemoSession(
      isLoggedIn: true,
      profile: _profileFromPrefs(prefs).copyWith(username: name),
    );
  }

  Future<void> updateProfile({
    String? username,
    String? fullName,
    String? bio,
    String? avatarUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (username != null) {
      await prefs.setString(
        _kDemoUsername,
        username.trim().toLowerCase().replaceAll(' ', '_'),
      );
    }
    if (fullName != null) await prefs.setString(_kDemoFullName, fullName.trim());
    if (bio != null) await prefs.setString(_kDemoBio, bio.trim());
    if (avatarUrl != null) await prefs.setString(_kDemoAvatar, avatarUrl);
    state = DemoSession(
      isLoggedIn: true,
      profile: _profileFromPrefs(prefs).copyWith(
        postsCount: state.profile.postsCount,
        followersCount: state.profile.followersCount,
        followingCount: state.profile.followingCount,
      ),
    );
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDemoLoggedIn, false);
    state = DemoSession(
      isLoggedIn: false,
      profile: DemoSession.demoProfile,
    );
  }
}

final demoSessionProvider =
    StateNotifierProvider<DemoSessionNotifier, DemoSession>((ref) {
  return DemoSessionNotifier();
});
