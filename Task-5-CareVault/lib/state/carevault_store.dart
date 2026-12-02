import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/carevault_models.dart';
import '../services/cloud_repository.dart';
import '../services/error_telemetry_service.dart';
import '../services/hardware_bridge.dart';
import '../services/health_tip_service.dart';
import '../services/local_health_database.dart';

/// Central reactive application store orchestrating auth, local DB, cloud sync & hardware.
class CareVaultStore extends ChangeNotifier {
  CareVaultStore({
    required this.config,
    required this.cloudRepository,
    required this.localDatabase,
    required this.errorTelemetry,
    required this.hardwareAdapter,
    required this.healthTipService,
  }) : _notificationPermission = hardwareAdapter.notificationPermissionState;

  final AppConfig config;
  final CloudRepository cloudRepository;
  final LocalHealthDatabase localDatabase;
  final ErrorTelemetryService errorTelemetry;
  final HardwarePlatformAdapter hardwareAdapter;
  final HealthTipService healthTipService;

  UserSession? _session;
  bool _initialized = false;
  bool _isSyncing = false;
  bool _isDetectingGps = false;
  bool _isFetchingTip = false;
  DateTime? _lastSyncedAt;

  final List<Medication> _medications = [];
  final List<VitalReading> _vitals = [];
  final List<MedicalRecord> _records = [];
  final List<ClinicLocation> _clinics = [];
  final List<StoreActionLog> _actionLogs = [];

  RecordCategory _selectedRecordFilter = RecordCategory.all;
  String _recordSearch = '';
  HealthAdvisory? _advisory;
  int _tipCycle = 0;

  DeviceLocation _currentLocation = DeviceLocation(
    latitude: 13.0418,
    longitude: 80.2341,
    accuracyMeters: 20,
    label: 'T. Nagar, Chennai',
    capturedAt: DateTime.now(),
  );
  DevicePermissionState _locationPermission = DevicePermissionState.prompt;
  DevicePermissionState _cameraPermission = DevicePermissionState.prompt;
  DevicePermissionState _galleryPermission = DevicePermissionState.prompt;
  DevicePermissionState _notificationPermission;

  int _idSeed = 0;

  bool get isInitialized => _initialized;
  bool get isAuthenticated => _session != null;
  UserSession? get session => _session;
  bool get isSyncing => _isSyncing;
  bool get isDetectingGps => _isDetectingGps;
  bool get isFetchingTip => _isFetchingTip;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  UnmodifiableListView<Medication> get medications =>
      UnmodifiableListView(_medications);
  UnmodifiableListView<VitalReading> get vitals =>
      UnmodifiableListView(_vitals);
  UnmodifiableListView<MedicalRecord> get records =>
      UnmodifiableListView(_records);
  UnmodifiableListView<ClinicLocation> get clinics =>
      UnmodifiableListView(_clinics);
  UnmodifiableListView<StoreActionLog> get actionLogs =>
      UnmodifiableListView(_actionLogs);

  RecordCategory get selectedRecordFilter => _selectedRecordFilter;
  String get recordSearch => _recordSearch;
  HealthAdvisory? get advisory => _advisory;

  DeviceLocation get currentLocation => _currentLocation;
  DevicePermissionState get locationPermission => _locationPermission;
  DevicePermissionState get cameraPermission => _cameraPermission;
  DevicePermissionState get galleryPermission => _galleryPermission;
  DevicePermissionState get notificationPermission => _notificationPermission;

  int get takenMedsCount =>
      _medications.where((m) => m.isActive && m.takenToday).length;
  int get activeMedsCount => _medications.where((m) => m.isActive).length;

  Medication? get nextDueMedication {
    for (final med in _medications) {
      if (med.isActive && !med.takenToday) return med;
    }
    return _medications.isNotEmpty ? _medications.first : null;
  }

  VitalReading? get latestBloodPressure {
    for (final v in _vitals) {
      if (v.type == VitalType.bloodPressure) return v;
    }
    return null;
  }

  List<VitalReading> get bpSeries => _vitals
      .where((v) => v.type == VitalType.bloodPressure)
      .toList()
      .reversed
      .toList();

