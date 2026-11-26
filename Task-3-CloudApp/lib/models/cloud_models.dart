import 'package:material_ui/material_ui.dart';

/// Authenticated cloud user profile stored at `users/{uid}`.
class CloudUser {
  const CloudUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.createdAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final DateTime createdAt;

  Map<String, dynamic> toFirestoreMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CloudUser.fromMap(Map<String, dynamic> map) {
    final rawCreated = map['createdAt'];
    return CloudUser(
      uid: (map['uid'] as String?)?.trim() ?? '',
      email: (map['email'] as String?)?.trim() ?? '',
      displayName: (map['displayName'] as String?)?.trim() ?? 'Cloud User',
      createdAt: rawCreated is String
          ? (DateTime.tryParse(rawCreated) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

/// Allowed note tags validated by Firestore security rules.
enum CloudNoteTag {
  tech,
  work,
  personal,
  idea;

  String get label {
    switch (this) {
      case CloudNoteTag.tech:
        return 'Tech';
      case CloudNoteTag.work:
        return 'Work';
      case CloudNoteTag.personal:
        return 'Personal';
      case CloudNoteTag.idea:
        return 'Idea';
    }
  }

  Color get color {
    switch (this) {
      case CloudNoteTag.tech:
        return const Color(0xFF2563EB);
      case CloudNoteTag.work:
        return const Color(0xFFD97706);
      case CloudNoteTag.personal:
        return const Color(0xFF7C3AED);
      case CloudNoteTag.idea:
        return const Color(0xFF0D9488);
    }
  }

  static CloudNoteTag fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    for (final tag in CloudNoteTag.values) {
      if (tag.name.toLowerCase() == normalized ||
          tag.label.toLowerCase() == normalized) {
        return tag;
      }
    }
    return CloudNoteTag.tech;
  }
}

/// Cloud note document stored at `users/{uid}/notes/{id}`.
class CloudNote {
  const CloudNote({
    required this.id,
    required this.uid,
    required this.title,
    required this.content,
    required this.tag,
    required this.isPinned,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String uid;
  final String title;
  final String content;
  final CloudNoteTag tag;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  CloudNote copyWith({
    String? id,
    String? uid,
    String? title,
    String? content,
    CloudNoteTag? tag,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CloudNote(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      title: title ?? this.title,
      content: content ?? this.content,
      tag: tag ?? this.tag,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'uid': uid,
      'title': title,
      'content': content,
      'tag': tag.label,
      'isPinned': isPinned,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CloudNote.fromMap(String id, Map<String, dynamic> map) {
    final now = DateTime.now();
    final created = map['createdAt'] is String
        ? (DateTime.tryParse(map['createdAt'] as String) ?? now)
        : now;
    final updated = map['updatedAt'] is String
        ? (DateTime.tryParse(map['updatedAt'] as String) ?? created)
        : created;

    return CloudNote(
      id: id,
      uid: (map['uid'] as String?)?.trim() ?? '',
      title: (map['title'] as String?)?.trim() ?? '',
      content: (map['content'] as String?)?.trim() ?? '',
      tag: CloudNoteTag.fromString(map['tag'] as String?),
      isPinned: map['isPinned'] is bool ? map['isPinned'] as bool : false,
      createdAt: created,
      updatedAt: updated,
    );
  }
}

/// Bookmarked REST API article stored at `users/{uid}/bookmarks/{id}`.
class SavedArticle {
  const SavedArticle({
    required this.id,
    required this.uid,
    required this.sourceId,
    required this.title,
    required this.url,
    required this.author,
    required this.score,
    required this.savedAt,
  });

  final String id;
  final String uid;
  final String sourceId;
  final String title;
  final String url;
  final String author;
  final int score;
  final DateTime savedAt;

  Map<String, dynamic> toFirestoreMap() {
    return {
      'uid': uid,
      'sourceId': sourceId,
      'title': title,
      'url': url,
      'author': author,
      'score': score,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  factory SavedArticle.fromMap(String id, Map<String, dynamic> map) {
    final savedAt = map['savedAt'] is String
        ? (DateTime.tryParse(map['savedAt'] as String) ?? DateTime.now())
        : DateTime.now();

    return SavedArticle(
      id: id,
      uid: (map['uid'] as String?)?.trim() ?? '',
      sourceId: (map['sourceId'] as String?)?.trim() ?? '',
      title: (map['title'] as String?)?.trim() ?? '',
      url: (map['url'] as String?)?.trim() ?? '',
      author: (map['author'] as String?)?.trim() ?? 'community',
      score: map['score'] is num ? (map['score'] as num).toInt() : 0,
      savedAt: savedAt,
    );
  }
}
