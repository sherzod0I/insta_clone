import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_session.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/storage_repository.dart';
import '../../shared/widgets/user_avatar.dart';
import 'profile_page.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _username = TextEditingController();
  final _fullName = TextEditingController();
  final _bio = TextEditingController();
  File? _avatarFile;
  String? _avatarUrl;
  bool _loading = false;
  bool _initialized = false;

  @override
  void dispose() {
    _username.dispose();
    _fullName.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (x == null) return;
    setState(() => _avatarFile = File(x.path));
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      final supabaseUser = ref.read(currentUserProvider);
      if (!SupabaseConfig.isConfigured || supabaseUser == null) {
        await ref.read(demoSessionProvider.notifier).updateProfile(
              username: _username.text,
              fullName: _fullName.text,
              bio: _bio.text,
              avatarUrl: _avatarFile?.path ?? _avatarUrl,
            );
        ref.invalidate(profileProvider(null));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated')),
          );
          context.pop();
        }
        return;
      }

      String? avatar = _avatarUrl;
      if (_avatarFile != null) {
        avatar = await ref
            .read(storageRepositoryProvider)
            .uploadAvatar(_avatarFile!, supabaseUser.id);
      }
      await ref.read(profileRepositoryProvider).updateProfile(
            userId: supabaseUser.id,
            username: _username.text,
            fullName: _fullName.text,
            bio: _bio.text,
            avatarUrl: avatar,
          );
      ref.invalidate(currentProfileProvider);
      ref.invalidate(profileProvider(null));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supabaseProfile = ref.watch(currentProfileProvider).valueOrNull;
    final demoProfile = ref.watch(demoSessionProvider).profile;
    final profile = supabaseProfile ?? demoProfile;

    if (!_initialized) {
      _username.text = profile.username;
      _fullName.text = profile.fullName ?? '';
      _bio.text = profile.bio ?? '';
      _avatarUrl = profile.avatarUrl;
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Done'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Column(
                children: [
                  if (_avatarFile != null)
                    ClipOval(
                      child: Image.file(
                        _avatarFile!,
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    UserAvatar(url: _avatarUrl, size: 90),
                  const SizedBox(height: 8),
                  const Text(
                    'Change profile photo',
                    style: TextStyle(
                      color: Color(0xFF0095F6),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _username,
            decoration: const InputDecoration(labelText: 'Username'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fullName,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bio,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Bio'),
          ),
        ],
      ),
    );
  }
}
