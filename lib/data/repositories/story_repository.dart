import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../models/story.dart';
import 'supabase_client_provider.dart';

final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  return StoryRepository(ref.watch(supabaseClientProvider));
});

class StoryRepository {
  StoryRepository(this._client);

  final SupabaseClient? _client;

  Future<List<StoryGroup>> getActiveStories(String viewerId) async {
    final client = requireClient(_client);
    final now = DateTime.now().toIso8601String();
    final rows = await client
        .from('stories')
        .select('*, profiles(*)')
        .gt('expires_at', now)
        .order('created_at', ascending: true);

    final stories = (rows as List)
        .map((e) => Story.fromJson(e as Map<String, dynamic>))
        .toList();

    final map = <String, List<Story>>{};
    final users = <String, Profile>{};
    for (final s in stories) {
      map.putIfAbsent(s.userId, () => []).add(s);
      if (s.author != null) users[s.userId] = s.author!;
    }

    final groups = <StoryGroup>[];
    // Own story first
    if (map.containsKey(viewerId) && users.containsKey(viewerId)) {
      groups.add(StoryGroup(user: users[viewerId]!, stories: map[viewerId]!));
    }
    for (final entry in map.entries) {
      if (entry.key == viewerId) continue;
      final user = users[entry.key];
      if (user != null) {
        groups.add(StoryGroup(user: user, stories: entry.value));
      }
    }
    return groups;
  }

  Future<void> createStory({
    required String userId,
    required String mediaUrl,
    required String mediaType,
  }) async {
    final client = requireClient(_client);
    await client.from('stories').insert({
      'user_id': userId,
      'media_url': mediaUrl,
      'media_type': mediaType,
      'expires_at':
          DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
    });
  }
}
