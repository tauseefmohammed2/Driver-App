import '../domain/app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();

  Future<AppUser?> signIn({
    required String email,
    required String password,
    required UserRole role,
  });

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });

  Future<void> signOut();
}

