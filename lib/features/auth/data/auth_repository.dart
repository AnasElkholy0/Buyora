import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:flutter/foundation.dart';

import '../../../core/services/supabase_client.dart';
import '../../../models/user_model.dart';
import '../../../shared/providers/auth_session_provider.dart';

class AuthRepository {
  supabase.SupabaseClient get _client => SupabaseConfig.client;

  Future<void> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      throw StateError(
        'Configure the Supabase project URL and publishable key to continue.',
      );
    }
  }

  Stream<BuyoraUser?> watchCurrentUser() =>
      _client.auth.onAuthStateChange.asyncMap((state) async {
        final user = state.session?.user;
        return user == null ? null : _readUser(user);
      });

  Future<BuyoraUser> signIn(
      {required String email, required String password}) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final user = response.user;
    if (user == null) throw StateError('Sign in did not return a user.');
    return _readUser(user);
  }

  Future<BuyoraUser> createCustomer({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final response = await _client.auth.signUp(
      email: normalizedEmail,
      password: password,
      data: {'name': name.trim()},
    );
    final user = response.user;
    if (user == null) {
      throw StateError('Account creation did not return a user.');
    }
    if (response.session == null) {
      throw StateError(
        'Check your email to confirm your account, then sign in. If you want direct sign-up for local testing, disable email confirmations in Supabase Auth settings.',
      );
    }
    return _readUser(user);
  }

  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email.trim());

  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      supabase.OAuthProvider.google,
      redirectTo: kIsWeb ? null : 'com.buyora.buyora://login-callback',
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<BuyoraUser> _readUser(supabase.User user) async {
    final data = await _client
        .from('profiles')
        .select('id,name,email,role')
        .eq('id', user.id)
        .maybeSingle();
    if (data == null) {
      throw StateError('Your Buyora profile is missing. Contact support.');
    }
    final role = switch (data['role']) {
      'customer' => UserRole.customer,
      'admin' => UserRole.admin,
      _ => null,
    };
    if (role == null) {
      throw StateError('Your account has no valid Buyora role.');
    }
    return BuyoraUser(
      uid: user.id,
      name: (data['name'] as String?) ?? user.userMetadata?['name'] ?? '',
      email: (data['email'] as String?) ?? user.email ?? '',
      role: role,
    );
  }
}
