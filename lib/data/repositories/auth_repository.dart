import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import 'supabase_client_provider.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return Stream.value(
      AuthState(AuthChangeEvent.initialSession, null),
    );
  }
  return client.auth.onAuthStateChange;
});

final currentUserProvider = Provider<User?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client?.auth.currentUser;
});

final currentProfileProvider =
    FutureProvider.autoDispose<Profile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(authRepositoryProvider).getProfile(user.id);
});

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient? _client;

  Session? get currentSession => _client?.auth.currentSession;
  User? get currentUser => _client?.auth.currentUser;

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String username,
    String? fullName,
  }) async {
    final client = requireClient(_client);
    final cleanUsername = username.trim().toLowerCase().replaceAll(' ', '_');
    if (cleanUsername.length < 3) {
      throw const AppException('Username must be at least 3 characters');
    }

    final existing = await client
        .from('profiles')
        .select('id')
        .eq('username', cleanUsername)
        .maybeSingle();
    if (existing != null) {
      throw const AppException('Username is already taken');
    }

    final response = await client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'username': cleanUsername,
        'full_name': fullName?.trim(),
      },
    );

    final user = response.user;
    if (user != null) {
      await client.from('profiles').upsert({
        'id': user.id,
        'username': cleanUsername,
        'full_name': fullName?.trim(),
      });
    }
    return response;
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    final client = requireClient(_client);
    return client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> resetPassword(String email) async {
    final client = requireClient(_client);
    await client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> signOut() async {
    final client = requireClient(_client);
    await client.auth.signOut();
  }

  Future<Profile?> getProfile(String userId) async {
    final client = requireClient(_client);
    final row =
        await client.from('profiles').select().eq('id', userId).maybeSingle();
    if (row == null) return null;
    return Profile.fromJson(row);
  }
}
