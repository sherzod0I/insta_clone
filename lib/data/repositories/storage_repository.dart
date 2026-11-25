import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import 'supabase_client_provider.dart';

final storageRepositoryProvider = Provider<StorageRepository>((ref) {
  return StorageRepository(ref.watch(supabaseClientProvider));
});

class StorageRepository {
  StorageRepository(this._client);

  final SupabaseClient? _client;
  final _uuid = const Uuid();

  Future<String> uploadFile({
    required String bucket,
    required File file,
    required String userId,
  }) async {
    final client = requireClient(_client);
    final ext = p.extension(file.path).toLowerCase();
    final path = '$userId/${_uuid.v4()}$ext';
    await client.storage.from(bucket).upload(
          path,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
    return client.storage.from(bucket).getPublicUrl(path);
  }

  Future<String> uploadAvatar(File file, String userId) {
    return uploadFile(
      bucket: AppConstants.bucketAvatars,
      file: file,
      userId: userId,
    );
  }

  Future<List<String>> uploadPostMedia(List<File> files, String userId) async {
    final urls = <String>[];
    for (final file in files) {
      urls.add(await uploadFile(
        bucket: AppConstants.bucketPosts,
        file: file,
        userId: userId,
      ));
    }
    return urls;
  }

  Future<String> uploadStory(File file, String userId) {
    return uploadFile(
      bucket: AppConstants.bucketStories,
      file: file,
      userId: userId,
    );
  }

  Future<String> uploadReel(File file, String userId) {
    return uploadFile(
      bucket: AppConstants.bucketReels,
      file: file,
      userId: userId,
    );
  }
}
