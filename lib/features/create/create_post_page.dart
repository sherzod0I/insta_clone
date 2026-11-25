import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_session.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../../data/repositories/storage_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/network_media.dart';
import '../home/home_page.dart';
import '../profile/profile_page.dart';

class CreatePostPage extends ConsumerStatefulWidget {
  const CreatePostPage({super.key});

  @override
  ConsumerState<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends ConsumerState<CreatePostPage> {
  final _caption = TextEditingController();
  final _picker = ImagePicker();

  /// Local file paths or https URLs
  final List<String> _media = [];
  String _mediaType = 'image';
  bool _publishing = false;
  String? _pickError;

  static const _samplePhotos = [
    'https://picsum.photos/id/1036/1080/1080',
    'https://picsum.photos/id/1039/1080/1080',
    'https://picsum.photos/id/1043/1080/1080',
    'https://picsum.photos/id/1044/1080/1080',
  ];

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickFromGallery() async {
    setState(() => _pickError = null);
    try {
      final files = await _picker.pickMultiImage(imageQuality: 85);
      if (files.isEmpty) {
        setState(() {
          _pickError =
              'No photo selected. On emulator use “Sample photo” if gallery is empty.';
        });
        return;
      }
      setState(() {
        _media
          ..clear()
          ..addAll(files.map((x) => x.path));
        _mediaType = 'image';
      });
    } catch (e) {
      setState(() => _pickError = 'Gallery error: $e');
      _showMessage('Could not open gallery. Try Sample photo.');
    }
  }

  Future<void> _pickFromCamera() async {
    setState(() => _pickError = null);
    try {
      final x = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (x == null) return;
      setState(() {
        _media
          ..clear()
          ..add(x.path);
        _mediaType = 'image';
      });
    } catch (e) {
      setState(() => _pickError = 'Camera error: $e');
      _showMessage('Camera unavailable. Try Sample photo.');
    }
  }

  Future<void> _pickVideo() async {
    setState(() => _pickError = null);
    try {
      final x = await _picker.pickVideo(source: ImageSource.gallery);
      if (x == null) {
        setState(() {
          _pickError = 'No video selected. Emulator gallery may be empty.';
        });
        return;
      }
      setState(() {
        _media
          ..clear()
          ..add(x.path);
        _mediaType = 'video';
      });
    } catch (e) {
      setState(() => _pickError = 'Video error: $e');
      _showMessage('Could not pick video.');
    }
  }

  void _addSamplePhoto() {
    final next = _samplePhotos[_media.length % _samplePhotos.length];
    setState(() {
      _pickError = null;
      _mediaType = 'image';
      if (!_media.contains(next)) {
        _media.add(next);
      } else {
        _media
          ..clear()
          ..add(next);
      }
    });
    _showMessage('Sample photo added');
  }

  Future<void> _publish() async {
    if (_media.isEmpty) {
      _showMessage('Add a photo first (Sample photo works without gallery)');
      return;
    }

    setState(() => _publishing = true);
    try {
      final supabaseUser = ref.read(currentUserProvider);
      final caption =
          _caption.text.trim().isEmpty ? null : _caption.text.trim();

      // Demo mode
      if (!SupabaseConfig.isConfigured || supabaseUser == null) {
        final author = ref.read(demoSessionProvider).profile;
        ref.read(demoStoreProvider.notifier).addPost(
              author: author,
              mediaUrls: List<String>.from(_media),
              mediaType: _mediaType,
              caption: caption,
            );
        ref.invalidate(feedProvider);
        ref.invalidate(userPostsProvider(null));
        if (!mounted) return;
        _showMessage('Post published');
        setState(() {
          _media.clear();
          _caption.clear();
        });
        context.go('/home');
        return;
      }

      // Supabase mode — upload only local files
      final storage = ref.read(storageRepositoryProvider);
      final urls = <String>[];
      for (final item in _media) {
        if (item.startsWith('http')) {
          urls.add(item);
        } else {
          urls.add(await storage.uploadFile(
            bucket: 'posts',
            file: File(item),
            userId: supabaseUser.id,
          ));
        }
      }

      await ref.read(postRepositoryProvider).createPost(
            userId: supabaseUser.id,
            mediaUrls: urls,
            mediaType: _mediaType,
            caption: caption,
          );
      ref.invalidate(feedProvider);
      if (!mounted) return;
      _showMessage('Post published');
      setState(() {
        _media.clear();
        _caption.clear();
      });
      context.go('/home');
    } catch (e) {
      _showMessage('Publish failed: $e');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Widget _preview() {
    if (_media.isEmpty) {
      return Container(
        height: 280,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No media yet.\nTap Sample photo if gallery is empty.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
          ),
        ),
      );
    }

    if (_mediaType == 'video') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 280,
          child: NetworkVideoPlayer(url: _media.first, showControls: true),
        ),
      );
    }

    return SizedBox(
      height: 280,
      child: PageView(
        children: _media
            .map(
              (url) => ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: NetworkImageView(url: url),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New post'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _publishing ? null : _publish,
              child: Text(
                'Share',
                style: TextStyle(
                  color: _media.isEmpty ? AppColors.textSecondary : AppColors.accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _publishing
          ? const LoadingView(message: 'Publishing...')
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _preview(),
                if (_pickError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _pickError!,
                    style: const TextStyle(color: AppColors.like, fontSize: 13),
                  ),
                ],
                if (_media.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${_media.length} item(s) ready · $_mediaType',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _addSamplePhoto,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Sample photo (works now)'),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickFromGallery,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickFromCamera,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Camera'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _pickVideo,
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Video from gallery'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _caption,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Write a caption...',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _publishing ? null : _publish,
                    child: const Text('Share post'),
                  ),
                ),
              ],
            ),
    );
  }
}
