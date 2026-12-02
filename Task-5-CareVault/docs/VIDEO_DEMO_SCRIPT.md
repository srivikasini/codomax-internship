# CareVault — Capstone Video Demo Walkthrough Script (2–3 Minutes)

Use this shot-by-shot flow when recording your screen demo for Task 5 submission:

## 0:00 – 0:25 | Cloud Authentication & Backend Overview
1. Open the app (`http://127.0.0.1:8105` in Chrome or the installed APK on Android).
2. Point out the backend badge (`Local Cloud Sandbox` / `Firebase Auth + Firestore`) and build flavor chip.
3. Click **Create Account** (or **Instant Demo Login (Sandbox)**) to sign in cleanly and land on the Dashboard.

## 0:25 – 1:05 | Home Dashboard, Vitals Chart & REST API Advisory
1. Show the **Next Scheduled Dose** hero card → click **Mark Taken** (observe adherence counter increment and notification trigger) and **Send Alert**.
2. In **Vitals & BP Trend**, click **Log Vital** → enter Systolic `146`, Diastolic `92` → click **Save Reading** → point out the automatic **`Attention Needed`** warning badge and updated `CustomPainter` trend line.
3. Show the **Daily Wellness Advisory** card → click the `{}` **Inspect JSON Payload** icon to show parsed REST API JSON, and click **Refresh** to reload.

## 1:05 – 1:40 | Medications CRUD & Adherence Progress
1. Switch to the **Meds** tab.
2. Click **Add Med** → enter `Calcium Citrate`, `500 mg • 1 Tablet`, choose **Evening**, stock `15`, and **Save Med**.
3. Open the three-dot menu on a medication card → demonstrate **Pause Prescription**, **Send Alert Now**, and **Delete Medication**.
4. Switch slot chips (`Morning`, `Afternoon`, `Evening`) to show instant filtering.

## 1:40 – 2:20 | Health Vault & Camera Prescription Scanner Overlay
1. Switch to the **Vault** tab → click **Scan Record**.
2. Toggle the 3x3 framing grid & flash icon in the `CustomPainter` viewfinder overlay.
3. Click **Capture Camera** (or **Upload Gallery**) to attach an image, enter title `"Cardiology Prescription"`, choose `Prescription`, and click **Save to Health Vault**.
4. Refresh the browser (`F5`) or re-open the app to demonstrate **local database persistence**.

## 2:20 – 2:50 | GPS Clinics Directory & System Diagnostics
1. Switch to the **Clinics** tab → click **Detect Live GPS Coordinates** to acquire real coordinates.
2. Click **Add Clinic** → add a local clinic/pharmacy (`Velachery Health Hub`) → verify it persists.
3. Open **Diagnostics & Profiler** → show **Device Permissions**, **Live Frame Timing Profiler** (`FPS` & `ms`), click **Simulate Error** to prove the **Global Error Boundary** logs exceptions safely, and inspect the **State & Sync Action Log**.
