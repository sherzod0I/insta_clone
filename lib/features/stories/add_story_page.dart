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
import '../../data/repositories/storage_repository.dart';
import '../../data/repositories/story_repository.dart';
import '../../shared/widgets/network_media.dart';
import '../home/home_page.dart';

class AddStoryPage extends ConsumerStatefulWidget {
  const AddStoryPage({super.key});

  @override
  ConsumerState<AddStoryPage> createState() => _AddStoryPageState();
}

class _AddStoryPageState extends ConsumerState<AddStoryPage> {
  final _picker = ImagePicker();
  String? _mediaUrl;
  bool _isVideo = false;
  bool _uploading = false;

  static const _samples = [
    'https://picsum.photos/id/1015/1080/1920',
    'https://picsum.photos/id/1016/1080/1920',
    'https://picsum.photos/id/1025/1080/1920',
    'https://picsum.photos/id/1039/1080/1920',
  ];

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickGallery() async {
    try {
      final x = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (x == null) {
        _toast('Nothing selected — use Sample photo');
        return;
      }
      setState(() {
        _mediaUrl = x.path;
        _isVideo = false;
      });
    } catch (e) {
      _toast('Gallery error. Use Sample photo.');
    }
  }

  Future<void> _pickCamera() async {
    try {
      final x = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (x == null) return;
      setState(() {
        _mediaUrl = x.path;
        _isVideo = false;
      });
    } catch (e) {
      _toast('Camera unavailable. Use Sample photo.');
    }
  }

  void _useSample() {
    final url = _samples[DateTime.now().millisecond % _samples.length];
    setState(() {
      _mediaUrl = url;
      _isVideo = false;
    });
    _toast('Sample story ready');
  }

  Future<void> _publish() async {
    if (_mediaUrl == null) {
      _toast('Add a photo first');
      return;
    }
    setState(() => _uploading = true);
    try {
      final supabaseUser = ref.read(currentUserProvider);

      if (!SupabaseConfig.isConfigured || supabaseUser == null) {
        final author = ref.read(demoSessionProvider).profile;
        ref.read(demoStoreProvider.notifier).addStory(
              author: author,
              mediaUrl: _mediaUrl!,
              mediaType: _isVideo ? 'video' : 'image',
            );
        ref.invalidate(storiesProvider);
        if (!mounted) return;
        _toast('Story published');
        context.pop();
        return;
      }

      String url = _mediaUrl!;
      if (!_mediaUrl!.startsWith('http')) {
        url = await ref.read(storageRepositoryProvider).uploadStory(
              File(_mediaUrl!),
              supabaseUser.id,
            );
      }
      await ref.read(storyRepositoryProvider).createStory(
            userId: supabaseUser.id,
            mediaUrl: url,
            mediaType: _isVideo ? 'video' : 'image',
          );
      ref.invalidate(storiesProvider);
      if (!mounted) return;
      _toast('Story published');
      context.pop();
    } catch (e) {
      _toast('Failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('New story'),
        actions: [
          TextButton(
            onPressed: _uploading ? null : _publish,
            child: _uploading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Share',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _mediaUrl == null
                ? const Center(
                    child: Text(
                      'Choose a photo for your story',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: NetworkImageView(url: _mediaUrl!),
                    ),
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _useSample,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Sample photo (works now)'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickGallery,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white38),
                          ),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickCamera,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white38),
                          ),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Camera'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _uploading ? null : _publish,
                      child: const Text('Share story'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
