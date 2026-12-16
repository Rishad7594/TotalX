import 'package:flutter/foundation.dart';

import '../../data/models/app_user_model.dart';
import '../../data/repositories/auth_repository.dart';

/// Provider managing Firebase Google Sign-In and current session state.
class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthRepository authRepository})
      : _authRepository = authRepository {
    _currentUser = _authRepository.currentUser;
  }

  final AuthRepository _authRepository;

  AppUserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  AppUserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isUsingDemoFallback => _authRepository is LocalDemoAuthRepository;

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final user = await _authRepository.signInWithGoogle();
      _currentUser = user;
      _setLoading(false);
      return user != null;
    } catch (e) {
      _errorMessage = 'Sign-in failed. Please try again.';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signInWithDemoAccount(AppUserModel account) async {
    if (_authRepository is! LocalDemoAuthRepository) {
      return signInWithGoogle();
    }

    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _authRepository.signInWithAccount(account);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Unable to sign in with selected account.';
      _setLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _authRepository.signOut();
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
