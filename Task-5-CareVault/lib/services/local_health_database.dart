import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/carevault_models.dart';

/// Persisted snapshot bundle stored locally per authenticated user UID.
class LocalHealthBundle {
  const LocalHealthBundle({
    required this.medications,
    required this.vitals,
    required this.records,
    required this.clinics,
  });

  final List<Medication> medications;
  final List<VitalReading> vitals;
  final List<MedicalRecord> records;
  final List<ClinicLocation> clinics;
}

/// Local versioned JSON database layer backed by SharedPreferences.
class LocalHealthDatabase {
  static const _prefix = 'carevault_local_db_v1_';

  Future<LocalHealthBundle> loadOrSeed(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$uid');
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final meds = (decoded['medications'] as List<dynamic>? ?? [])
            .map((e) => Medication.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final vitals = (decoded['vitals'] as List<dynamic>? ?? [])
            .map((e) => VitalReading.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final records = (decoded['records'] as List<dynamic>? ?? [])
            .map((e) => MedicalRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final clinics = (decoded['clinics'] as List<dynamic>? ?? [])
            .map((e) => ClinicLocation.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        return LocalHealthBundle(
          medications: meds,
          vitals: vitals,
          records: records,
          clinics: clinics.isEmpty ? defaultClinics() : clinics,
        );
      } catch (_) {
        // Fallback cleanly to clinical seed bundle if local cache was corrupted.
      }
    }

    final seeded = LocalHealthBundle(
      medications: defaultMedications(),
      vitals: defaultVitals(),
      records: defaultRecords(),
      clinics: defaultClinics(),
    );
    await saveBundle(uid, seeded);
    return seeded;
  }

  Future<void> saveBundle(String uid, LocalHealthBundle bundle) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'schemaVersion': 1,
      'updatedAt': DateTime.now().toIso8601String(),
      'medications': bundle.medications.map((m) => m.toJson()).toList(),
      'vitals': bundle.vitals.map((v) => v.toJson()).toList(),
      'records': bundle.records.map((r) => r.toJson()).toList(),
      'clinics': bundle.clinics.map((c) => c.toJson()).toList(),
    };
    await prefs.setString('$_prefix$uid', jsonEncode(payload));
  }

  static List<Medication> defaultMedications() {
    final now = DateTime.now();
    return [
      Medication(
        id: 'med_1',
        name: 'Metformin ER',
        dosage: '500 mg • 1 Tablet',
        frequencyLabel: 'After Breakfast',
        slot: MedicationSlot.morning,
        prescribedBy: 'Dr. Kavitha Nair',
        stockCount: 24,
        takenToday: true,
        updatedAt: now,
      ),
      Medication(
        id: 'med_2',
        name: 'Vitamin D3 + K2',
        dosage: '2000 IU • 1 Softgel',
        frequencyLabel: 'After Lunch',
        slot: MedicationSlot.afternoon,
        prescribedBy: 'Dr. Arvind Raman',
        stockCount: 18,
        takenToday: false,
        updatedAt: now,
      ),
      Medication(
        id: 'med_3',
        name: 'Atorvastatin',
        dosage: '10 mg • 1 Tablet',
        frequencyLabel: 'Before Sleep',
        slot: MedicationSlot.night,
        prescribedBy: 'Dr. Kavitha Nair',
        stockCount: 15,
        takenToday: false,
        updatedAt: now,
      ),
      Medication(
        id: 'med_4',
        name: 'Omega-3 Fish Oil',
        dosage: '1000 mg • 1 Capsule',
        frequencyLabel: 'Evening Meal',
        slot: MedicationSlot.evening,
        prescribedBy: 'Dr. Priya Subramanian',
        stockCount: 30,
        takenToday: false,
        updatedAt: now,
      ),
    ];
  }

  static List<VitalReading> defaultVitals() {
    final now = DateTime.now();
    return [
      VitalReading(
        id: 'vit_1',
        type: VitalType.bloodPressure,
        primaryValue: 118,
        secondaryValue: 78,
        note: 'Morning resting reading',
        recordedAt: now.subtract(const Duration(hours: 2)),
      ),
      VitalReading(
        id: 'vit_2',
        type: VitalType.heartRate,
        primaryValue: 74,
        note: 'Resting pulse post walk',
        recordedAt: now.subtract(const Duration(hours: 5)),
      ),
      VitalReading(
        id: 'vit_3',
        type: VitalType.glucose,
        primaryValue: 104,
        note: 'Fasting morning test',
        recordedAt: now.subtract(const Duration(days: 1)),
      ),
      VitalReading(
        id: 'vit_4',
        type: VitalType.spo2,
        primaryValue: 98,
        note: 'Pulse oximeter spot check',
        recordedAt: now.subtract(const Duration(days: 2)),
      ),
      VitalReading(
        id: 'vit_5',
        type: VitalType.bloodPressure,
        primaryValue: 122,
        secondaryValue: 80,
        note: 'Prior evening baseline',
        recordedAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }

  static List<MedicalRecord> defaultRecords() {
    final now = DateTime.now();
    return [
      MedicalRecord(
        id: 'rec_1',
        title: 'Quarterly Metabolic & Thyroid Panel',
        category: RecordCategory.labReport,
        doctorOrLab: 'Apollo Diagnostics, Adyar',
        summary: 'HbA1c 5.6% (Target), TSH 2.4 mIU/L, Lipid profile normal.',
        recordedAt: now.subtract(const Duration(days: 4)),
        latitude: 13.0012,
        longitude: 80.2565,
      ),
      MedicalRecord(
        id: 'rec_2',
        title: 'Endocrinology Follow-Up Prescription',
        category: RecordCategory.prescription,
        doctorOrLab: 'Dr. Kavitha Nair (MD)',
        summary: 'Continue Metformin ER 500 mg & Vitamin D3 for 90 days.',
        recordedAt: now.subtract(const Duration(days: 12)),
        latitude: 13.0418,
        longitude: 80.2341,
      ),
    ];
  }

  static List<ClinicLocation> defaultClinics() {
    return const [
      ClinicLocation(
        id: 'clinic_1',
        name: 'Apollo Speciality Clinic — T. Nagar',
        specialty: 'Internal Medicine & Diagnostics',
        address: '14 North Usman Rd, T. Nagar, Chennai',
        phone: '+91 44 2815 9000',
        latitude: 13.0418,
        longitude: 80.2341,
        isEmergencyReady: true,
      ),
      ClinicLocation(
        id: 'clinic_2',
        name: 'MedPlus 24x7 Pharmacy — Indiranagar',
        specialty: '24/7 Pharmacy & Cold-Chain Meds',
        address: '100 Feet Rd, Indiranagar, Bengaluru',
        phone: '+91 80 4123 7788',
        latitude: 12.9784,
        longitude: 77.6408,
      ),
      ClinicLocation(
        id: 'clinic_3',
        name: 'Kaveri Diagnostic Lab — Anna Nagar',
        specialty: 'Pathology & Radiology Hub',
        address: '2nd Avenue, Anna Nagar, Chennai',
        phone: '+91 44 2621 3344',
        latitude: 13.0850,
        longitude: 80.2101,
      ),
    ];
  }
}
