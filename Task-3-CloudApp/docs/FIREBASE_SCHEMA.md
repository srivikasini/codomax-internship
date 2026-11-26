# Firebase Configuration, Collections & Security Schema

This document describes the Firebase backend setup, Cloud Firestore collection hierarchy, JSON document models, REST API payloads, and security validation rules for **CloudPulse** (`Task-3-CloudApp`).

---

## 1. Firebase Project Setup (`flutterfire configure`)

CloudPulse ships with a placeholder `lib/firebase_options.dart` and automatically switches from **Local Cloud Sandbox** mode to **Live Firebase Auth & Cloud Firestore** mode as soon as real Firebase options are generated.

### Setup Steps
1. Create a project in [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication → Sign-in method → Email/Password**.
3. Create a **Cloud Firestore** database in production mode.
4. Install the FlutterFire CLI and bind your project:
   ```powershell
   dart pub global activate flutterfire_cli
   cd C:\src\codomax-internship\Task-3-CloudApp
   flutterfire configure --platforms=web,android
   ```
5. Deploy the security rules from `firestore.rules`:
   ```powershell
   firebase deploy --only firestore:rules
   ```

---

## 2. Firestore Collection Structure

```text
users/{uid}
├── uid: string
├── email: string
├── displayName: string
├── createdAt: string (ISO-8601)
│
├── notes/{noteId}
│   ├── uid: string          (must match request.auth.uid)
│   ├── title: string        (1..120 chars)
│   ├── content: string      (0..2000 chars)
│   ├── tag: string          ('Personal' | 'Tech' | 'Work' | 'Idea')
│   ├── isPinned: bool
│   ├── createdAt: string    (ISO-8601)
│   └── updatedAt: string    (ISO-8601)
│
└── bookmarks/{bookmarkId}   (docId: "hn_{sourceId}")
    ├── uid: string          (must match request.auth.uid)
    ├── sourceId: string     (1..64 chars)
    ├── title: string        (1..240 chars)
    ├── url: string          (0..500 chars)
    ├── author: string       (0..80 chars)
    ├── score: int           (>= 0)
    └── savedAt: string      (ISO-8601)
```

---

## 3. Security & Schema Validation (`firestore.rules`)

All rules live in [`firestore.rules`](../firestore.rules):
- **Authentication Gate**: Every read and write requires `request.auth != null`.
- **Owner Isolation**: Users can only access documents where `request.auth.uid == userId` and `request.resource.data.uid == request.auth.uid`.
- **Field Schema Enforcement**:
  - `notes`: validates required keys, string lengths (`title <= 120`, `content <= 2000`), allowed enum tags (`Personal`, `Tech`, `Work`, `Idea`), and boolean `isPinned`.
  - `bookmarks`: validates required keys, non-negative integer `score`, and string length caps.
  - `users`: disables client-side user document deletion (`allow delete: if false`).

---

## 4. REST API Endpoints & JSON Payloads

1. **Hacker News Top Stories API** (`package:http`)
   - `GET https://hacker-news.firebaseio.com/v0/topstories.json` → JSON array of story IDs `[421345, ...]`
   - `GET https://hacker-news.firebaseio.com/v0/item/{id}.json` → Story JSON object parsed by `TechNewsItem.fromJson`:
     ```json
     {
       "id": 421345,
       "title": "Story headline",
       "url": "https://example.com/article",
       "by": "author_name",
       "score": 182,
       "descendants": 44,
       "time": 1700000000
     }
     ```

2. **ExchangeRate INR API** (`package:http`)
   - `GET https://open.er-api.com/v6/latest/INR` → JSON object parsed by `ForexRatesSnapshot.fromJson`:
     ```json
     {
       "base_code": "INR",
       "time_last_update_utc": "Thu, 26 Nov 2026 00:00:00 +0000",
       "rates": { "USD": 0.0119, "EUR": 0.0111, "GBP": 0.0094 }
     }
     ```
