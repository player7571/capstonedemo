import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../data/auth_repository_impl.dart';
import '../models/user_profile.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthRepository? repository})
      : _repository = repository ?? AuthRepositoryImpl();

  final AuthRepository _repository;

  StreamSubscription<UserProfile?>? _authSubscription;
  bool _isLoading = true;
  bool _isSubmitting = false;
  UserProfile? _currentUser;
  String? _errorMessage;

  bool get isLoading => _isLoading || _isSubmitting;
  bool get isSignedIn => _currentUser != null;
  UserProfile? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;

  Future<void> start() async {
    _authSubscription ??= _repository.authStateChanges().listen((user) {
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
    });

    _isLoading = true;
    notifyListeners();

    try {
      _currentUser = await _repository.currentUser();
      _errorMessage = null;
    } catch (_) {
      _errorMessage = '인증 상태를 불러오지 못했습니다.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _repository.signInWithEmail(
        email: email,
        password: password,
      );
      return true;
    } catch (error) {
      _errorMessage = _mapAuthError(error, defaultMessage: '로그인에 실패했습니다.');
      return false;
    }
    finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _repository.signUpWithEmail(
        name: name,
        email: email,
        password: password,
      );
      return true;
    } catch (error) {
      _errorMessage = _mapAuthError(error, defaultMessage: '회원가입에 실패했습니다.');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _currentUser = null;
    } catch (_) {
      _errorMessage = '로그아웃에 실패했습니다.';
    }

    _isSubmitting = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  String _mapAuthError(
    Object error, {
    required String defaultMessage,
  }) {
    final message = error.toString();

    if (message.contains('email-already-in-use')) {
      return '이미 사용 중인 이메일입니다.';
    }
    if (message.contains('invalid-email')) {
      return '이메일 형식이 올바르지 않습니다.';
    }
    if (message.contains('weak-password')) {
      return '비밀번호가 너무 약합니다. 6자 이상 입력해 주세요.';
    }
    if (message.contains('user-not-found') || message.contains('wrong-password')) {
      return '이메일 또는 비밀번호가 올바르지 않습니다.';
    }
    if (message.contains('network-request-failed')) {
      return '네트워크 연결을 확인해 주세요.';
    }

    return defaultMessage;
  }
}
