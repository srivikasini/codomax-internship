import '../models/carevault_models.dart';

/// Auth + Cloud sync repository contract implemented by Firebase and Sandbox backends.
abstract class CloudRepository {
  bool get isFirebaseLive;
  String get backendLabel;

  Future<UserSession?> restoreSession();

  Future<UserSession> signIn({
    required String email,
    required String password,
  });

  Future<UserSession> signUp({
    required String displayName,
    required String email,
    required String password,
    required String bloodGroup,
    required String emergencyContact,
  });

  Future<UserSession> signInDemo();

  Future<void> resetPassword(String email);

  Future<void> signOut();

  Future<void> pushSnapshot({
    required String uid,
    required UserSession profile,
    required List<Medication> medications,
    required List<VitalReading> vitals,
    required List<MedicalRecord> records,
    required List<ClinicLocation> clinics,
  });
}

/// Friendly exception thrown by authentication & cloud sync workflows.
class AuthFlowException implements Exception {
  const AuthFlowException(this.message);
  final String message;

  @override
  String toString() => message;
}
