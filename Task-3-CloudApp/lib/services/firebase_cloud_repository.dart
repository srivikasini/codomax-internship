import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/cloud_models.dart';
import 'cloud_repository.dart';

/// Live cloud backend powered by Firebase Authentication and Cloud Firestore.
class FirebaseCloudRepository implements CloudRepository {
  FirebaseCloudRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  bool get isLiveFirebase => true;

  @override
  String get backendModeLabel => 'Firebase Auth & Cloud Firestore';

  @override
  CloudUser? get currentUser => _mapFirebaseUser(_auth.currentUser);

  @override
  Stream<CloudUser?> authStateChanges() {
    return _auth.authStateChanges().map(_mapFirebaseUser);
  }

  CloudUser? _mapFirebaseUser(User? user) {
    if (user == null) return null;
    return CloudUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: (user.displayName != null && user.displayName!.isNotEmpty)
          ? user.displayName!
          : (user.email?.split('@').first ?? 'User'),
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );
  }

  @override
  Future<CloudUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _mapFirebaseUser(credential.user);
      if (mapped == null) {
        throw const CloudBackendException('Sign-in failed. No user returned.');
      }
      return mapped;
    } on FirebaseAuthException catch (e) {
      throw CloudBackendException(_friendlyAuthMessage(e));
    }
  }

  @override
  Future<CloudUser> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const CloudBackendException('Registration failed.');
      }

      final cleanName = displayName.trim();
      await user.updateDisplayName(cleanName);
      await user.reload();

      final cloudUser = CloudUser(
        uid: user.uid,
        email: email.trim(),
        displayName: cleanName,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(cloudUser.toFirestoreMap(), SetOptions(merge: true));

      return cloudUser;
    } on FirebaseAuthException catch (e) {
      throw CloudBackendException(_friendlyAuthMessage(e));
    } on FirebaseException catch (e) {
      throw CloudBackendException(
        e.message ?? 'Failed to create cloud user profile.',
      );
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw CloudBackendException(_friendlyAuthMessage(e));
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  CollectionReference<Map<String, dynamic>> _notesCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('notes');

  CollectionReference<Map<String, dynamic>> _bookmarksCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('bookmarks');

  @override
  Stream<List<CloudNote>> watchNotes(String uid) {
    return _notesCollection(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => CloudNote.fromMap(doc.id, doc.data()))
          .toList(growable: false);
    });
  }

  @override
  Future<CloudNote> saveNote(String uid, CloudNote note) async {
    try {
      final docRef = note.id.isEmpty
          ? _notesCollection(uid).doc()
          : _notesCollection(uid).doc(note.id);
      final saved = note.copyWith(id: docRef.id, uid: uid);
      await docRef.set(saved.toFirestoreMap());
      return saved;
    } on FirebaseException catch (e) {
      throw CloudBackendException(e.message ?? 'Failed to save cloud note.');
    }
  }

  @override
  Future<void> deleteNote(String uid, String noteId) async {
    try {
      await _notesCollection(uid).doc(noteId).delete();
    } on FirebaseException catch (e) {
      throw CloudBackendException(e.message ?? 'Failed to delete cloud note.');
    }
  }

  @override
  Stream<List<SavedArticle>> watchBookmarks(String uid) {
    return _bookmarksCollection(uid)
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => SavedArticle.fromMap(doc.id, doc.data()))
          .toList(growable: false);
    });
  }

  @override
  Future<SavedArticle> saveBookmark(String uid, SavedArticle article) async {
    try {
      final docId = article.id.isNotEmpty
          ? article.id
          : 'hn_${article.sourceId}';
      final saved = SavedArticle(
        id: docId,
        uid: uid,
        sourceId: article.sourceId,
        title: article.title,
        url: article.url,
        author: article.author,
        score: article.score,
        savedAt: article.savedAt,
      );
      await _bookmarksCollection(uid).doc(docId).set(saved.toFirestoreMap());
      return saved;
    } on FirebaseException catch (e) {
      throw CloudBackendException(e.message ?? 'Failed to save bookmark.');
    }
  }

  @override
  Future<void> deleteBookmark(String uid, String bookmarkId) async {
    try {
      await _bookmarksCollection(uid).doc(bookmarkId).delete();
    } on FirebaseException catch (e) {
      throw CloudBackendException(e.message ?? 'Failed to remove bookmark.');
    }
  }

  String _friendlyAuthMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak (use at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }

  @override
  void dispose() {}
}
