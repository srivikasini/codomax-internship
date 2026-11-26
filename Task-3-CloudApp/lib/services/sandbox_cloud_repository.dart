import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cloud_models.dart';
import 'cloud_repository.dart';

/// Local persistent sandbox backend simulating Firebase Auth & Firestore collections
/// until live Firebase credentials are connected via `flutterfire configure`.
class SandboxCloudRepository implements CloudRepository {
  SandboxCloudRepository({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String _usersKey = 'cloudpulse_sandbox_users_v1';
  static const String _sessionKey = 'cloudpulse_sandbox_session_v1';

  final Future<SharedPreferences> Function() _prefsProvider;

  final StreamController<CloudUser?> _authController =
      StreamController<CloudUser?>.broadcast();
  final Map<String, StreamController<List<CloudNote>>> _noteStreams = {};
  final Map<String, StreamController<List<SavedArticle>>> _bookmarkStreams = {};

  CloudUser? _activeUser;
  int _idCounter = 0;

  @override
  bool get isLiveFirebase => false;

  @override
  String get backendModeLabel => 'Local Cloud Sandbox (Firebase-ready)';

  @override
  CloudUser? get currentUser => _activeUser;

  @override
  Stream<CloudUser?> authStateChanges() async* {
    await _restoreSessionIfNeeded();
    yield _activeUser;
    yield* _authController.stream;
  }

  Future<void> _restoreSessionIfNeeded() async {
    if (_activeUser != null) return;
    final prefs = await _prefsProvider();
    final sessionUid = prefs.getString(_sessionKey);
    if (sessionUid == null || sessionUid.isEmpty) return;

    final users = await _readUsersMap(prefs);
    final rawUser = users[sessionUid];
    if (rawUser != null) {
      _activeUser = CloudUser.fromMap(rawUser);
    }
  }

  Future<Map<String, Map<String, dynamic>>> _readUsersMap(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString(_usersKey);
    if (raw == null || raw.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, Map<String, dynamic>>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map) {
          result[entry.key.toString()] = Map<String, dynamic>.from(
            entry.value as Map,
          );
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  @override
  Future<CloudUser> signIn({
    required String email,
    required String password,
  }) async {
    final prefs = await _prefsProvider();
    final users = await _readUsersMap(prefs);
    final normalizedEmail = email.trim().toLowerCase();

    for (final entry in users.entries) {
      final map = entry.value;
      final storedEmail = (map['email'] as String?)?.trim().toLowerCase();
      final storedPassword = map['password'] as String?;
      if (storedEmail == normalizedEmail && storedPassword == password) {
        final user = CloudUser.fromMap(map);
        _activeUser = user;
        await prefs.setString(_sessionKey, user.uid);
        _authController.add(user);
        return user;
      }
    }

    throw const CloudBackendException(
      'No matching account found. Check your email/password or register first.',
    );
  }

  @override
  Future<CloudUser> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final prefs = await _prefsProvider();
    final users = await _readUsersMap(prefs);
    final normalizedEmail = email.trim().toLowerCase();

    for (final map in users.values) {
      if ((map['email'] as String?)?.trim().toLowerCase() == normalizedEmail) {
        throw const CloudBackendException(
          'An account with this email is already registered.',
        );
      }
    }

    _idCounter++;
    final uid = 'uid_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
    final user = CloudUser(
      uid: uid,
      email: email.trim(),
      displayName: displayName.trim(),
      createdAt: DateTime.now(),
    );

    users[uid] = {
      ...user.toFirestoreMap(),
      'password': password,
    };

    await prefs.setString(_usersKey, jsonEncode(users));
    await prefs.setString(_sessionKey, uid);
    _activeUser = user;
    _authController.add(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    final prefs = await _prefsProvider();
    final users = await _readUsersMap(prefs);
    final normalized = email.trim().toLowerCase();
    final exists = users.values.any(
      (u) => (u['email'] as String?)?.trim().toLowerCase() == normalized,
    );
    if (!exists) {
      throw const CloudBackendException(
        'No registered account found for that email.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    final prefs = await _prefsProvider();
    await prefs.remove(_sessionKey);
    _activeUser = null;
    _authController.add(null);
  }

  String _notesKey(String uid) => 'cloudpulse_notes_$uid';
  String _bookmarksKey(String uid) => 'cloudpulse_bookmarks_$uid';

  Future<List<CloudNote>> _readNotes(String uid) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_notesKey(uid));
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final list = <CloudNote>[];
      for (final item in decoded) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final id = (map['id'] as String?) ?? '';
          if (id.isNotEmpty) {
            list.add(CloudNote.fromMap(id, map));
          }
        }
      }
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeNotes(String uid, List<CloudNote> notes) async {
    final prefs = await _prefsProvider();
    final payload = notes
        .map((n) => {'id': n.id, ...n.toFirestoreMap()})
        .toList(growable: false);
    await prefs.setString(_notesKey(uid), jsonEncode(payload));
    _noteStreams[uid]?.add(List<CloudNote>.unmodifiable(notes));
  }

  @override
  Stream<List<CloudNote>> watchNotes(String uid) async* {
    final controller = _noteStreams.putIfAbsent(
      uid,
      () => StreamController<List<CloudNote>>.broadcast(),
    );
    yield await _readNotes(uid);
    yield* controller.stream;
  }

  @override
  Future<CloudNote> saveNote(String uid, CloudNote note) async {
    final current = await _readNotes(uid);
    _idCounter++;
    final id = note.id.isNotEmpty
        ? note.id
        : 'note_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
    final saved = note.copyWith(id: id, uid: uid);

    final idx = current.indexWhere((n) => n.id == id);
    if (idx == -1) {
      current.insert(0, saved);
    } else {
      current[idx] = saved;
    }
    current.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _writeNotes(uid, current);
    return saved;
  }

  @override
  Future<void> deleteNote(String uid, String noteId) async {
    final current = await _readNotes(uid);
    current.removeWhere((n) => n.id == noteId);
    await _writeNotes(uid, current);
  }

  Future<List<SavedArticle>> _readBookmarks(String uid) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_bookmarksKey(uid));
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final list = <SavedArticle>[];
      for (final item in decoded) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final id = (map['id'] as String?) ?? '';
          if (id.isNotEmpty) {
            list.add(SavedArticle.fromMap(id, map));
          }
        }
      }
      list.sort((a, b) => b.savedAt.compareTo(a.savedAt));
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeBookmarks(String uid, List<SavedArticle> items) async {
    final prefs = await _prefsProvider();
    final payload = items
        .map((b) => {'id': b.id, ...b.toFirestoreMap()})
        .toList(growable: false);
    await prefs.setString(_bookmarksKey(uid), jsonEncode(payload));
    _bookmarkStreams[uid]?.add(List<SavedArticle>.unmodifiable(items));
  }

