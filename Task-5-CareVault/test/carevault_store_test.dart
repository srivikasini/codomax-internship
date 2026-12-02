import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:carevault_app/config/app_config.dart';
import 'package:carevault_app/models/carevault_models.dart';
import 'package:carevault_app/services/error_telemetry_service.dart';
import 'package:carevault_app/services/hardware_bridge.dart';
import 'package:carevault_app/services/health_tip_service.dart';
import 'package:carevault_app/services/local_health_database.dart';
import 'package:carevault_app/services/sandbox_cloud_repository.dart';
import 'package:carevault_app/state/carevault_store.dart';

class _FakeHardwareAdapter implements HardwarePlatformAdapter {
  bool failGps = false;
  int notificationsSent = 0;

  @override
  bool get isWebHardwareAvailable => true;

  @override
  DevicePermissionState get notificationPermissionState =>
      DevicePermissionState.prompt;

  @override
  Future<DeviceLocation> getCurrentLocation() async {
    if (failGps) throw StateError('Location permission denied');
    return DeviceLocation(
      latitude: 13.0827,
      longitude: 80.2707,
      accuracyMeters: 10,
      label: 'Chennai GPS Fix',
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<PickedPhoto?> pickImage({required bool preferCamera}) async {
    return PickedPhoto(
      bytes: Uint8List.fromList([137, 80, 78, 71]),
      fileName: preferCamera ? 'rx_scan.png' : 'lab_pdf.png',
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
  }) async {
    notificationsSent++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CareVaultStore, Local DB, Auth & Hardware', () {
    test('authenticates, seeds local DB, and syncs CRUD across restarts',
        () async {
      final hardware = _FakeHardwareAdapter();
      final telemetry = ErrorTelemetryService();
      final tipClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'slip': {'id': 42, 'advice': 'Walk 20 minutes after meals.'}
          }),
          200,
        ),
      );

      final store = CareVaultStore(
        config: AppConfig.fromDartDefines(),
        cloudRepository: SandboxCloudRepository(),
        localDatabase: LocalHealthDatabase(),
        errorTelemetry: telemetry,
        hardwareAdapter: hardware,
        healthTipService: HealthTipService(client: tipClient),
      );

      await store.initialize();
      expect(store.advisory?.isLiveApi, isTrue);
      expect(store.advisory?.advice, 'Walk 20 minutes after meals.');

      await store.signUp(
        displayName: 'Srivikasini',
        email: 'srivi@carevault.app',
        password: 'password123',
        bloodGroup: 'B+',
        emergencyContact: '+91 98400 77889',
      );
      expect(store.isAuthenticated, isTrue);
      expect(store.medications.length, 4);

      // Add custom medication & log dose taken
      final med = await store.addMedication(
        name: 'Zincovit',
        dosage: '1 Tablet',
        frequencyLabel: 'After Lunch',
        slot: MedicationSlot.afternoon,
        prescribedBy: 'Dr. Anand',
        stockCount: 10,
      );
      await store.toggleDoseTaken(med.id);
      final updatedMed = store.medications.firstWhere((m) => m.id == med.id);
      expect(updatedMed.takenToday, isTrue);
      expect(updatedMed.stockCount, 9);
      expect(hardware.notificationsSent, 1);

      // Add elevated BP vital and custom clinic
      final alertVital = await store.addVitalReading(
        type: VitalType.bloodPressure,
        primaryValue: 148,
        secondaryValue: 94,
        note: 'Evening check',
      );
      expect(alertVital.isElevatedAlert, isTrue);

      await store.addCustomClinic(
        name: 'Adyar Specialty Care',
        specialty: 'Cardiology',
        address: '12 LB Road, Adyar',
        phone: '+91 44 2441 0011',
        isEmergencyReady: true,
      );

      // Restore session into a fresh store instance to confirm persistence
      final reloaded = CareVaultStore(
        config: AppConfig.fromDartDefines(),
        cloudRepository: SandboxCloudRepository(),
        localDatabase: LocalHealthDatabase(),
        errorTelemetry: telemetry,
        hardwareAdapter: hardware,
        healthTipService: HealthTipService(client: tipClient),
      );
      await reloaded.initialize();
      expect(reloaded.isAuthenticated, isTrue);
      expect(reloaded.medications.any((m) => m.name == 'Zincovit'), isTrue);
      expect(
        reloaded.clinics.any((c) => c.name == 'Adyar Specialty Care'),
        isTrue,
      );
    });

    test('handles camera scan, GPS failure telemetry, and deletion', () async {
      final hardware = _FakeHardwareAdapter()..failGps = true;
      final telemetry = ErrorTelemetryService();
      final store = CareVaultStore(
        config: AppConfig.fromDartDefines(),
        cloudRepository: SandboxCloudRepository(),
        localDatabase: LocalHealthDatabase(),
        errorTelemetry: telemetry,
        hardwareAdapter: hardware,
        healthTipService: HealthTipService(
          client: MockClient((_) async => http.Response('{}', 500)),
        ),
      );

      await store.initialize();
      expect(store.advisory?.isLiveApi, isFalse);

      await store.signInDemo();
      final err = await store.detectLiveGps();
      expect(err, isNotNull);
      expect(store.locationPermission, DevicePermissionState.denied);
      expect(telemetry.errorCount, 1);

      final scan = await store.captureOrPickScan(fromCamera: true);
      expect(scan, isNotNull);
      final rec = await store.addMedicalRecord(
        title: 'Prescription Scan',
        category: RecordCategory.prescription,
        doctorOrLab: 'City Hospital',
        summary: 'Antibiotic 5-day course',
        attachment: scan,
      );
      expect(rec.photoName, 'rx_scan.png');
      expect(store.records.any((r) => r.id == rec.id), isTrue);

      await store.deleteMedicalRecord(rec.id);
      expect(store.records.any((r) => r.id == rec.id), isFalse);
    });
  });
}
