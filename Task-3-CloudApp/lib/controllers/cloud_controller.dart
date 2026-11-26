import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import '../models/api_models.dart';
import '../models/cloud_models.dart';
import '../services/cloud_repository.dart';
import '../services/rest_api_service.dart';

/// Coordinates REST API feeds and real-time user cloud collections (notes & bookmarks).
class CloudController extends ChangeNotifier {
  CloudController({
    required this.repository,
    RestApiService? apiService,
  }) : _apiService = apiService ?? RestApiService();

  static const int maxNoteTitleLength = 120;
  static const int maxNoteContentLength = 2000;

  final CloudRepository repository;
  final RestApiService _apiService;

  StreamSubscription<List<CloudNote>>? _notesSub;
  StreamSubscription<List<SavedArticle>>? _bookmarksSub;
  String? _boundUid;

  // REST API state
  List<TechNewsItem> _stories = const [];
  ForexRatesSnapshot? _forexRates;
  bool _isLoadingFeed = false;
  String? _feedError;
  String _feedSearchQuery = '';

  // Cloud Notes & Bookmarks state
  List<CloudNote> _notes = const [];
  List<SavedArticle> _bookmarks = const [];
  bool _isLoadingCloud = false;
  String? _cloudError;
  String _notesSearchQuery = '';
  CloudNoteTag? _selectedTagFilter;

  UnmodifiableListView<TechNewsItem> get stories =>
      UnmodifiableListView(_stories);
  ForexRatesSnapshot? get forexRates => _forexRates;
  bool get isLoadingFeed => _isLoadingFeed;
  String? get feedError => _feedError;
  String get feedSearchQuery => _feedSearchQuery;

  UnmodifiableListView<CloudNote> get notes => UnmodifiableListView(_notes);
  UnmodifiableListView<SavedArticle> get bookmarks =>
      UnmodifiableListView(_bookmarks);
  bool get isLoadingCloud => _isLoadingCloud;
  String? get cloudError => _cloudError;
  String get notesSearchQuery => _notesSearchQuery;
  CloudNoteTag? get selectedTagFilter => _selectedTagFilter;

  List<TechNewsItem> get filteredStories {
    final q = _feedSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return _stories;
    return _stories.where((s) {
      return s.title.toLowerCase().contains(q) ||
          s.author.toLowerCase().contains(q) ||
          s.domain.toLowerCase().contains(q);
    }).toList(growable: false);
  }

  List<CloudNote> get filteredNotes {
    final q = _notesSearchQuery.trim().toLowerCase();
    final filtered = _notes.where((note) {
      if (_selectedTagFilter != null && note.tag != _selectedTagFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final inTitle = note.title.toLowerCase().contains(q);
        final inContent = note.content.toLowerCase().contains(q);
        if (!inTitle && !inContent) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return filtered;
  }

  bool isBookmarked(int sourceId) {
    final target = sourceId.toString();
    return _bookmarks.any((b) => b.sourceId == target);
  }

  void bindUser(CloudUser? user) {
    final nextUid = user?.uid;
    if (_boundUid == nextUid) return;

    _notesSub?.cancel();
    _bookmarksSub?.cancel();
    _boundUid = nextUid;

    if (nextUid == null) {
      _notes = const [];
      _bookmarks = const [];
      _isLoadingCloud = false;
      notifyListeners();
      return;
    }

    _isLoadingCloud = true;
    _cloudError = null;
    notifyListeners();

    _notesSub = repository.watchNotes(nextUid).listen(
      (list) {
        _notes = list;
        _isLoadingCloud = false;
        notifyListeners();
      },
      onError: (Object err) {
        _cloudError = err.toString();
        _isLoadingCloud = false;
        notifyListeners();
      },
    );

    _bookmarksSub = repository.watchBookmarks(nextUid).listen(
      (list) {
        _bookmarks = list;
        notifyListeners();
      },
      onError: (Object err) {
        _cloudError = err.toString();
        notifyListeners();
      },
    );
  }

  Future<void> loadLiveFeed({bool force = false}) async {
    if (_isLoadingFeed) return;
    if (!force && _stories.isNotEmpty) return;

    _isLoadingFeed = true;
    _feedError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _apiService.fetchTopTechStories(limit: 12),
        _apiService.fetchInrForexRates().then<ForexRatesSnapshot?>(
              (value) => value,
              onError: (_) => null,
            ),
      ]);
      _stories = results[0] as List<TechNewsItem>;
      _forexRates = results[1] as ForexRatesSnapshot?;
    } on RestApiException catch (e) {
      _feedError = e.toString();
    } catch (e) {
      _feedError = 'Failed to fetch live REST feed: $e';
    } finally {
      _isLoadingFeed = false;
      notifyListeners();
    }
  }

