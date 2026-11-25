import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';

final supabaseConfiguredProvider = Provider<bool>((ref) {
  return SupabaseConfig.isConfigured;
});

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!SupabaseConfig.isConfigured) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
});

class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

SupabaseClient requireClient(SupabaseClient? client) {
  if (client == null) {
    throw const AppException(
      'Supabase is not configured. Add your URL and anon key in '
      'lib/core/config/supabase_config.dart',
    );
  }
  return client;
}
