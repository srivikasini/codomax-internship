import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Medication schedule slots across the day.
enum MedicationSlot {
  morning('Morning • 08:00 AM', Icons.wb_sunny_outlined),
  afternoon('Afternoon • 01:30 PM', Icons.light_mode_outlined),
  evening('Evening • 06:30 PM', Icons.nights_stay_outlined),
  night('Night • 09:30 PM', Icons.bedtime_outlined);

  const MedicationSlot(this.label, this.icon);
  final String label;
  final IconData icon;

  static MedicationSlot fromString(String? raw) {
    return MedicationSlot.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => MedicationSlot.morning,
    );
  }
}

/// Core Medication & Prescription schedule item.
class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequencyLabel,
    required this.slot,
    required this.prescribedBy,
    required this.stockCount,
    this.takenToday = false,
    this.isActive = true,
    this.isCustom = false,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String dosage;
  final String frequencyLabel;
  final MedicationSlot slot;
  final String prescribedBy;
  final int stockCount;
  final bool takenToday;
  final bool isActive;
  final bool isCustom;
  final DateTime updatedAt;

  Medication copyWith({
    String? name,
    String? dosage,
    String? frequencyLabel,
    MedicationSlot? slot,
    String? prescribedBy,
    int? stockCount,
    bool? takenToday,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Medication(
      id: id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequencyLabel: frequencyLabel ?? this.frequencyLabel,
      slot: slot ?? this.slot,
      prescribedBy: prescribedBy ?? this.prescribedBy,
      stockCount: stockCount ?? this.stockCount,
      takenToday: takenToday ?? this.takenToday,
      isActive: isActive ?? this.isActive,
      isCustom: isCustom,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'frequencyLabel': frequencyLabel,
        'slot': slot.name,
        'prescribedBy': prescribedBy,
        'stockCount': stockCount,
        'takenToday': takenToday,
        'isActive': isActive,
        'isCustom': isCustom,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'] as String? ?? 'med_unknown',
      name: json['name'] as String? ?? 'Medication',
      dosage: json['dosage'] as String? ?? '1 Tablet',
      frequencyLabel: json['frequencyLabel'] as String? ?? 'After food',
      slot: MedicationSlot.fromString(json['slot'] as String?),
      prescribedBy: json['prescribedBy'] as String? ?? 'Attending Physician',
      stockCount: (json['stockCount'] as num?)?.toInt() ?? 10,
      takenToday: json['takenToday'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      isCustom: json['isCustom'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Supported physiological vitals with clinical units.
enum VitalType {
  bloodPressure('Blood Pressure', 'mmHg', Icons.favorite_outline),
  heartRate('Heart Rate', 'BPM', Icons.monitor_heart_outlined),
  glucose('Blood Glucose', 'mg/dL', Icons.water_drop_outlined),
  spo2('Blood Oxygen (SpO₂)', '%', Icons.air_outlined);

  const VitalType(this.label, this.unit, this.icon);
  final String label;
  final String unit;
  final IconData icon;

  static VitalType fromString(String? raw) {
    return VitalType.values.firstWhere(
      (t) => t.name == raw,
      orElse: () => VitalType.bloodPressure,
    );
  }
}

/// Recorded vital measurement with derived clinical range evaluation.
class VitalReading {
  const VitalReading({
    required this.id,
    required this.type,
    required this.primaryValue,
    this.secondaryValue,
    this.note = '',
    required this.recordedAt,
  });

  final String id;
  final VitalType type;
  final double primaryValue;
  final double? secondaryValue;
  final String note;
  final DateTime recordedAt;

  String get formattedValue {
    if (type == VitalType.bloodPressure) {
      final sys = primaryValue.round();
      final dia = (secondaryValue ?? 80).round();
      return '$sys/$dia ${type.unit}';
    }
    return '${primaryValue.round()} ${type.unit}';
  }

  bool get isElevatedAlert {
    switch (type) {
      case VitalType.bloodPressure:
        return primaryValue >= 140 || (secondaryValue ?? 80) >= 90;
      case VitalType.heartRate:
        return primaryValue > 105 || primaryValue < 52;
      case VitalType.glucose:
        return primaryValue > 160 || primaryValue < 65;
      case VitalType.spo2:
        return primaryValue < 94;
    }
  }

  String get clinicalStatus => isElevatedAlert ? 'Attention Needed' : 'Normal Range';

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'primaryValue': primaryValue,
        'secondaryValue': secondaryValue,
        'note': note,
        'recordedAt': recordedAt.toIso8601String(),
      };

  factory VitalReading.fromJson(Map<String, dynamic> json) {
    return VitalReading(
      id: json['id'] as String? ?? 'vit_unknown',
      type: VitalType.fromString(json['type'] as String?),
      primaryValue: (json['primaryValue'] as num?)?.toDouble() ?? 120,
      secondaryValue: (json['secondaryValue'] as num?)?.toDouble(),
      note: json['note'] as String? ?? '',
      recordedAt: DateTime.tryParse(json['recordedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Categories for medical documents stored in the Vault.
enum RecordCategory {
  all('All', Icons.folder_copy_outlined),
  prescription('Prescription', Icons.receipt_long_outlined),
  labReport('Lab Report', Icons.biotech_outlined),
  imaging('Imaging', Icons.medical_information_outlined),
  vaccination('Vaccination', Icons.vaccines_outlined);

  const RecordCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  static List<RecordCategory> get selectable =>
      RecordCategory.values.where((c) => c != RecordCategory.all).toList();

  static RecordCategory fromString(String? raw) {
    return RecordCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => RecordCategory.prescription,
    );
  }
}

/// Scanned medical report, lab result, or prescription record.
class MedicalRecord {
  const MedicalRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.doctorOrLab,
    required this.summary,
    required this.recordedAt,
    this.photoBytes,
    this.photoName,
    this.photoSource,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final RecordCategory category;
  final String doctorOrLab;
  final String summary;
  final DateTime recordedAt;
  final Uint8List? photoBytes;
  final String? photoName;
  final String? photoSource;
  final double? latitude;
  final double? longitude;

  bool get hasAttachment => photoBytes != null && photoBytes!.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'doctorOrLab': doctorOrLab,
        'summary': summary,
        'recordedAt': recordedAt.toIso8601String(),
        'photoBase64': photoBytes != null ? base64Encode(photoBytes!) : null,
        'photoName': photoName,
        'photoSource': photoSource,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory MedicalRecord.fromJson(Map<String, dynamic> json) {
    final rawB64 = json['photoBase64'] as String?;
    Uint8List? bytes;
    if (rawB64 != null && rawB64.isNotEmpty) {
      try {
        bytes = base64Decode(rawB64);
      } catch (_) {
        bytes = null;
      }
    }
    return MedicalRecord(
      id: json['id'] as String? ?? 'rec_unknown',
      title: json['title'] as String? ?? 'Medical Record',
      category: RecordCategory.fromString(json['category'] as String?),
      doctorOrLab: json['doctorOrLab'] as String? ?? 'Verified Clinic',
      summary: json['summary'] as String? ?? '',
      recordedAt: DateTime.tryParse(json['recordedAt'] as String? ?? '') ??
          DateTime.now(),
      photoBytes: bytes,
      photoName: json['photoName'] as String?,
      photoSource: json['photoSource'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }
}

/// Clinic / pharmacy directory entry with GPS coordinates.
class ClinicLocation {
  const ClinicLocation({
    required this.id,
    required this.name,
    required this.specialty,
    required this.address,
    required this.phone,
    required this.latitude,
    required this.longitude,
    this.isEmergencyReady = false,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String specialty;
  final String address;
  final String phone;
  final double latitude;
  final double longitude;
  final bool isEmergencyReady;
  final bool isCustom;

  String get formattedCoords =>
      '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'specialty': specialty,
        'address': address,
        'phone': phone,
        'latitude': latitude,
        'longitude': longitude,
        'isEmergencyReady': isEmergencyReady,
        'isCustom': isCustom,
      };

  factory ClinicLocation.fromJson(Map<String, dynamic> json) {
    return ClinicLocation(
      id: json['id'] as String? ?? 'clinic_unknown',
      name: json['name'] as String? ?? 'Health Clinic',
      specialty: json['specialty'] as String? ?? 'General Care',
      address: json['address'] as String? ?? 'City Care Hub',
      phone: json['phone'] as String? ?? '+91 44 2815 0000',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 13.0827,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 80.2707,
      isEmergencyReady: json['isEmergencyReady'] as bool? ?? false,
      isCustom: json['isCustom'] as bool? ?? false,
    );
  }
}

/// Authenticated user session metadata across Firebase Live or Local Sandbox.
class UserSession {
  const UserSession({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.bloodGroup,
    required this.emergencyContact,
    required this.isFirebaseLive,
  });

  final String uid;
  final String displayName;
  final String email;
  final String bloodGroup;
  final String emergencyContact;
  final bool isFirebaseLive;

  UserSession copyWith({
    String? displayName,
    String? bloodGroup,
    String? emergencyContact,
  }) {
    return UserSession(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      isFirebaseLive: isFirebaseLive,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'bloodGroup': bloodGroup,
        'emergencyContact': emergencyContact,
        'isFirebaseLive': isFirebaseLive,
      };

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      uid: json['uid'] as String? ?? 'sandbox_uid',
      displayName: json['displayName'] as String? ?? 'CareVault User',
      email: json['email'] as String? ?? 'patient@carevault.app',
      bloodGroup: json['bloodGroup'] as String? ?? 'O+',
      emergencyContact: json['emergencyContact'] as String? ?? '+91 98400 11223',
      isFirebaseLive: json['isFirebaseLive'] as bool? ?? false,
    );
  }
}

/// Live health tip payload fetched via REST API or offline clinical cache.
class HealthAdvisory {
  const HealthAdvisory({
    required this.id,
    required this.advice,
    required this.sourceLabel,
    required this.isLiveApi,
    required this.rawJson,
    required this.fetchedAt,
  });

  final int id;
  final String advice;
  final String sourceLabel;
  final bool isLiveApi;
  final String rawJson;
  final DateTime fetchedAt;
}

/// Audit log entry emitted whenever CareVault mutates state or syncs.
class StoreActionLog {
  const StoreActionLog({
    required this.action,
    required this.detail,
    required this.timestamp,
  });

  final String action;
  final String detail;
  final DateTime timestamp;
}