  void setFeedSearchQuery(String query) {
    if (_feedSearchQuery == query) return;
    _feedSearchQuery = query;
    notifyListeners();
  }

  void setNotesSearchQuery(String query) {
    if (_notesSearchQuery == query) return;
    _notesSearchQuery = query;
    notifyListeners();
  }

  void setTagFilter(CloudNoteTag? tag) {
    if (_selectedTagFilter == tag) return;
    _selectedTagFilter = tag;
    notifyListeners();
  }

  String? validateNoteTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter a note title.';
    if (trimmed.length > maxNoteTitleLength) {
      return 'Title must be $maxNoteTitleLength characters or fewer.';
    }
    return null;
  }

  String? validateNoteContent(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length > maxNoteContentLength) {
      return 'Content must be $maxNoteContentLength characters or fewer.';
    }
    return null;
  }

  Future<String?> saveNote({
    String? existingId,
    required String title,
    required String content,
    required CloudNoteTag tag,
    required bool isPinned,
    DateTime? createdAt,
  }) async {
    final uid = _boundUid;
    if (uid == null) return 'Please sign in first.';

    final now = DateTime.now();
    final note = CloudNote(
      id: existingId ?? '',
      uid: uid,
      title: title.trim(),
      content: content.trim(),
      tag: tag,
      isPinned: isPinned,
      createdAt: createdAt ?? now,
      updatedAt: now,
    );

    try {
      await repository.saveNote(uid, note);
      return null;
    } on CloudBackendException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not save note: $e';
    }
  }

  Future<String?> togglePin(CloudNote note) async {
    return saveNote(
      existingId: note.id,
      title: note.title,
      content: note.content,
      tag: note.tag,
      isPinned: !note.isPinned,
      createdAt: note.createdAt,
    );
  }

  Future<String?> deleteNote(String noteId) async {
    final uid = _boundUid;
    if (uid == null) return 'Please sign in first.';
    try {
      await repository.deleteNote(uid, noteId);
      return null;
    } on CloudBackendException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not delete note: $e';
    }
  }

  Future<String?> toggleBookmark(TechNewsItem story) async {
    final uid = _boundUid;
    if (uid == null) return 'Please sign in first.';

    final docId = 'hn_${story.id}';
    final existing = _bookmarks.where((b) => b.id == docId).toList();
    try {
      if (existing.isNotEmpty) {
        await repository.deleteBookmark(uid, docId);
        return 'Removed from bookmarks.';
      }
      await repository.saveBookmark(
        uid,
        SavedArticle(
          id: docId,
          uid: uid,
          sourceId: story.id.toString(),
          title: story.title,
          url: story.url,
          author: story.author,
          score: story.score,
          savedAt: DateTime.now(),
        ),
      );
      return 'Saved to Cloud Bookmarks.';
    } on CloudBackendException catch (e) {
      return e.message;
    } catch (e) {
      return 'Bookmark failed: $e';
    }
  }

  Future<String?> removeBookmark(String bookmarkId) async {
    final uid = _boundUid;
    if (uid == null) return 'Please sign in first.';
    try {
      await repository.deleteBookmark(uid, bookmarkId);
      return null;
    } on CloudBackendException catch (e) {
      return e.message;
    }
  }

  @override
  void dispose() {
    _notesSub?.cancel();
    _bookmarksSub?.cancel();
    super.dispose();
  }
}
