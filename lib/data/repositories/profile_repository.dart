import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import 'supabase_client_provider.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(supabaseClientProvider));
});

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient? _client;

  Future<Profile> getProfile(String userId, {String? viewerId}) async {
    final client = requireClient(_client);
    final row =
        await client.from('profiles').select().eq('id', userId).single();
    final profile = Profile.fromJson(row);

    final posts = await client
        .from('posts')
        .select('id')
        .eq('user_id', userId);
    final followers = await client
        .from('follows')
        .select('id')
        .eq('following_id', userId);
    final following = await client
        .from('follows')
        .select('id')
        .eq('follower_id', userId);

    bool isFollowing = false;
    if (viewerId != null && viewerId != userId) {
      final follow = await client
          .from('follows')
          .select('id')
          .eq('follower_id', viewerId)
          .eq('following_id', userId)
          .maybeSingle();
      isFollowing = follow != null;
    }

    return profile.copyWith(
      postsCount: (posts as List).length,
      followersCount: (followers as List).length,
      followingCount: (following as List).length,
      isFollowing: isFollowing,
    );
  }

  Future<void> updateProfile({
    required String userId,
    String? username,
    String? fullName,
    String? bio,
    String? avatarUrl,
  }) async {
    final client = requireClient(_client);
    final data = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (username != null) data['username'] = username.trim().toLowerCase();
    if (fullName != null) data['full_name'] = fullName.trim();
    if (bio != null) data['bio'] = bio.trim();
    if (avatarUrl != null) data['avatar_url'] = avatarUrl;
    await client.from('profiles').update(data).eq('id', userId);
  }

  Future<void> follow(String followerId, String followingId) async {
    final client = requireClient(_client);
    await client.from('follows').insert({
      'follower_id': followerId,
      'following_id': followingId,
    });
    await client.from('notifications').insert({
      'user_id': followingId,
      'actor_id': followerId,
      'type': 'follow',
    });
  }

  Future<void> unfollow(String followerId, String followingId) async {
    final client = requireClient(_client);
    await client
        .from('follows')
        .delete()
        .eq('follower_id', followerId)
        .eq('following_id', followingId);
  }

  Future<List<Profile>> getFollowers(String userId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('follows')
        .select('follower:profiles!follows_follower_id_fkey(*)')
        .eq('following_id', userId);
    return (rows as List)
        .map((r) {
          final map = r as Map<String, dynamic>;
          final follower = map['follower'];
          if (follower is Map<String, dynamic>) {
            return Profile.fromJson(follower);
          }
          return null;
        })
        .whereType<Profile>()
        .toList();
  }

  Future<List<Profile>> getFollowing(String userId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('follows')
        .select('following:profiles!follows_following_id_fkey(*)')
        .eq('follower_id', userId);
    return (rows as List)
        .map((r) {
          final map = r as Map<String, dynamic>;
          final following = map['following'];
          if (following is Map<String, dynamic>) {
            return Profile.fromJson(following);
          }
          return null;
        })
        .whereType<Profile>()
        .toList();
  }

  Future<List<Profile>> searchUsers(String query) async {
    final client = requireClient(_client);
    if (query.trim().isEmpty) return [];
    final q = '%${query.trim()}%';
    final rows = await client
        .from('profiles')
        .select()
        .or('username.ilike.$q,full_name.ilike.$q')
        .limit(30);
    return (rows as List)
        .map((e) => Profile.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
