# Plan: Focus Mode App Lock (Screen Time API & App Pinning)

## 1. Problem Statement & Platform Reality
- User menginginkan aplikasi lain (media sosial, chat, game) terkunci sementara selama sesi membaca Quran/Focus Mode aktif.
- **iOS Sandbox Security**: Aplikasi pihak ketiga **TIDAK BISA** mematikan atau mengunci aplikasi lain secara langsung tanpa izin khusus dari Apple Family Controls / Screen Time API.
- **Android Security**: Memerlukan izin `UsageStatsManager` (Overlay/Accessibility) atau `startLockTask()` (App Pinning).

---

## 2. Technical Strategy per Platform

### A. iOS (Screen Time / Family Controls API)
Apple menyediakan framework resmi untuk memblokir aplikasi lain:
1. **Framework**: `FamilyControls`, `ManagedSettings`, `DeviceActivity`.
2. **Cara Kerja**:
   - Minta authorization `AuthorizationCenter.shared.requestAuthorization(for: .individual)`.
   - Buka picker bawaan iOS (`FamilyActivityPicker`) agar user memilih aplikasi/kategori yang ingin diblokir (misal: Instagram, TikTok, YouTube).
   - Saat Focus Mode aktif: Aktifkan `ManagedSettingsStore().shield.applications = selectedApps`.
   - Icon aplikasi yang dipilih akan terkunci otomatis dengan layar perisai (Shield) bawaan iOS hingga sesi fokus selesai.
   - Saat Focus Mode selesai/batal: `ManagedSettingsStore().clearAllSettings()`.
3. **Alternatif Ringan iOS (Guided Access / Guided Mode)**:
   - Edukasi user untuk mengaktifkan **Guided Access** (Triple-click Side Button) yang mengunci perangkat hanya pada Qurafy hingga dinonaktifkan dengan FaceID/Passcode.

### B. Android (App Pinning & Overlay Blocker)
1. **Pendekatan 1: Screen Pinning (`startLockTask()`)**:
   - Mengunci layar hanya di Qurafy. User tidak bisa kembali ke Home atau buka app lain tanpa menekan Back + Overview bersamaan.
2. **Pendekatan 2: Accessibility / Usage Stats Blocker**:
   - Mendeteksi foreground app. Jika user membuka app lain yang ada di daftar blokir saat Focus Mode aktif, tampilkan full-screen overlay "Kembali ke Qurafy, waktu fokus sedang berjalan".

---

## 3. Architecture & Data Flow

```
[UI: FocusModeSheet / TimerPage]
               │
               ▼
   [FocusModeLockBridge / Channel]
         │                   │
         ▼ (iOS)             ▼ (Android)
[ScreenTimeShield Plugin]  [AppPinning / Overlay]
```

### State Storage
Simpan preferensi aplikasi yang diblokir di local storage (agar tidak perlu memilih ulang setiap kali sesi fokus):
```json
{
  "focusModeEnabled": true,
  "blockedCategories": ["social", "games"],
  "blockedAppTokens": "base64_encoded_activity_tokens"
}
```

---

## 4. Implementation Checklist & Phasing

- [ ] **Phase 1 (Flutter Bridge & UI)**:
  - Tambahkan state konfigurasi Focus Mode di `read` feature.
  - Sediakan UI modal pemilihan durasi & toggle proteksi distraksi.
- [ ] **Phase 2 (iOS Native Extension - Screen Time Shield)**:
  - Konfigurasi Capability `Family Controls` di Xcode.
  - Buat Swift MethodChannel untuk panggil `FamilyActivityPicker` & `ManagedSettingsStore`.
- [ ] **Phase 3 (Android Native Bridge)**:
  - Implementasi MethodChannel `startLockTask()` / `stopLockTask()`.
- [ ] **Phase 4 (Fallback & User Guidance)**:
  - Tampilkan petunjuk setup singkat jika izin Screen Time / Pinning belum diberikan.

