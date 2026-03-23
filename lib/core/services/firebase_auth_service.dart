import 'package:firebase_auth/firebase_auth.dart';

import '../../features/auth/models/user_profile.dart';

class FirebaseAuthService {
  FirebaseAuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<UserProfile?> authStateChanges() {
    return _auth.authStateChanges().map(_toUserProfile);
  }

  Future<UserProfile?> currentUser() async {
    return _toUserProfile(_auth.currentUser);
  }

  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('이메일 로그인에 실패했습니다.');
    }
    return _toUserProfile(user)!;
  }

  Future<UserProfile> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final createdUser = credential.user;
    if (createdUser == null) {
      throw StateError('회원가입에 실패했습니다.');
    }

    await createdUser.updateDisplayName(name.trim());
    await createdUser.reload();

    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null) {
      throw StateError('회원가입 후 사용자 정보를 불러오지 못했습니다.');
    }

    return _toUserProfile(refreshedUser)!;
  }

  Future<void> signOut() {
    return _auth.signOut();
  }

  Future<void> deleteCurrentUser() async {
    await _auth.currentUser?.delete();
  }

  UserProfile? _toUserProfile(User? user) {
    if (user == null) {
      return null;
    }

    return UserProfile(
      id: user.uid,
      name: user.displayName ?? '사용자',
      email: user.email,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
      isAnonymous: user.isAnonymous,
    );
  }
}
