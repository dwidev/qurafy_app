# Plan: Focus Mode & Stopwatch Persistence (iOS Background & Lockscreen)

## 1. Problem Statement
- Stopwatch saat ini menggunakan `Timer.periodic(Duration(seconds: 1))` di state widget lokal (`PhysicalTimerPage`).
- Ketika iOS terkunci (layar mati), app masuk ke background, atau app di-terminate oleh OS:
  - `Timer.periodic` berhenti dieksekusi oleh iOS lifecycle.
  - Durasi membaca tidak bertambah atau ter-reset.

## 2. Technical Architecture & Strategy

### A. Epoch Timestamp Strategy (Primary Persistence)
Daripada menghitung per-detik via background thread (yang dilarang ketat oleh iOS background execution policies):
1. **Saat Start/Resume:** Simpan `startedAt` (epoch timestamp) & `accumulatedSeconds` ke `SharedPreferences` / local cache.
2. **Saat App Lifecycle Berubah (`AppLifecycleState.resumed` / screen ON):**
   - Hitung elapsed time: `now.difference(startedAt).inSeconds + accumulatedSeconds`.
   - Update UI stopwatch langsung sinkron seketika.
3. **Saat Pause:**
   - Tambahkan selisih waktu ke `accumulatedSeconds`.
   - Reset `startedAt` menjadi null.
4. **Saat App Ter-terminate / Reopen:**
   - Cek active session di storage. Jika ada sesi belum selesai, restore state stopwatch dan lanjutkan timer.

### B. Live Activity & Dynamic Island (iOS ActivityKit - Optional Enhancer)
- Menampilkan widget timer live di Lock Screen & Dynamic Island pada iOS 16.1+.
- Timer di Lock Screen dihitung otomatis oleh native iOS system clock berbasis target/start date tanpa menguras baterai.

## 3. Implementation Steps

### Phase 1: Core Storage & Timer Engine
- Buat `FocusSessionLocalDataSource` & entity session timer di core/features read.
- Simpan state:
  ```json
  {
    "scheduleId": "s-123",
    "startedAt": 1727244000000,
    "accumulatedSeconds": 120,
    "isPlaying": true,
    "isFocusMode": true
  }
  ```

### Phase 2: Refactor `PhysicalTimerPage` & `KhatamReaderPage`
- Integrasikan `WidgetsBindingObserver` untuk mendengarkan `didChangeAppLifecycleState`.
- Sinkronkan `_secondsElapsed` otomatis saat `AppLifecycleState.resumed`.

### Phase 3: Sesi Recovery & Clean-up
- Hapus active session di storage saat user menekan `Selesai Membaca` (complete) atau `Batal`.
- Prompt restore session jika user membuka aplikasi kembali setelah crash/force close.

