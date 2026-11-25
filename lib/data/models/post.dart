import 'profile.dart';

class Post {
  final String id;
  final String userId;
  final String? caption;
  final List<String> mediaUrls;
  final String mediaType;
  final DateTime createdAt;
  final Profile? author;
  final int likesCount;
  final int commentsCount;
  final bool likedByMe;
  final bool savedByMe;

  const Post({
    required this.id,
    required this.userId,
    this.caption,
    required this.mediaUrls,
    this.mediaType = 'image',
    required this.createdAt,
    this.author,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.likedByMe = false,
    this.savedByMe = false,
  });

  bool get isVideo => mediaType == 'video';

  factory Post.fromJson(Map<String, dynamic> json) {
    Profile? author;
    final profiles = json['profiles'];
    if (profiles is Map<String, dynamic>) {
      author = Profile.fromJson(profiles);
    }

    final media = json['media_urls'];
    List<String> urls = [];
    if (media is List) {
      urls = media.map((e) => e.toString()).toList();
    }

    return Post(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      caption: json['caption'] as String?,
      mediaUrls: urls,
      mediaType: json['media_type'] as String? ?? 'image',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      author: author,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: (json['comments_count'] as num?)?.toInt() ?? 0,
      likedByMe: json['liked_by_me'] as bool? ?? false,
      savedByMe: json['saved_by_me'] as bool? ?? false,
    );
  }

  Post copyWith({
    int? likesCount,
    int? commentsCount,
    bool? likedByMe,
    bool? savedByMe,
    Profile? author,
  }) {
    return Post(
      id: id,
      userId: userId,
      caption: caption,
      mediaUrls: mediaUrls,
      mediaType: mediaType,
      createdAt: createdAt,
      author: author ?? this.author,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      likedByMe: likedByMe ?? this.likedByMe,
      savedByMe: savedByMe ?? this.savedByMe,
    );
  }
}

class Comment {
  final String id;
  final String postId;
  final String userId;
  final String content;
  final DateTime createdAt;
  final Profile? author;

  const Comment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.content,
    required this.createdAt,
    this.author,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    Profile? author;
    final profiles = json['profiles'];
    if (profiles is Map<String, dynamic>) {
      author = Profile.fromJson(profiles);
    }
    return Comment(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      userId: json['user_id'] as String,
      content: json['content'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      author: author,
    );
  }
}
