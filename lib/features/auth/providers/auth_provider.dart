import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/user_model.dart';
import '../../../shared/providers/auth_session_provider.dart';
import '../data/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(
      {required AuthRepository repository,
      required AuthSessionProvider session})
      : _repository = repository,
        _session = session;

  final AuthRepository _repository;
  final AuthSessionProvider _session;
  StreamSubscription<BuyoraUser?>? _subscription;

  bool _isLoading = false;
  String? _errorMessage;
  String? _notice;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get notice => _notice;

  Future<void> initialize() async {
    _session.beginSessionResolution();
    try {
      await _repository.initialize();
      _subscription = _repository.watchCurrentUser().listen(
        (user) {
          if (user == null) {
            _session.setSignedOut();
          } else {
            _session.setSignedIn(user.role);
          }
        },
        onError: (_) {
          _session.setSignedOut();
        },
      );
    } catch (_) {
      _session.setSignedOut();
    }
  }

  Future<bool> signIn(String email, String password) => _run(() async {
        final user = await _repository.signIn(email: email, password: password);
        _session.setSignedIn(user.role);
      });

  Future<bool> signInWithGoogle() => _run(() async {
        await _repository.signInWithGoogle();
      });

  Future<bool> signUp(String name, String email, String password) =>
      _run(() async {
        final user = await _repository.createCustomer(
          name: name,
          email: email,
          password: password,
        );
        _session.setSignedIn(user.role);
      });

  Future<bool> resetPassword(String email) => _run(() async {
        await _repository.sendPasswordReset(email);
        _notice = 'Password reset instructions have been sent to your email.';
      });

  Future<void> signOut() => _repository.signOut();

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    _notice = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (error) {
      _errorMessage = switch (error.code) {
        'invalid_credentials' => 'The email or password is incorrect.',
        'email_exists' => 'An account already exists for this email.',
        'weak_password' => 'Choose a stronger password.',
        'email_not_confirmed' => 'Confirm your email, then sign in.',
        _ => error.message,
      };
      return false;
    } on PostgrestException catch (error) {
      _errorMessage = error.message;
      return false;
    } on StateError catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Supabase could not complete this request. Check your project settings and connection.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