  List<MedicalRecord> get filteredRecords {
    final query = _recordSearch.trim().toLowerCase();
    return _records.where((r) {
      if (_selectedRecordFilter != RecordCategory.all &&
          r.category != _selectedRecordFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return r.title.toLowerCase().contains(query) ||
          r.doctorOrLab.toLowerCase().contains(query) ||
          r.summary.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    final restored = await cloudRepository.restoreSession();
    if (restored != null) {
      await _hydrateUserWorkspace(restored);
    }
    await refreshHealthAdvisory();
    _initialized = true;
    notifyListeners();
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final user = await cloudRepository.signIn(email: email, password: password);
    await _hydrateUserWorkspace(user);
    _recordAction('AUTH_SIGN_IN', '${user.email} (${cloudRepository.backendLabel})');
    notifyListeners();
  }

  Future<void> signUp({
    required String displayName,
    required String email,
    required String password,
    required String bloodGroup,
    required String emergencyContact,
  }) async {
    final user = await cloudRepository.signUp(
      displayName: displayName,
      email: email,
      password: password,
      bloodGroup: bloodGroup,
      emergencyContact: emergencyContact,
    );
    await _hydrateUserWorkspace(user);
    _recordAction('AUTH_SIGN_UP', '${user.displayName} (${user.uid})');
    notifyListeners();
  }

  Future<void> signInDemo() async {
    final user = await cloudRepository.signInDemo();
    await _hydrateUserWorkspace(user);
    _recordAction('AUTH_DEMO_LOGIN', user.email);
    notifyListeners();
  }

  Future<void> resetPassword(String email) async {
    await cloudRepository.resetPassword(email);
    _recordAction('AUTH_RESET_PASSWORD', email.trim());
  }

  Future<void> signOut() async {
    await cloudRepository.signOut();
    _session = null;
    _medications.clear();
    _vitals.clear();
    _records.clear();
    _clinics.clear();
    _recordAction('AUTH_SIGN_OUT', 'Cleared active session');
    notifyListeners();
  }

  Future<void> _hydrateUserWorkspace(UserSession user) async {
    _session = user;
    final bundle = await localDatabase.loadOrSeed(user.uid);
    _medications
      ..clear()
      ..addAll(bundle.medications);
    _vitals
      ..clear()
      ..addAll(bundle.vitals);
    _records
      ..clear()
      ..addAll(bundle.records);
    _clinics
      ..clear()
      ..addAll(bundle.clinics);
  }

  Future<void> _persistLocalAndSync({bool syncCloud = true}) async {
    final user = _session;
    if (user == null) return;
    final bundle = LocalHealthBundle(
      medications: _medications,
      vitals: _vitals,
      records: _records,
      clinics: _clinics,
    );
    await localDatabase.saveBundle(user.uid, bundle);

    if (syncCloud) {
      _isSyncing = true;
      notifyListeners();
      try {
        await cloudRepository.pushSnapshot(
          uid: user.uid,
          profile: user,
          medications: _medications,
          vitals: _vitals,
          records: _records,
          clinics: _clinics,
        );
        _lastSyncedAt = DateTime.now();
      } catch (e) {
        errorTelemetry.recordError('CloudSync', e.toString());
      } finally {
        _isSyncing = false;
        notifyListeners();
      }
    }
  }

  // -------------------- Medications CRUD --------------------

  Future<Medication> addMedication({
    required String name,
    required String dosage,
    required String frequencyLabel,
    required MedicationSlot slot,
    required String prescribedBy,
    required int stockCount,
  }) async {
    final med = Medication(
      id: _nextId('med'),
      name: name.trim(),
      dosage: dosage.trim(),
      frequencyLabel: frequencyLabel.trim().isEmpty
          ? 'After meals'
          : frequencyLabel.trim(),
      slot: slot,
      prescribedBy: prescribedBy.trim().isEmpty
          ? 'Attending Physician'
          : prescribedBy.trim(),
      stockCount: stockCount,
      takenToday: false,
      isActive: true,
      isCustom: true,
      updatedAt: DateTime.now(),
    );
    _medications.insert(0, med);
    _recordAction('ADD_MEDICATION', '${med.name} (${med.dosage})');
    notifyListeners();
    await _persistLocalAndSync();
    return med;
  }

  Future<void> toggleDoseTaken(String medId) async {
    final idx = _medications.indexWhere((m) => m.id == medId);
    if (idx < 0) return;
    final current = _medications[idx];
    final nextTaken = !current.takenToday;
    final nextStock = nextTaken && current.stockCount > 0
        ? current.stockCount - 1
        : (!nextTaken ? current.stockCount + 1 : current.stockCount);
    _medications[idx] = current.copyWith(
      takenToday: nextTaken,
      stockCount: nextStock,
      updatedAt: DateTime.now(),
    );
    _recordAction(
      nextTaken ? 'DOSE_TAKEN' : 'DOSE_UNDONE',
      '${current.name} (Stock: $nextStock)',
    );
    notifyListeners();
    await _persistLocalAndSync();
    if (nextTaken) {
      await hardwareAdapter.showSystemNotification(
        title: 'CareVault Dose Logged',
        body: '${current.name} (${current.dosage}) marked as taken.',
      );
    }
  }

  Future<void> toggleMedicationActive(String medId) async {
    final idx = _medications.indexWhere((m) => m.id == medId);
    if (idx < 0) return;
    final current = _medications[idx];
    final nextActive = !current.isActive;
    _medications[idx] = current.copyWith(
      isActive: nextActive,
      takenToday: nextActive ? current.takenToday : false,
      updatedAt: DateTime.now(),
    );
    _recordAction(
      nextActive ? 'RESUME_MED' : 'PAUSE_MED',
      current.name,
    );
    notifyListeners();
    await _persistLocalAndSync();
  }

  Future<void> deleteMedication(String medId) async {
    final idx = _medications.indexWhere((m) => m.id == medId);
    if (idx < 0) return;
    final removed = _medications.removeAt(idx);
    _recordAction('DELETE_MEDICATION', removed.name);
    notifyListeners();
    await _persistLocalAndSync();
  }

  Future<void> restoreDefaultMedications() async {
    final defaults = LocalHealthDatabase.defaultMedications();
    final existingIds = _medications.map((m) => m.id).toSet();
    for (final med in defaults) {
      if (!existingIds.contains(med.id)) {
        _medications.add(med);
      }
    }
    _recordAction('RESTORE_MEDS', 'Restored default prescriptions');
    notifyListeners();
    await _persistLocalAndSync();
  }

  Future<void> sendDoseReminderNotification(Medication med) async {
    _notificationPermission =
        await hardwareAdapter.requestNotificationPermission();
    await hardwareAdapter.showSystemNotification(
      title: 'CareVault Reminder: ${med.name}',
      body: 'Scheduled for ${med.slot.label} — ${med.dosage}',
    );
    _recordAction('DOSE_REMINDER_SENT', med.name);
    notifyListeners();
  }

  // -------------------- Vitals CRUD --------------------

  Future<VitalReading> addVitalReading({
    required VitalType type,
    required double primaryValue,
    double? secondaryValue,
    String note = '',
  }) async {
    final reading = VitalReading(
      id: _nextId('vit'),
      type: type,
      primaryValue: primaryValue,
      secondaryValue: secondaryValue,
      note: note.trim(),
      recordedAt: DateTime.now(),
    );
    _vitals.insert(0, reading);
    _recordAction('ADD_VITAL', '${type.label}: ${reading.formattedValue}');
    notifyListeners();
    await _persistLocalAndSync();
    return reading;
  }

  Future<void> deleteVitalReading(String vitalId) async {
    _vitals.removeWhere((v) => v.id == vitalId);
    _recordAction('DELETE_VITAL', vitalId);
    notifyListeners();
    await _persistLocalAndSync();
  }

  // -------------------- Medical Records & Camera Vault --------------------

  void setRecordFilter(RecordCategory category) {
    _selectedRecordFilter = category;
    notifyListeners();
  }

  void setRecordSearch(String query) {
    _recordSearch = query;
    notifyListeners();
  }

  Future<PickedPhoto?> captureOrPickScan({required bool fromCamera}) async {
    try {
      final photo = await hardwareAdapter.pickImage(preferCamera: fromCamera);
      if (fromCamera) {
        _cameraPermission = photo != null
            ? DevicePermissionState.granted
            : DevicePermissionState.prompt;
      } else {
        _galleryPermission = photo != null
            ? DevicePermissionState.granted
            : DevicePermissionState.prompt;
      }
      if (photo != null) {
        _recordAction(
          fromCamera ? 'SCAN_CAMERA' : 'PICK_GALLERY',
          photo.fileName,
        );
      }
      notifyListeners();
      return photo;
    } catch (e) {
      if (fromCamera) {
        _cameraPermission = DevicePermissionState.denied;
      } else {
        _galleryPermission = DevicePermissionState.denied;
      }
      errorTelemetry.recordError('CameraOrGallery', e.toString());
      notifyListeners();
      return null;
    }
  }

  Future<MedicalRecord> addMedicalRecord({
    required String title,
    required RecordCategory category,
    required String doctorOrLab,
    required String summary,
    PickedPhoto? attachment,
  }) async {
    final record = MedicalRecord(
      id: _nextId('rec'),
      title: title.trim(),
      category: category,
      doctorOrLab: doctorOrLab.trim().isEmpty
          ? 'CareVault Clinic Scan'
          : doctorOrLab.trim(),
      summary: summary.trim().isEmpty
          ? 'Digitized and stored in offline Health Vault.'
          : summary.trim(),
      recordedAt: DateTime.now(),
      photoBytes: attachment?.bytes,
      photoName: attachment?.fileName,
      photoSource: attachment?.sourceLabel,
      latitude: _currentLocation.latitude,
      longitude: _currentLocation.longitude,
    );
    _records.insert(0, record);
    _recordAction('ADD_RECORD', '${record.title} (${record.category.label})');
    notifyListeners();
    await _persistLocalAndSync();
    return record;
  }

  Future<void> deleteMedicalRecord(String recordId) async {
    _records.removeWhere((r) => r.id == recordId);
    _recordAction('DELETE_RECORD', recordId);
    notifyListeners();
    await _persistLocalAndSync();
  }

  // -------------------- GPS & Clinics Directory --------------------

  Future<String?> detectLiveGps() async {
    _isDetectingGps = true;
    notifyListeners();
    try {
      final loc = await hardwareAdapter.getCurrentLocation();
      _currentLocation = loc;
      _locationPermission = DevicePermissionState.granted;
      _recordAction('GPS_DETECTED', loc.formattedCoords);
      return null;
    } catch (e) {
      _locationPermission = DevicePermissionState.denied;
      final msg = e.toString();
      errorTelemetry.recordError('Geolocation', msg);
      return msg;
    } finally {
      _isDetectingGps = false;
      notifyListeners();
    }
  }

  Future<ClinicLocation> addCustomClinic({
    required String name,
    required String specialty,
    required String address,
    required String phone,
    bool isEmergencyReady = false,
  }) async {
    final clinic = ClinicLocation(
      id: _nextId('clinic'),
      name: name.trim(),
      specialty: specialty.trim().isEmpty ? 'General Care' : specialty.trim(),
      address: address.trim(),
      phone: phone.trim().isEmpty ? '+91 98400 00000' : phone.trim(),
      latitude: _currentLocation.latitude,
      longitude: _currentLocation.longitude,
      isEmergencyReady: isEmergencyReady,
      isCustom: true,
    );
    _clinics.insert(0, clinic);
    _recordAction('ADD_CLINIC', clinic.name);
    notifyListeners();
    await _persistLocalAndSync();
    return clinic;
  }

  Future<void> deleteClinic(String clinicId) async {
    _clinics.removeWhere((c) => c.id == clinicId);
    _recordAction('DELETE_CLINIC', clinicId);
    notifyListeners();
    await _persistLocalAndSync();
  }

  // -------------------- REST API Health Advisory --------------------

  Future<void> refreshHealthAdvisory() async {
    _isFetchingTip = true;
    notifyListeners();
    _advisory = await healthTipService.fetchDailyAdvisory(
      fallbackIndex: _tipCycle++,
    );
    _isFetchingTip = false;
    notifyListeners();
  }

  Future<void> requestNotificationAccess() async {
    _notificationPermission =
        await hardwareAdapter.requestNotificationPermission();
    if (_notificationPermission == DevicePermissionState.granted) {
      await hardwareAdapter.showSystemNotification(
        title: 'CareVault Alerts Enabled',
        body: 'Medication & vitals reminders are active.',
      );
    }
    _recordAction('PERMISSION_NOTIF', _notificationPermission.label);
    notifyListeners();
  }

  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${++_idSeed}';

  void _recordAction(String action, String detail) {
    _actionLogs.insert(
      0,
      StoreActionLog(action: action, detail: detail, timestamp: DateTime.now()),
    );
    if (_actionLogs.length > 40) {
      _actionLogs.removeLast();
    }
  }
}
