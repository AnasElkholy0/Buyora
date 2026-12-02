import '../shared/providers/auth_session_provider.dart';

class BuyoraUser {
  const BuyoraUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
}
