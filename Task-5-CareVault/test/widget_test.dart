import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:carevault_app/app/carevault_app.dart';
import 'package:carevault_app/services/hardware_bridge.dart';

class _TestHardwareAdapter implements HardwarePlatformAdapter {
  @override
  bool get isWebHardwareAvailable => false;

  @override
  DevicePermissionState get notificationPermissionState =>
      DevicePermissionState.prompt;

  @override
  Future<DeviceLocation> getCurrentLocation() async {
    return DeviceLocation(
      latitude: 13.0827,
      longitude: 80.2707,
      accuracyMeters: 12,
      label: 'Chennai Central Test Fix',
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<PickedPhoto?> pickImage({required bool preferCamera}) async {
    return PickedPhoto(
      bytes: Uint8List.fromList([137, 80, 78, 71]),
      fileName: 'rx_capture.png',
      sourceLabel: preferCamera ? 'Camera Scan' : 'Gallery',
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<DevicePermissionState> requestNotificationPermission() async =>
      DevicePermissionState.granted;

  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Full CareVault capstone user journey',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mockClient = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'slip': {'id': 9, 'advice': 'Drink water before each medication.'}
        }),
        200,
      ),
    );

    await tester.pumpWidget(
      CareVaultApp(
        attachProfiler: false,
        installErrorHandlers: false,
        httpClient: mockClient,
        hardwareAdapter: _TestHardwareAdapter(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Auth screen -> Instant Demo Login.
    expect(find.text('CareVault Dev'), findsOneWidget);
    await tapVisible(tester, find.text('Instant Demo Login (Sandbox)'));
    expect(find.text('Hello, Srivikasini Velavan'), findsOneWidget);

    // 2. Dashboard -> Log a Vital reading.
    await tapVisible(tester, find.text('Log Vital'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Systolic (mmHg) *'),
      '128',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Diastolic (mmHg) *'),
      '82',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save Reading'));
    expect(find.text('128/82 mmHg'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 3. Meds tab -> Add a new medication.
    await tapVisible(tester, find.text('Meds'));
    expect(find.text('Meds & Prescriptions'), findsOneWidget);
    await tapVisible(tester, find.text('Add Med'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Medicine Name *'),
      'Calcium Citrate',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dosage *'),
      '500 mg • 1 Tablet',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save Med'));
    expect(find.text('Calcium Citrate'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 4. Vault tab -> Camera Scanner screen -> Capture Camera & Save record.
    await tapVisible(tester, find.text('Vault'));
    await tapVisible(tester, find.text('Scan Record'));
    expect(find.text('Scan & Digitize Medical Record'), findsOneWidget);
    await tapVisible(tester, find.text('Capture Camera'));
    expect(find.textContaining('rx_capture.png'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Document Title *'),
      'Orthopedic Prescription',
    );
    await tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Save to Health Vault'),
    );
    expect(find.text('Orthopedic Prescription'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 5. Clinics tab -> Add Clinic, open Diagnostics & verify Sign Out.
    await tapVisible(tester, find.text('Clinics'));
    await tapVisible(tester, find.text('Add Clinic'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Clinic Name *'),
      'Velachery Health Hub',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street / Area *'),
      'Bypass Road, Velachery',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save Clinic'));
    expect(find.text('Velachery Health Hub'), findsOneWidget);

    await tapVisible(tester, find.text('Diagnostics & Profiler'));
    expect(find.text('System Diagnostics & Profiling'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Simulate Error'), 300);
    await tapVisible(tester, find.text('Simulate Error'));
    expect(find.text('Global Error Boundary (1)'), findsOneWidget);
  });
}
