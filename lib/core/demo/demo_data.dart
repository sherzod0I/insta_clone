import '../../data/models/post.dart';
import '../../data/models/profile.dart';
import '../../data/models/story.dart';
import 'demo_session.dart';

class DemoData {
  static final profiles = <Profile>[
    DemoSession.demoProfile,
    Profile(
      id: 'u-maya',
      username: 'maya.lens',
      fullName: 'Maya Chen',
      bio: 'Travel & film photography',
      avatarUrl: 'https://i.pravatar.cc/150?img=5',
      createdAt: DateTime.now().subtract(const Duration(days: 400)),
      postsCount: 42,
      followersCount: 1204,
      followingCount: 310,
    ),
    Profile(
      id: 'u-noah',
      username: 'noah.studio',
      fullName: 'Noah Reed',
      bio: 'Design · coffee · cities',
      avatarUrl: 'https://i.pravatar.cc/150?img=33',
      createdAt: DateTime.now().subtract(const Duration(days: 210)),
      postsCount: 18,
      followersCount: 890,
      followingCount: 220,
    ),
    Profile(
      id: 'u-luna',
      username: 'luna.waves',
      fullName: 'Luna Park',
      bio: 'Ocean mornings',
      avatarUrl: 'https://i.pravatar.cc/150?img=47',
      createdAt: DateTime.now().subtract(const Duration(days: 90)),
      postsCount: 27,
      followersCount: 2340,
      followingCount: 415,
    ),
  ];

  static Profile profileById(String id) =>
      profiles.firstWhere((p) => p.id == id, orElse: () => profiles.first);

  static List<Post> get posts => [
        Post(
          id: 'p1',
          userId: 'u-maya',
          caption: 'Golden hour in Lisbon. Soft light, quiet streets.',
          mediaUrls: const [
            'https://picsum.photos/id/1015/1080/1080',
          ],
          mediaType: 'image',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
          author: profileById('u-maya'),
          likesCount: 1284,
          commentsCount: 42,
          likedByMe: false,
          savedByMe: false,
        ),
        Post(
          id: 'p2',
          userId: 'u-noah',
          caption: 'New desk setup. Clean lines, warm wood, fewer distractions.',
          mediaUrls: const [
            'https://picsum.photos/id/180/1080/1080',
            'https://picsum.photos/id/201/1080/1080',
          ],
          mediaType: 'image',
          createdAt: DateTime.now().subtract(const Duration(hours: 8)),
          author: profileById('u-noah'),
          likesCount: 756,
          commentsCount: 19,
          likedByMe: true,
          savedByMe: true,
        ),
        Post(
          id: 'p3',
          userId: 'u-luna',
          caption: 'Morning swim. The water was colder than it looks.',
          mediaUrls: const [
            'https://picsum.photos/id/1016/1080/1080',
          ],
          mediaType: 'image',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          author: profileById('u-luna'),
          likesCount: 2103,
          commentsCount: 87,
          likedByMe: false,
          savedByMe: false,
        ),
        Post(
          id: 'p4',
          userId: 'demo-user-1',
          caption: 'Weekend walk. Found this quiet corner of the city.',
          mediaUrls: const [
            'https://picsum.photos/id/1018/1080/1080',
          ],
          mediaType: 'image',
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
          author: DemoSession.demoProfile,
          likesCount: 312,
          commentsCount: 14,
          likedByMe: false,
          savedByMe: false,
        ),
      ];

  static List<StoryGroup> get stories {
    final now = DateTime.now();
    return [
      StoryGroup(
        user: profileById('u-maya'),
        stories: [
          Story(
            id: 's1',
            userId: 'u-maya',
            mediaUrl: 'https://picsum.photos/id/1019/1080/1920',
            createdAt: now.subtract(const Duration(hours: 3)),
            expiresAt: now.add(const Duration(hours: 21)),
            author: profileById('u-maya'),
          ),
        ],
      ),
      StoryGroup(
        user: profileById('u-luna'),
        stories: [
          Story(
            id: 's2',
            userId: 'u-luna',
            mediaUrl: 'https://picsum.photos/id/1025/1080/1920',
            createdAt: now.subtract(const Duration(hours: 1)),
            expiresAt: now.add(const Duration(hours: 23)),
            author: profileById('u-luna'),
          ),
        ],
      ),
    ];
  }
}