  @override
  Stream<List<SavedArticle>> watchBookmarks(String uid) async* {
    final controller = _bookmarkStreams.putIfAbsent(
      uid,
      () => StreamController<List<SavedArticle>>.broadcast(),
    );
    yield await _readBookmarks(uid);
    yield* controller.stream;
  }

  @override
  Future<SavedArticle> saveBookmark(String uid, SavedArticle article) async {
    final current = await _readBookmarks(uid);
    final id = article.id.isNotEmpty ? article.id : 'hn_${article.sourceId}';
    final saved = SavedArticle(
      id: id,
      uid: uid,
      sourceId: article.sourceId,
      title: article.title,
      url: article.url,
      author: article.author,
      score: article.score,
      savedAt: article.savedAt,
    );
    final idx = current.indexWhere((b) => b.id == id);
    if (idx == -1) {
      current.insert(0, saved);
    } else {
      current[idx] = saved;
    }
    await _writeBookmarks(uid, current);
    return saved;
  }

  @override
  Future<void> deleteBookmark(String uid, String bookmarkId) async {
    final current = await _readBookmarks(uid);
    current.removeWhere((b) => b.id == bookmarkId);
    await _writeBookmarks(uid, current);
  }

  @override
  void dispose() {
    _authController.close();
    for (final c in _noteStreams.values) {
      c.close();
    }
    for (final c in _bookmarkStreams.values) {
      c.close();
    }
  }
}
