import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nkedwuauktpnmevyjfwk.supabase.co',
  );
  static const publishableKey =
      String.fromEnvironment(
        'SUPABASE_PUBLISHABLE_KEY',
        defaultValue: 'sb_publishable_lzgJkDdlhMJ_sSbMOSljAw_EvBFlxJJ',
      );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  static SupabaseClient get client {
    if (!isConfigured) {
      throw StateError(
        'Add SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to the app startup command.',
      );
    }
    return Supabase.instance.client;
  }
}
