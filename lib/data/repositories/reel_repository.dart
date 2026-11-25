import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/post.dart';
import '../models/reel.dart';
import 'supabase_client_provider.dart';

final reelRepositoryProvider = Provider<ReelRepository>((ref) {
  return ReelRepository(ref.watch(supabaseClientProvider));
});

class ReelRepository {
  ReelRepository(this._client);

  final SupabaseClient? _client;

  Future<List<Reel>> getReels({String? viewerId}) async {
    final client = requireClient(_client);
    final rows = await client
        .from('reels')
        .select('*, profiles(*)')
        .order('created_at', ascending: false)
        .limit(40);

    final reels = (rows as List)
        .map((e) => Reel.fromJson(e as Map<String, dynamic>))
        .toList();
    if (reels.isEmpty) return reels;

    final ids = reels.map((r) => r.id).toList();
    final likes = await client
        .from('reel_likes')
        .select('reel_id, user_id')
        .inFilter('reel_id', ids);
    final comments = await client
        .from('reel_comments')
        .select('reel_id')
        .inFilter('reel_id', ids);

    final likeCounts = <String, int>{};
    final myLikes = <String>{};
    for (final l in likes as List) {
      final map = l as Map;
      final id = map['reel_id'] as String;
      likeCounts[id] = (likeCounts[id] ?? 0) + 1;
      if (viewerId != null && map['user_id'] == viewerId) {
        myLikes.add(id);
      }
    }
    final commentCounts = <String, int>{};
    for (final c in comments as List) {
      final id = (c as Map)['reel_id'] as String;
      commentCounts[id] = (commentCounts[id] ?? 0) + 1;
    }

    Set<String> followingIds = {};
    if (viewerId != null) {
      final follows = await client
          .from('follows')
          .select('following_id')
          .eq('follower_id', viewerId);
      followingIds = (follows as List)
          .map((f) => (f as Map)['following_id'] as String)
          .toSet();
    }

    return reels
        .map(
          (r) => r.copyWith(
            likesCount: likeCounts[r.id] ?? 0,
            commentsCount: commentCounts[r.id] ?? 0,
            likedByMe: myLikes.contains(r.id),
            isFollowing: followingIds.contains(r.userId),
          ),
        )
        .toList();
  }

  Future<void> createReel({
    required String userId,
    required String videoUrl,
    String? caption,
    String? thumbnailUrl,
  }) async {
    final client = requireClient(_client);
    await client.from('reels').insert({
      'user_id': userId,
      'video_url': videoUrl,
      'caption': caption,
      'thumbnail_url': thumbnailUrl,
    });
  }

  Future<void> toggleLike(String reelId, String userId, bool liked) async {
    final client = requireClient(_client);
    if (liked) {
      await client
          .from('reel_likes')
          .delete()
          .eq('reel_id', reelId)
          .eq('user_id', userId);
    } else {
      await client.from('reel_likes').insert({
        'reel_id': reelId,
        'user_id': userId,
      });
    }
  }

  Future<List<Comment>> getComments(String reelId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('reel_comments')
        .select('*, profiles(*)')
        .eq('reel_id', reelId)
        .order('created_at', ascending: true);
    return (rows as List).map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      map['post_id'] = map['reel_id'];
      return Comment.fromJson(map);
    }).toList();
  }

  Future<Comment> addComment({
    required String reelId,
    required String userId,
    required String content,
  }) async {
    final client = requireClient(_client);
    final row = await client
        .from('reel_comments')
        .insert({
          'reel_id': reelId,
          'user_id': userId,
          'content': content.trim(),
        })
        .select('*, profiles(*)')
        .single();
    final map = Map<String, dynamic>.from(row);
    map['post_id'] = map['reel_id'];
    return Comment.fromJson(map);
  }
}
