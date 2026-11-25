import 'profile.dart';

class Story {
  final String id;
  final String userId;
  final String mediaUrl;
  final String mediaType;
  final DateTime createdAt;
  final DateTime expiresAt;
  final Profile? author;
  final int likesCount;
  final bool likedByMe;

  const Story({
    required this.id,
    required this.userId,
    required this.mediaUrl,
    this.mediaType = 'image',
    required this.createdAt,
    required this.expiresAt,
    this.author,
    this.likesCount = 0,
    this.likedByMe = false,
  });

  bool get isVideo => mediaType == 'video';
  bool get isExpired => expiresAt.isBefore(DateTime.now());

  factory Story.fromJson(Map<String, dynamic> json) {
    Profile? author;
    final profiles = json['profiles'];
    if (profiles is Map<String, dynamic>) {
      author = Profile.fromJson(profiles);
    }
    return Story(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      mediaUrl: json['media_url'] as String,
      mediaType: json['media_type'] as String? ?? 'image',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? '') ??
          DateTime.now().add(const Duration(hours: 24)),
      author: author,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      likedByMe: json['liked_by_me'] as bool? ?? false,
    );
  }

  Story copyWith({
    int? likesCount,
    bool? likedByMe,
    Profile? author,
  }) {
    return Story(
      id: id,
      userId: userId,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
      createdAt: createdAt,
      expiresAt: expiresAt,
      author: author ?? this.author,
      likesCount: likesCount ?? this.likesCount,
      likedByMe: likedByMe ?? this.likedByMe,
    );
  }
}

class StoryGroup {
  final Profile user;
  final List<Story> stories;

  const StoryGroup({required this.user, required this.stories});

  StoryGroup copyWith({Profile? user, List<Story>? stories}) {
    return StoryGroup(
      user: user ?? this.user,
      stories: stories ?? this.stories,
    );
  }
}

class StoryReply {
  final String id;
  final String storyId;
  final String userId;
  final String content;
  final DateTime createdAt;
  final Profile? author;

  const StoryReply({
    required this.id,
    required this.storyId,
    required this.userId,
    required this.content,
    required this.createdAt,
    this.author,
  });
}
