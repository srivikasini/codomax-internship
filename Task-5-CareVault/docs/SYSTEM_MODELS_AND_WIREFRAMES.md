# CareVault — System Models, ER Schema & UI Wireframes

## 1. Entity-Relationship Model

```mermaid
erDiagram
    USER_SESSION ||--o{ MEDICATION : owns
    USER_SESSION ||--o{ VITAL_READING : logs
    USER_SESSION ||--o{ MEDICAL_RECORD : stores
    USER_SESSION ||--o{ CLINIC_LOCATION : saves

    USER_SESSION {
        string uid PK
        string displayName
        string email
        string bloodGroup
        string emergencyContact
        bool isFirebaseLive
    }

    MEDICATION {
        string id PK
        string name
        string dosage
        string frequencyLabel
        string slot
        string prescribedBy
        int stockCount
        bool takenToday
        bool isActive
        bool isCustom
        datetime updatedAt
    }

    VITAL_READING {
        string id PK
        string type
        double primaryValue
        double secondaryValue
        string note
        datetime recordedAt
    }

    MEDICAL_RECORD {
        string id PK
        string title
        string category
        string doctorOrLab
        string summary
        datetime recordedAt
        string photoName
        string photoSource
        double latitude
        double longitude
    }

    CLINIC_LOCATION {
        string id PK
        string name
        string specialty
        string address
        string phone
        double latitude
        double longitude
        bool isEmergencyReady
        bool isCustom
    }
```

---

## 2. Domain Model Specifications

| Model | Purpose | Key Validation / Derived Logic |
|---|---|---|
| `UserSession` | Active identity metadata across Firebase Auth and Local Sandbox | Scopes local DB keys (`carevault_local_db_v1_<uid>`) and Firestore path `users/{uid}` |
| `Medication` | Daily medication reminder schedule item | `slot` (`morning`, `afternoon`, `evening`, `night`); decrements `stockCount` when `takenToday` toggled |
| `VitalReading` | Clinical vital sign log entry | Automatic threshold detection (`isElevatedAlert`: BP `>= 140/90`, HR `<52` or `>105`, Glucose `<65` or `>160`, SpO₂ `<94%`) |
| `MedicalRecord` | Digitized prescription, lab report, imaging, or vaccination document | Stores attachment bytes (`photoBytes`), capture source (`Camera Scan` / `Gallery`), and GPS tag |
| `ClinicLocation` | Saved healthcare clinic / pharmacy checkpoint | Tracks emergency readiness (`isEmergencyReady`) and GPS latitude/longitude |
| `HealthAdvisory` | Daily wellness advice parsed from REST API or offline clinical cache | Stores raw formatted JSON payload for inspection |

---

## 3. UI Wireframes & Screen Hierarchy

### Screen 1: Authentication (`AuthScreen`)
```text
+------------------------------------------+
|  [Health Icon] CareVault                 |
|  [Backend Badge]  [Flavor Badge]         |
|                                          |
|  [ Sign In ]  |  [ Create Account ]      |
|  --------------------------------------  |
|  Full Name * (Sign Up mode)              |
|  Email Address *                         |
|  Password *                     [eye]    |
|  Blood Group [O+ v] | ICE Phone          |
|                     Forgot Password?     |
|                                          |
|  [      Sign In to CareVault       ]     |
|  [ Instant Demo Login (Sandbox)    ]     |
+------------------------------------------+
```

### Screen 2: Home Dashboard (`DashboardScreen`)
```text
+------------------------------------------+
|  Hello, <User>            [Diagnostics]  |
|  CareVault • Backend Mode                |
|                                          |
|  +------------------------------------+  |
|  | Next Scheduled Dose      [1/4]     |  |
|  | Vitamin D3 + K2 (2000 IU)          |  |
|  | [Mark Taken] [Send Alert] [All ->] |  |
|  +------------------------------------+  |
|                                          |
|  +------------------------------------+  |
|  | Vitals & BP Trend     [+ Log Vital]|  |
|  | Latest BP: 118/78 mmHg • Normal    |  |
|  | [   CustomPainter Line Chart    ]  |  |
|  | Blood Pressure   118/78 mmHg [del] |  |
|  | Heart Rate       74 BPM      [del] |  |
|  +------------------------------------+  |
|                                          |
|  [ Daily Wellness Advisory (REST/JSON) ] |
|  [ O+ ] Emergency ICE Contact & GPS Card |
+------------------------------------------+
| [Dashboard]  [Meds]  [Vault]  [Clinics]  |
+------------------------------------------+
```

### Screen 3: Medications Schedule (`MedicationsScreen`)
```text
+------------------------------------------+
|  Meds & Prescriptions       [+ Add Med]  |
|  Daily Adherence Bar  [====------] 1/4   |
|  (All) (Morning) (Afternoon) (Night)     |
|                                          |
|  +------------------------------------+  |
|  | Metformin ER               [...]   |  |
|  | 500 mg • After Breakfast           |  |
|  | Morning • Dr. Nair • Stock: 24     |  |
|  |                     [Taken Today]  |  |
|  +------------------------------------+  |
+------------------------------------------+
```

### Screen 4: Health Vault & Camera Scanner (`RecordsScreen` -> `CameraScannerScreen`)
```text
+------------------------------------------+
|  Health Vault          [Scan Record]     |
|  [ Search lab reports, doctors... ]      |
|  (All) (Prescription) (Lab Report)       |
|  +------------------------------------+  |
|  | Quarterly Metabolic Panel    [del] |  |
|  | Lab Report • Apollo Diagnostics    |  |
|  | [Attachment: rx_scan.png]          |  |
|  +------------------------------------+  |
+------------------------------------------+
                  |
                  v  (Push Route)
+------------------------------------------+
| <- Scan & Digitize Medical Record        |
|  +------------------------------------+  |
|  |  +---      3x3 Grid &        ---+  |  |
|  |  |    CustomPainter Reticle     |  |  |
|  |  +---                        ---+  |  |
|  +------------------------------------+  |
|  [ Capture Camera ]  [ Upload Gallery ]  |
|  Title *, Category, Doctor, Summary      |
|  [        Save to Health Vault        ]  |
+------------------------------------------+
```

### Screen 5: Clinics GPS, Account & Diagnostics (`ClinicsAccountScreen`)
```text
+------------------------------------------+
|  Clinics & Cloud Profile   [+ Add Clinic]|
|  [ Avatar ] User Name • UID              |
|  [Backend Chip] [Blood Chip]             |
|  [Diagnostics & Profiler]  [Sign Out]    |
|                                          |
|  Live GPS: 13.0418° N, 80.2341° E        |
|  [ Detect Live GPS Coordinates ]         |
|                                          |
|  Saved Clinics & Pharmacies (GPS List)   |
+------------------------------------------+
```
