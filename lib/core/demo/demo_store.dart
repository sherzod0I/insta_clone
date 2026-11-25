import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/message.dart';
import '../../data/models/post.dart';
import '../../data/models/profile.dart';
import '../../data/models/story.dart';
import 'demo_data.dart';
import 'demo_session.dart';

class DemoStoreState {
  const DemoStoreState({
    required this.posts,
    required this.comments,
    required this.followingIds,
    required this.conversations,
    required this.messages,
    required this.storyGroups,
    required this.storyReplies,
  });

  final List<Post> posts;
  final Map<String, List<Comment>> comments;
  final Set<String> followingIds;
  final List<Conversation> conversations;
  final Map<String, List<ChatMessage>> messages;
  final List<StoryGroup> storyGroups;
  final Map<String, List<StoryReply>> storyReplies;

  DemoStoreState copyWith({
    List<Post>? posts,
    Map<String, List<Comment>>? comments,
    Set<String>? followingIds,
    List<Conversation>? conversations,
    Map<String, List<ChatMessage>>? messages,
    List<StoryGroup>? storyGroups,
    Map<String, List<StoryReply>>? storyReplies,
  }) {
    return DemoStoreState(
      posts: posts ?? this.posts,
      comments: comments ?? this.comments,
      followingIds: followingIds ?? this.followingIds,
      conversations: conversations ?? this.conversations,
      messages: messages ?? this.messages,
      storyGroups: storyGroups ?? this.storyGroups,
      storyReplies: storyReplies ?? this.storyReplies,
    );
  }
}

class DemoStoreNotifier extends StateNotifier<DemoStoreState> {
  DemoStoreNotifier()
      : super(DemoStoreState(
          posts: List<Post>.from(DemoData.posts),
          comments: {
            'p1': [
              Comment(
                id: 'c1',
                postId: 'p1',
                userId: 'u-noah',
                content: 'This light is unreal 🔥',
                createdAt: DateTime.now().subtract(const Duration(hours: 1)),
                author: DemoData.profileById('u-noah'),
              ),
            ],
            'p2': [
              Comment(
                id: 'c2',
                postId: 'p2',
                userId: 'u-luna',
                content: 'Love the setup',
                createdAt: DateTime.now().subtract(const Duration(hours: 3)),
                author: DemoData.profileById('u-luna'),
              ),
            ],
          },
          followingIds: {},
          conversations: [
            Conversation(
              id: 'conv-maya',
              user1Id: DemoSession.demoProfile.id,
              user2Id: 'u-maya',
              lastMessage: 'Loved your Lisbon shot ✨',
              lastMessageAt: DateTime.now().subtract(const Duration(hours: 2)),
              createdAt: DateTime.now().subtract(const Duration(days: 3)),
              otherUser: DemoData.profileById('u-maya'),
            ),
          ],
          messages: {
            'conv-maya': [
              ChatMessage(
                id: 'm1',
                conversationId: 'conv-maya',
                senderId: 'u-maya',
                content: 'Hey! Thanks for liking the post',
                createdAt: DateTime.now().subtract(const Duration(hours: 3)),
              ),
              ChatMessage(
                id: 'm2',
                conversationId: 'conv-maya',
                senderId: DemoSession.demoProfile.id,
                content: 'Loved your Lisbon shot ✨',
                createdAt: DateTime.now().subtract(const Duration(hours: 2)),
              ),
            ],
          },
          storyGroups: List<StoryGroup>.from(DemoData.stories),
          storyReplies: {},
        ));

  final _uuid = const Uuid();

  List<Comment> commentsFor(String postId) =>
      List<Comment>.from(state.comments[postId] ?? const []);

  bool isFollowing(String userId) => state.followingIds.contains(userId);

  void toggleFollow(String userId) {
    final next = Set<String>.from(state.followingIds);
    if (next.contains(userId)) {
      next.remove(userId);
    } else {
      next.add(userId);
    }
    state = state.copyWith(followingIds: next);
  }

  void addStory({
    required Profile author,
    required String mediaUrl,
    required String mediaType,
  }) {
    final story = Story(
      id: _uuid.v4(),
      userId: author.id,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      author: author,
    );

    final groups = List<StoryGroup>.from(state.storyGroups);
    final idx = groups.indexWhere((g) => g.user.id == author.id);
    if (idx >= 0) {
      groups[idx] = groups[idx].copyWith(
        stories: [...groups[idx].stories, story],
        user: author,
      );
    } else {
      groups.insert(0, StoryGroup(user: author, stories: [story]));
    }
    state = state.copyWith(storyGroups: groups);
  }

  void toggleStoryLike(String storyId) {
    final groups = state.storyGroups.map((g) {
      return g.copyWith(
        stories: g.stories.map((s) {
          if (s.id != storyId) return s;
          final liked = s.likedByMe;
          return s.copyWith(
            likedByMe: !liked,
            likesCount: s.likesCount + (liked ? -1 : 1),
          );
        }).toList(),
      );
    }).toList();
    state = state.copyWith(storyGroups: groups);
  }

