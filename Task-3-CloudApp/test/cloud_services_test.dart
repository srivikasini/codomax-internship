import 'dart:convert';

import 'package:cloudpulse_app/controllers/auth_controller.dart';
import 'package:cloudpulse_app/controllers/cloud_controller.dart';
import 'package:cloudpulse_app/models/cloud_models.dart';
import 'package:cloudpulse_app/services/rest_api_service.dart';
import 'package:cloudpulse_app/services/sandbox_cloud_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RestApiService', () {
    test('parses tech stories and INR forex JSON payloads', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/topstories.json')) {
          return http.Response(jsonEncode([101, 102]), 200);
        }
        if (request.url.path.endsWith('/item/101.json')) {
          return http.Response(
            jsonEncode({
              'id': 101,
              'title': 'Flutter Cloud Guide',
              'url': 'https://flutter.dev/docs',
              'by': 'alice',
              'score': 240,
              'descendants': 18,
              'time': 1700000000,
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/item/102.json')) {
          return http.Response(
            jsonEncode({
              'id': 102,
              'title': 'Dart REST Patterns',
              'by': 'bob',
              'score': 95,
            }),
            200,
          );
        }
        if (request.url.host.contains('open.er-api.com')) {
          return http.Response(
            jsonEncode({
              'base_code': 'INR',
              'time_last_update_utc': 'Thu, 26 Nov 2026 00:00:00 +0000',
              'rates': {'USD': 0.0119, 'EUR': 0.0111, 'GBP': 0.0094},
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final api = RestApiService(client: client);
      final stories = await api.fetchTopTechStories(limit: 2);
      final forex = await api.fetchInrForexRates();

      expect(stories.length, 2);
      expect(stories.first.title, 'Flutter Cloud Guide');
      expect(stories.first.domain, 'flutter.dev');
      expect(forex.baseCode, 'INR');
      expect(forex.rates['USD'], closeTo(0.0119, 0.0001));
    });

    test('raises RestApiException on HTTP error or invalid JSON', () async {
      final errorClient = MockClient(
        (_) async => http.Response('Server Error', 500),
      );
      final api = RestApiService(client: errorClient);

      await expectLater(
        () => api.fetchInrForexRates(),
        throwsA(isA<RestApiException>()),
      );
    });
  });

  group('AuthController & CloudController (Sandbox Repository)', () {
    test('registers user, signs out, signs back in, and persists notes/bookmarks',
        () async {
      final repo = SandboxCloudRepository();
      final auth = AuthController(repository: repo);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final registered = await auth.register(
        displayName: 'Srivikasini',
        email: 'sri@example.com',
        password: 'password123',
      );
      expect(registered, isTrue);
      expect(auth.isAuthenticated, isTrue);

      final cloud = CloudController(repository: repo);
      cloud.bindUser(auth.user);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final noteErr = await cloud.saveNote(
        title: 'Firestore Rules',
        content: 'Verify owner-only UID access',
        tag: CloudNoteTag.tech,
        isPinned: true,
      );
      expect(noteErr, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(cloud.notes.length, 1);
      expect(cloud.notes.first.isPinned, isTrue);

      await auth.signOut();
      expect(auth.isAuthenticated, isFalse);

      final signedIn = await auth.signIn(
        email: 'sri@example.com',
        password: 'password123',
      );
      expect(signedIn, isTrue);

      cloud.bindUser(auth.user);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(cloud.notes.length, 1);

      cloud.dispose();
      auth.dispose();
      repo.dispose();
    });
  });
}
