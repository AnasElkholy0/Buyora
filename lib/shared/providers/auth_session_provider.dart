import 'package:flutter/foundation.dart';

enum UserRole { customer, admin }

enum SessionStatus { resolving, signedOut, signedIn }

/// Authentication integration is added in Phase 3. Until then, sessions start
/// signed out, so protected routes cannot be opened by entering a URL.
class AuthSessionProvider extends ChangeNotifier {
  SessionStatus _status = SessionStatus.signedOut;
  UserRole? _role;

  SessionStatus get status => _status;
  UserRole? get role => _role;

  void beginSessionResolution() {
    _status = SessionStatus.resolving;
    notifyListeners();
  }

  void setSignedIn(UserRole role) {
    _role = role;
    _status = SessionStatus.signedIn;
    notifyListeners();
  }

  void setSignedOut() {
    _role = null;
    _status = SessionStatus.signedOut;
    notifyListeners();
  }
}
