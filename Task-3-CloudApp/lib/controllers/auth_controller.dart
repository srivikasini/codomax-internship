import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/cloud_models.dart';
import '../services/cloud_repository.dart';

/// Manages user authentication, registration, session state, and validation.
class AuthController extends ChangeNotifier {
  AuthController({required this.repository}) {
    _user = repository.currentUser;
    _authSub = repository.authStateChanges().listen((user) {
      _user = user;
      _isInitializing = false;
      notifyListeners();
    });
  }

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final CloudRepository repository;
  StreamSubscription<CloudUser?>? _authSub;

  CloudUser? _user;
  bool _isInitializing = true;
  bool _isBusy = false;
  String? _errorMessage;

  CloudUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitializing => _isInitializing;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  bool get isLiveFirebase => repository.isLiveFirebase;
  String get backendModeLabel => repository.backendModeLabel;

  String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your full name.';
    if (trimmed.length < 2) return 'Name must be at least 2 characters.';
    if (trimmed.length > 80) return 'Name must be 80 characters or fewer.';
    return null;
  }

  String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter your email address.';
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Please enter a password.';
    if (raw.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await repository.signIn(email: email, password: password);
      return true;
    } on CloudBackendException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Sign-in failed: $e';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await repository.register(
        displayName: displayName,
        email: email,
        password: password,
      );
      return true;
    } on CloudBackendException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Registration failed: $e';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    final err = validateEmail(email);
    if (err != null) return err;

    try {
      await repository.sendPasswordReset(email);
      return null;
    } on CloudBackendException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not send reset email: $e';
    }
  }

  Future<void> signOut() async {
    _isBusy = true;
    notifyListeners();
    try {
      await repository.signOut();
      _user = null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
