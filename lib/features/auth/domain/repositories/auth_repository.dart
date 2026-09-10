import '../entities/auth_token.dart';
import '../entities/user.dart';

abstract class AuthRepository {
  Future<User> signInWithGoogle();
  Future<AuthToken> refreshToken(String refreshToken);
  Future<void> logout();
  Future<User?> getCurrentUser();
  Future<bool> isAuthenticated();
}
