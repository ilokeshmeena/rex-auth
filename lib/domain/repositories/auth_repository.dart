import '../entities/auth_user.dart';

abstract class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthUser?> authStateChanges();

  Future<AuthUser> signInWithEmailPassword({
    required String email,
    required String password,
  });

  Future<AuthUser> signUpWithEmailPassword({
    required String email,
    required String password,
  });

  Future<AuthUser> continueLocally();

  Future<void> signOut();
}
