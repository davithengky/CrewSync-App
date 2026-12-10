import 'app_user.dart';

/// Result of the login endpoint. Some backends return the user directly,
/// others only return a token. [user] is therefore optional and the
/// controller validates the session through `/auth/me` when it is absent.
class AuthSession {
  const AuthSession({required this.token, this.user});

  final String token;
  final AppUser? user;
}
