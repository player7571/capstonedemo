import '../models/user_profile.dart';

abstract class AuthRepository {
  Stream<UserProfile?> authStateChanges();
  Future<UserProfile?> currentUser();
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  });
  Future<UserProfile> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signOut();
}
