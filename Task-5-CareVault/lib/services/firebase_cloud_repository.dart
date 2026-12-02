import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/carevault_models.dart';
import 'cloud_repository.dart';

/// Production Firebase Auth + Cloud Firestore repository implementation.
class FirebaseCloudRepository implements CloudRepository {
  FirebaseCloudRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  bool get isFirebaseLive => true;

  @override
  String get backendLabel => 'Firebase Auth + Firestore';

  @override
  Future<UserSession?> restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final snap = await _firestore.collection('users').doc(user.uid).get();
    final data = snap.data();
    return UserSession(
      uid: user.uid,
      displayName: user.displayName ?? data?['displayName'] as String? ?? 'User',
      email: user.email ?? '',
      bloodGroup: data?['bloodGroup'] as String? ?? 'O+',
      emergencyContact: data?['emergencyContact'] as String? ?? '+91 98400 11223',
      isFirebaseLive: true,
    );
  }

  @override
  Future<UserSession> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      final snap = await _firestore.collection('users').doc(user.uid).get();
      final data = snap.data();
      return UserSession(
        uid: user.uid,
        displayName:
            user.displayName ?? data?['displayName'] as String? ?? 'Patient',
        email: user.email ?? email.trim(),
        bloodGroup: data?['bloodGroup'] as String? ?? 'O+',
        emergencyContact:
            data?['emergencyContact'] as String? ?? '+91 98400 11223',
        isFirebaseLive: true,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFlowException(e.message ?? 'Firebase sign-in failed.');
    }
  }

  @override
  Future<UserSession> signUp({
    required String displayName,
    required String email,
    required String password,
    required String bloodGroup,
    required String emergencyContact,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      await user.updateDisplayName(displayName.trim());

      final session = UserSession(
        uid: user.uid,
        displayName: displayName.trim(),
        email: email.trim(),
        bloodGroup: bloodGroup.trim().isEmpty ? 'O+' : bloodGroup.trim(),
        emergencyContact: emergencyContact.trim().isEmpty
            ? '+91 98400 11223'
            : emergencyContact.trim(),
        isFirebaseLive: true,
      );

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(session.toJson(), SetOptions(merge: true));
      return session;
    } on FirebaseAuthException catch (e) {
      throw AuthFlowException(e.message ?? 'Firebase registration failed.');
    }
  }

  @override
  Future<UserSession> signInDemo() async {
    throw const AuthFlowException(
      'Demo instant login is only active in Local Cloud Sandbox mode.',
    );
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFlowException(e.message ?? 'Unable to send reset email.');
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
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
    final userDoc = _firestore.collection('users').doc(uid);
    final batch = _firestore.batch();
    batch.set(userDoc, {
      ...profile.toJson(),
      'lastSyncedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    for (final med in medications) {
      batch.set(
        userDoc.collection('medications').doc(med.id),
        med.toJson(),
        SetOptions(merge: true),
      );
    }
    for (final vital in vitals.take(20)) {
      batch.set(
        userDoc.collection('vitals').doc(vital.id),
        vital.toJson(),
        SetOptions(merge: true),
      );
    }
    for (final rec in records) {
      final map = rec.toJson()..remove('photoBase64');
      batch.set(
        userDoc.collection('records').doc(rec.id),
        map,
        SetOptions(merge: true),
      );
    }
    for (final clinic in clinics) {
      batch.set(
        userDoc.collection('clinics').doc(clinic.id),
        clinic.toJson(),
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }
}