  StoryReply replyToStory({
    required Story story,
    required Profile author,
    required String content,
  }) {
    final reply = StoryReply(
      id: _uuid.v4(),
      storyId: story.id,
      userId: author.id,
      content: content.trim(),
      createdAt: DateTime.now(),
      author: author,
    );
    final map = Map<String, List<StoryReply>>.from(state.storyReplies);
    map[story.id] = [...(map[story.id] ?? const []), reply];
    state = state.copyWith(storyReplies: map);

    // Also drop into DM with story owner
    if (story.userId != author.id) {
      final other = story.author ?? DemoData.profileById(story.userId);
      final convId = getOrCreateConversation(other);
      sendMessage(
        conversationId: convId,
        senderId: author.id,
        content: '↩️ Story reply: ${content.trim()}',
      );
    }
    return reply;
  }

  String getOrCreateConversation(Profile other) {
    final existing = state.conversations.where(
      (c) =>
          c.user1Id == other.id ||
          c.user2Id == other.id ||
          c.otherUser?.id == other.id,
    );
    if (existing.isNotEmpty) return existing.first.id;

    final id = 'conv-${other.id}';
    final conv = Conversation(
      id: id,
      user1Id: DemoSession.demoProfile.id,
      user2Id: other.id,
      lastMessage: null,
      lastMessageAt: null,
      createdAt: DateTime.now(),
      otherUser: other,
    );
    state = state.copyWith(
      conversations: [conv, ...state.conversations],
      messages: {
        ...state.messages,
        id: <ChatMessage>[],
      },
    );
    return id;
  }

  List<ChatMessage> messagesFor(String conversationId) =>
      List<ChatMessage>.from(state.messages[conversationId] ?? const []);

  ChatMessage sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  }) {
    final msg = ChatMessage(
      id: _uuid.v4(),
      conversationId: conversationId,
      senderId: senderId,
      content: content.trim(),
      createdAt: DateTime.now(),
    );
    final list = messagesFor(conversationId)..add(msg);
    final messages = Map<String, List<ChatMessage>>.from(state.messages)
      ..[conversationId] = list;
    final conversations = state.conversations.map((c) {
      if (c.id != conversationId) return c;
      return Conversation(
        id: c.id,
        user1Id: c.user1Id,
        user2Id: c.user2Id,
        lastMessage: msg.content,
        lastMessageAt: msg.createdAt,
        createdAt: c.createdAt,
        otherUser: c.otherUser,
      );
    }).toList()
      ..sort((a, b) {
        final at = a.lastMessageAt ?? a.createdAt;
        final bt = b.lastMessageAt ?? b.createdAt;
        return bt.compareTo(at);
      });
    state = state.copyWith(conversations: conversations, messages: messages);
    return msg;
  }

  void addPost({
    required Profile author,
    required List<String> mediaUrls,
    required String mediaType,
    String? caption,
  }) {
    final post = Post(
      id: _uuid.v4(),
      userId: author.id,
      caption: caption,
      mediaUrls: mediaUrls,
      mediaType: mediaType,
      createdAt: DateTime.now(),
      author: author,
      likesCount: 0,
      commentsCount: 0,
    );
    state = state.copyWith(posts: [post, ...state.posts]);
  }

  Comment addComment({
    required String postId,
    required Profile author,
    required String content,
  }) {
    final comment = Comment(
      id: _uuid.v4(),
      postId: postId,
      userId: author.id,
      content: content.trim(),
      createdAt: DateTime.now(),
      author: author,
    );
    final existing = commentsFor(postId)..add(comment);
    final comments = Map<String, List<Comment>>.from(state.comments)
      ..[postId] = existing;
    final posts = state.posts
        .map(
          (p) => p.id == postId
              ? p.copyWith(commentsCount: p.commentsCount + 1)
              : p,
        )
        .toList();
    state = state.copyWith(posts: posts, comments: comments);
    return comment;
  }

  void toggleLike(String postId) {
    state = state.copyWith(
      posts: state.posts
          .map((p) {
            if (p.id != postId) return p;
            final liked = p.likedByMe;
            return p.copyWith(
              likedByMe: !liked,
              likesCount: p.likesCount + (liked ? -1 : 1),
            );
          })
          .toList(),
    );
  }

  void toggleSave(String postId) {
    state = state.copyWith(
      posts: state.posts
          .map((p) =>
              p.id == postId ? p.copyWith(savedByMe: !p.savedByMe) : p)
          .toList(),
    );
  }
}

final demoStoreProvider =
    StateNotifierProvider<DemoStoreNotifier, DemoStoreState>((ref) {
  return DemoStoreNotifier();
});
