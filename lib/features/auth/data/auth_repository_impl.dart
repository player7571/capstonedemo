import '../../../core/services/firebase_auth_service.dart';
import '../../../core/services/firestore_service.dart';
import '../models/user_profile.dart';
import 'auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    FirebaseAuthService? authService,
    FirestoreService? firestoreService,
  })  : _authService = authService ?? FirebaseAuthService(),
        _firestoreService = firestoreService ?? FirestoreService();

  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  @override
  Stream<UserProfile?> authStateChanges() {
    return _authService.authStateChanges();
  }

  @override
  Future<UserProfile?> currentUser() {
    return _authService.currentUser();
  }

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _authService.signInWithEmail(
      email: email,
      password: password,
    );
  }

  @override
  Future<UserProfile> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final userProfile = await _authService.signUpWithEmail(
      name: name,
      email: email,
      password: password,
    );

    try {
      await _firestoreService.createUserDocument(userProfile);
      return userProfile;
    } catch (error) {
      await _authService.deleteCurrentUser();
      rethrow;
    }
  }

  @override
  Future<void> signOut() {
    return _authService.signOut();
  }
}
