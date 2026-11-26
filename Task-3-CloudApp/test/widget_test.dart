import 'dart:convert';

import 'package:cloudpulse_app/main.dart';
import 'package:cloudpulse_app/services/rest_api_service.dart';
import 'package:cloudpulse_app/services/sandbox_cloud_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  RestApiService buildMockApi() {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/topstories.json')) {
        return http.Response(jsonEncode([201]), 200);
      }
      if (request.url.path.endsWith('/item/201.json')) {
        return http.Response(
          jsonEncode({
            'id': 201,
            'title': 'Cloud Firestore Best Practices',
            'url': 'https://firebase.google.com/docs',
            'by': 'dev',
            'score': 310,
            'descendants': 24,
            'time': 1700000000,
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'base_code': 'INR',
          'time_last_update_utc': 'Live',
          'rates': {'USD': 0.0119, 'EUR': 0.0111},
        }),
        200,
      );
    });
    return RestApiService(client: client);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Registration, Live API feed, Bookmark, Cloud Note & Account flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = SandboxCloudRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      CloudPulseApp(
        repository: repo,
        apiService: buildMockApi(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CloudPulse'), findsOneWidget);

    // Switch to Create Account and test validation.
    await tapVisible(tester, find.text('Create Account'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Create Account'));
    expect(find.text('Please enter your full name.'), findsOneWidget);

    // Register valid user.
    await tester.enterText(find.byType(TextFormField).at(0), 'Test User');
    await tester.enterText(find.byType(TextFormField).at(1), 'test@cloud.dev');
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Create Account'));

    // Lands on Live REST API Hub with mocked story and INR forex strip.
    expect(find.text('Live REST API Hub'), findsOneWidget);
    expect(find.text('Cloud Firestore Best Practices'), findsOneWidget);

    // Bookmark the REST API story.
    await tapVisible(tester, find.byIcon(Icons.bookmark_border).first);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Verify in Bookmarks tab.
    await tapVisible(tester, find.text('Bookmarks'));
    expect(find.text('Cloud Bookmarks'), findsOneWidget);
    expect(find.text('Cloud Firestore Best Practices'), findsOneWidget);

    // Navigate to Notes tab and create a Cloud Note.
    await tapVisible(tester, find.text('Notes'));
    await tapVisible(tester, find.text('New Note').first);
    await tester.enterText(find.byType(TextFormField).at(0), 'REST API Notes');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Parsed JSON payload cleanly.',
    );
    await tapVisible(tester, find.text('Save to Cloud'));
    expect(find.text('REST API Notes'), findsOneWidget);

    // Verify Account & Cloud schema summary.
    await tapVisible(tester, find.text('Account'));
    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('users/{uid}/notes/{noteId}'), findsOneWidget);
  });
}
