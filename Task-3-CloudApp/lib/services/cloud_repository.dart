import '../models/cloud_models.dart';

/// Auth or cloud database failure with a user-friendly message.
class CloudBackendException implements Exception {
  const CloudBackendException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstract backend contract implemented by both Firebase and Local Sandbox modes.
abstract class CloudRepository {
  bool get isLiveFirebase;
  String get backendModeLabel;

  CloudUser? get currentUser;
  Stream<CloudUser?> authStateChanges();

  Future<CloudUser> signIn({
    required String email,
    required String password,
  });

  Future<CloudUser> register({
    required String displayName,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);
  Future<void> signOut();

  Stream<List<CloudNote>> watchNotes(String uid);
  Future<CloudNote> saveNote(String uid, CloudNote note);
  Future<void> deleteNote(String uid, String noteId);

  Stream<List<SavedArticle>> watchBookmarks(String uid);
  Future<SavedArticle> saveBookmark(String uid, SavedArticle article);
  Future<void> deleteBookmark(String uid, String bookmarkId);

  void dispose();
}
