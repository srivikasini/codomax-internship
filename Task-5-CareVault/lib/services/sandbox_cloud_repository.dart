import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/carevault_models.dart';
import 'cloud_repository.dart';

/// SharedPreferences-backed Cloud Auth & Sync sandbox for immediate offline/demo usage.
class SandboxCloudRepository implements CloudRepository {
  static const _accountsKey = 'carevault_sandbox_accounts_v1';
  static const _sessionKey = 'carevault_sandbox_session_v1';
  static const _cloudBackupPrefix = 'carevault_sandbox_cloud_';

  @override
  bool get isFirebaseLive => false;

  @override
  String get backendLabel => 'Local Cloud Sandbox';

  @override
  Future<UserSession?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserSession.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserSession> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!normalizedEmail.contains('@')) {
      throw const AuthFlowException('Enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthFlowException('Password must be at least 6 characters.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = _readAccounts(prefs);
    final record = accounts[normalizedEmail];
    if (record == null) {
      throw const AuthFlowException(
        'No account found for that email. Switch to Create Account first.',
      );
    }
    if (record['password'] != password) {
      throw const AuthFlowException('Incorrect password. Please try again.');
    }

    final session = UserSession.fromJson(record);
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
    return session;
  }

  @override
  Future<UserSession> signUp({
    required String displayName,
    required String email,
    required String password,
    required String bloodGroup,
    required String emergencyContact,
  }) async {
    final cleanName = displayName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (cleanName.length < 2) {
      throw const AuthFlowException('Enter your full name.');
    }
    if (!normalizedEmail.contains('@')) {
      throw const AuthFlowException('Enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthFlowException('Password must be at least 6 characters.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = _readAccounts(prefs);
    if (accounts.containsKey(normalizedEmail)) {
      throw const AuthFlowException(
        'An account with this email already exists. Sign in instead.',
      );
    }

    final uid = 'uid_${normalizedEmail.hashCode.abs()}';
    final session = UserSession(
      uid: uid,
      displayName: cleanName,
      email: normalizedEmail,
      bloodGroup: bloodGroup.trim().isEmpty ? 'O+' : bloodGroup.trim(),
      emergencyContact: emergencyContact.trim().isEmpty
          ? '+91 98400 11223'
          : emergencyContact.trim(),
      isFirebaseLive: false,
    );

    accounts[normalizedEmail] = {
      ...session.toJson(),
      'password': password,
    };
    await prefs.setString(_accountsKey, jsonEncode(accounts));
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
    return session;
  }

  @override
  Future<UserSession> signInDemo() async {
    final prefs = await SharedPreferences.getInstance();
    const demoEmail = 'srivikasini@carevault.app';
    final accounts = _readAccounts(prefs);
    final existing = accounts[demoEmail];
    if (existing != null) {
      final session = UserSession.fromJson(existing);
      await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
      return session;
    }

    const demoSession = UserSession(
      uid: 'uid_carevault_demo',
      displayName: 'Srivikasini Velavan',
      email: demoEmail,
      bloodGroup: 'O+',
      emergencyContact: '+91 98400 44556',
      isFirebaseLive: false,
    );
    accounts[demoEmail] = {
      ...demoSession.toJson(),
      'password': 'password123',
    };
    await prefs.setString(_accountsKey, jsonEncode(accounts));
    await prefs.setString(_sessionKey, jsonEncode(demoSession.toJson()));
    return demoSession;
  }

  @override
  Future<void> resetPassword(String email) async {
    final normalized = email.trim().toLowerCase();
    if (!normalized.contains('@')) {
      throw const AuthFlowException('Enter a valid email address.');
    }
  }

  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  @override
  Future<void> pushSnapshot({
    required String uid,
    required UserSession profile,
    required List<Medication> medications,
    required List<VitalReading> vitals,
    required List<MedicalRecord> records,
    required List<ClinicLocation> clinics,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final bundle = {
      'syncedAt': DateTime.now().toIso8601String(),
      'profile': profile.toJson(),
      'medicationsCount': medications.length,
      'vitalsCount': vitals.length,
      'recordsCount': records.length,
      'clinicsCount': clinics.length,
    };
    await prefs.setString('$_cloudBackupPrefix$uid', jsonEncode(bundle));
  }

  Map<String, Map<String, dynamic>> _readAccounts(SharedPreferences prefs) {
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (_) {
      return {};
    }
  }
}
