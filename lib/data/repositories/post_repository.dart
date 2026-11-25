import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/post.dart';
import 'supabase_client_provider.dart';

final postRepositoryProvider = Provider<PostRepository>((ref) {
  return PostRepository(ref.watch(supabaseClientProvider));
});

class PostRepository {
  PostRepository(this._client);

  final SupabaseClient? _client;

  Future<List<Post>> getFeed(String userId) async {
    final client = requireClient(_client);
    final following = await client
        .from('follows')
        .select('following_id')
        .eq('follower_id', userId);
    final ids = (following as List)
        .map((e) => (e as Map)['following_id'] as String)
        .toList()
      ..add(userId);

    final rows = await client
        .from('posts')
        .select('*, profiles(*)')
        .inFilter('user_id', ids)
        .order('created_at', ascending: false)
        .limit(50);

    return _enrichPosts(client, rows as List, userId);
  }

  Future<List<Post>> getExplorePosts({String? viewerId}) async {
    final client = requireClient(_client);
    final rows = await client
        .from('posts')
        .select('*, profiles(*)')
        .order('created_at', ascending: false)
        .limit(60);
    return _enrichPosts(client, rows as List, viewerId);
  }

  Future<List<Post>> getUserPosts(String userId, {String? viewerId}) async {
    final client = requireClient(_client);
    final rows = await client
        .from('posts')
        .select('*, profiles(*)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return _enrichPosts(client, rows as List, viewerId);
  }

  Future<Post> getPost(String postId, {String? viewerId}) async {
    final client = requireClient(_client);
    final row = await client
        .from('posts')
        .select('*, profiles(*)')
        .eq('id', postId)
        .single();
    final list = await _enrichPosts(client, [row], viewerId);
    return list.first;
  }

  Future<Post> createPost({
    required String userId,
    required List<String> mediaUrls,
    required String mediaType,
    String? caption,
  }) async {
    final client = requireClient(_client);
    final row = await client
        .from('posts')
        .insert({
          'user_id': userId,
          'media_urls': mediaUrls,
          'media_type': mediaType,
          'caption': caption,
        })
        .select('*, profiles(*)')
        .single();
    return Post.fromJson(row);
  }

  Future<void> toggleLike(String postId, String userId, bool currentlyLiked) async {
    final client = requireClient(_client);
    if (currentlyLiked) {
      await client
          .from('post_likes')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', userId);
    } else {
      await client.from('post_likes').insert({
        'post_id': postId,
        'user_id': userId,
      });
      final post = await client
          .from('posts')
          .select('user_id')
          .eq('id', postId)
          .single();
      final ownerId = post['user_id'] as String;
      if (ownerId != userId) {
        await client.from('notifications').insert({
          'user_id': ownerId,
          'actor_id': userId,
          'type': 'like',
          'post_id': postId,
        });
      }
    }
  }

  Future<void> toggleSave(String postId, String userId, bool currentlySaved) async {
    final client = requireClient(_client);
    if (currentlySaved) {
      await client
          .from('saved_posts')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', userId);
    } else {
      await client.from('saved_posts').insert({
        'post_id': postId,
        'user_id': userId,
      });
    }
  }

  Future<List<Comment>> getComments(String postId) async {
    final client = requireClient(_client);
    final rows = await client
        .from('comments')
        .select('*, profiles(*)')
        .eq('post_id', postId)
        .order('created_at', ascending: true);
    return (rows as List)
        .map((e) => Comment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Comment> addComment({
    required String postId,
    required String userId,
    required String content,
  }) async {
    final client = requireClient(_client);
    final row = await client
        .from('comments')
        .insert({
          'post_id': postId,
          'user_id': userId,
          'content': content.trim(),
        })
        .select('*, profiles(*)')
        .single();

    final post = await client
        .from('posts')
        .select('user_id')
        .eq('id', postId)
        .single();
    final ownerId = post['user_id'] as String;
    if (ownerId != userId) {
      await client.from('notifications').insert({
        'user_id': ownerId,
        'actor_id': userId,
        'type': 'comment',
        'post_id': postId,
        'content': content.trim(),
      });
    }
    return Comment.fromJson(row);
  }

  Future<List<Post>> searchPosts(String query) async {
    final client = requireClient(_client);
    if (query.trim().isEmpty) return [];
    final rows = await client
        .from('posts')
        .select('*, profiles(*)')
        .ilike('caption', '%${query.trim()}%')
        .order('created_at', ascending: false)
        .limit(40);
    return (rows as List)
        .map((e) => Post.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Post>> _enrichPosts(
    SupabaseClient client,
    List rows,
    String? viewerId,
  ) async {
    final posts = rows
        .map((e) => Post.fromJson(e as Map<String, dynamic>))
        .toList();
    if (posts.isEmpty) return posts;

    final ids = posts.map((p) => p.id).toList();
    final likes = await client
        .from('post_likes')
        .select('post_id, user_id')
        .inFilter('post_id', ids);
    final comments = await client
        .from('comments')
        .select('post_id')
        .inFilter('post_id', ids);

    Set<String> myLikes = {};
    Set<String> mySaves = {};
    if (viewerId != null) {
      myLikes = (likes as List)
          .where((l) => (l as Map)['user_id'] == viewerId)
          .map((l) => (l as Map)['post_id'] as String)
          .toSet();
      final saves = await client
          .from('saved_posts')
          .select('post_id')
          .eq('user_id', viewerId)
          .inFilter('post_id', ids);
      mySaves = (saves as List)
          .map((s) => (s as Map)['post_id'] as String)
          .toSet();
    }

    final likeCounts = <String, int>{};
    for (final l in likes as List) {
      final id = (l as Map)['post_id'] as String;
      likeCounts[id] = (likeCounts[id] ?? 0) + 1;
    }
    final commentCounts = <String, int>{};
    for (final c in comments as List) {
      final id = (c as Map)['post_id'] as String;
      commentCounts[id] = (commentCounts[id] ?? 0) + 1;
    }

    return posts
        .map(
          (p) => p.copyWith(
            likesCount: likeCounts[p.id] ?? 0,
            commentsCount: commentCounts[p.id] ?? 0,
            likedByMe: myLikes.contains(p.id),
            savedByMe: mySaves.contains(p.id),
          ),
        )
        .toList();
  }
}
