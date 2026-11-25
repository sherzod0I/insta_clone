import 'profile.dart';

class AppNotification {
  final String id;
  final String userId;
  final String actorId;
  final String type;
  final String? postId;
  final String? content;
  final bool isRead;
  final DateTime createdAt;
  final Profile? actor;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.actorId,
    required this.type,
    this.postId,
    this.content,
    this.isRead = false,
    required this.createdAt,
    this.actor,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    Profile? actor;
    final profiles = json['profiles'] ?? json['actor'];
    if (profiles is Map<String, dynamic>) {
      actor = Profile.fromJson(profiles);
    }
    return AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      actorId: json['actor_id'] as String,
      type: json['type'] as String? ?? 'like',
      postId: json['post_id'] as String?,
      content: json['content'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      actor: actor,
    );
  }

  String get message {
    final name = actor?.username ?? 'Someone';
    switch (type) {
      case 'follow':
        return '$name started following you';
      case 'like':
        return '$name liked your post';
      case 'comment':
        return '$name commented: ${content ?? ''}';
      case 'message':
        return '$name sent you a message';
      default:
        return '$name interacted with you';
    }
  }
}
