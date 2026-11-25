import 'profile.dart';

class Reel {
  final String id;
  final String userId;
  final String videoUrl;
  final String? thumbnailUrl;
  final String? caption;
  final DateTime createdAt;
  final Profile? author;
  final int likesCount;
  final int commentsCount;
  final bool likedByMe;
  final bool isFollowing;

  const Reel({
    required this.id,
    required this.userId,
    required this.videoUrl,
    this.thumbnailUrl,
    this.caption,
    required this.createdAt,
    this.author,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.likedByMe = false,
    this.isFollowing = false,
  });

  factory Reel.fromJson(Map<String, dynamic> json) {
    Profile? author;
    final profiles = json['profiles'];
    if (profiles is Map<String, dynamic>) {
      author = Profile.fromJson(profiles);
    }
    return Reel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      videoUrl: json['video_url'] as String,
      thumbnailUrl: json['thumbnail_url'] as String?,
      caption: json['caption'] as String?,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      author: author,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: (json['comments_count'] as num?)?.toInt() ?? 0,
      likedByMe: json['liked_by_me'] as bool? ?? false,
      isFollowing: json['is_following'] as bool? ?? false,
    );
  }

  Reel copyWith({
    int? likesCount,
    bool? likedByMe,
    bool? isFollowing,
    int? commentsCount,
  }) {
    return Reel(
      id: id,
      userId: userId,
      videoUrl: videoUrl,
      thumbnailUrl: thumbnailUrl,
      caption: caption,
      createdAt: createdAt,
      author: author,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      likedByMe: likedByMe ?? this.likedByMe,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }
}
