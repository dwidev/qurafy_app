# Plan: Stopwatch Persistence & Live Activity (Mushaf Fisik)

## 1. Problem Statement & Scope

- **Scope Khusus:** Fitur ini **hanya berlaku untuk Mushaf Fisik** (`PhysicalTimerPage`). Reader Al-Quran digital (`KhatamReaderPage`) tidak terpengaruh.
- Stopwatch sebelumnya menggunakan `Timer.periodic(Duration(seconds: 1))` di state widget lokal.
- Ketika iOS terkunci (layar mati), app masuk ke background, atau app di-terminate oleh OS:
  - `Timer.periodic` berhenti dieksekusi oleh iOS lifecycle engine.
  - Durasi membaca terhenti atau hilang saat user sedang khusyuk membaca Al-Quran fisik.

---

## 2. Technical Architecture & Strategy

### A. Epoch Timestamp Strategy (Core Engine)

Menghitung waktu tanpa bergantung pada background thread/background timer:

1. **Saat Start/Mulai Membaca:**
   - Catat `startedAtMillis` (timestamp epoch `DateTime.now().millisecondsSinceEpoch`).
   - `accumulatedSeconds` diset ke 0.
   - Simpan snapshot sesi ke `SharedPreferences` via `FocusSessionLocalDataSource`.
2. **Saat App Lifecycle Berubah (`AppLifecycleState.resumed` / Layar Menyala):**
   - Hitung selisih waktu:
     $$\text{elapsed} = \text{accumulatedSeconds} + \lfloor(\text{now} - \text{startedAtMillis}) / 1000\rfloor$$
   - UI stopwatch langsung ter-update seketika dan akurat.
3. **Saat Pause:**
   - Akumulasikan elapsed time ke `accumulatedSeconds`.
   - Set `startedAtMillis` ke 0.
   - Simpan state terbaru ke storage.
4. **Saat Resume (Play Lagi):**
   - Set `startedAtMillis` ke waktu sekarang.
   - Simpan state terbaru ke storage.
5. **Saat Selesai / Batal:**
   - Hapus sesi aktif dari storage (`_sessionStorage.clear()`).
6. **Recovery saat App Dibuka Kembali (Force Close / Crash):**
   - Di `initState` `PhysicalTimerPage`, periksa apakah ada sesi tersimpan dengan `scheduleId` yang sama.
   - Jika ada, tampilkan popup dialog recovery:
     - **"Lanjutkan"**: Meneruskan hitungan durasi dari sesi sebelumnya.
     - **"Mulai Baru"**: Bersihkan storage dan mulai dari 00:00.

---

## 3. Implementation Status (Phase 1) [COMPLETED]

- [x] **Entity:** `lib/features/read/domain/entities/focus_session.dart` (Pure Dart, `computeElapsedSeconds()`).
- [x] **Data Source:** `lib/features/read/data/datasources/focus_session_local_data_source.dart` (`SharedPreferences`).
- [x] **Storage Key:** `StorageKeys.focusSession` di `lib/core/constants/storage_keys.dart`.
- [x] **UI & Lifecycle:** `lib/features/read/presentation/pages/physical_timer_page.dart` (terintegrasi `WidgetsBindingObserver`, dialog recovery, auto cleanup).
- [x] **Unit Test:** `test/features/read/domain/entities/focus_session_test.dart`.

---

## 4. Phase 2: iOS Live Activity & Dynamic Island (ActivityKit)

Menampilkan widget timer membaca live di Lock Screen & Dynamic Island (iOS 16.1+).

### A. Konsep Teknis

- **WidgetKit Extension (Swift / SwiftUI):** Dibuat sebagai target baru di Xcode (`Runner.xcodeproj`).
- **Activity Attributes:**
  ```swift
  struct ReadingTimerAttributes: ActivityAttributes {
      public struct ContentState: Codable, Hashable {
          var targetTitle: String
          var isPlaying: Bool
      }
      var startTime: Date
  }
  ```
- **Text(timerInterval:pauseTime:) SwiftUI:**
  System clock native iOS yang meng-increment timer di Lock Screen secara otomatis **tanpa makan baterai** dan **tanpa perlu background execution**.
- **Komunikasi Flutter ↔ iOS:**
  Menggunakan plugin Flutter seperti `live_activities` atau native MethodChannel untuk `startActivity()`, `updateActivity()`, dan `endActivity()`.

### B. Pertanyaan Teknis: Simulator & Apple Developer Account

#### 1. Apakah bisa dijalankan di iOS Simulator?

> **BISA.**
>
> - Simulator dengan iOS 16.2+ (misal iPhone 14 Pro, 15, 16) mendukung penuh:
>   - **Lock Screen Live Activity**
>   - **Dynamic Island** (Compact & Expanded presentation)
> - Sangat nyaman untuk pengembangan UI SwiftUI tanpa harus colok device fisik.

#### 2. Apakah butuh Apple Developer Account (Berbayar $99/tahun)?

> **TIDAK BUTUH untuk development & testing.**
>
> - **Simulator:** 100% gratis, bisa langsung jalan dengan personal team gratis atau tanpa signing certificate khusus.
> - **Device Fisik (Debug):** Menggunakan **Free Apple ID** (Personal Team di Xcode). Cukup login Apple ID gratisan di Xcode Settings, lalu atur Signing Team.
> - **Kapan Apple Developer Account berbayar dibutuhkan?**
>   - Hanya jika ingin mengirim Live Activity Update via **APNs Remote Push Notification** dari backend.
>   - Publish ke **TestFlight** atau **App Store**.
>   - Untuk use case Qurafy (Activity dimulai dan di-stop secara lokal dari app di device yang sama), **APNs tidak diperlukan sama sekali**. Cukup local activity.

---

## 5. Detailed Roadmap: iOS Live Activity & Dynamic Island (ActivityKit)

Roadmap implementasi Live Activity dari desain UI minimalis (_Clean & Monochromatic_) hingga integrasi native MethodChannel / ActivityKit.

```
Step 1: Desain UI & Token Visual (Lock Screen + Dynamic Island)
   │
Step 2: Setup iOS Xcode Target (WidgetKit Extension) & Info.plist
   │
Step 3: Model Data Swift (ActivityAttributes & ContentState)
   │
Step 4: Implementasi UI SwiftUI (Lock Screen Banner + Dynamic Island States)
   │
Step 5: Bridge Flutter ↔ Native iOS (MethodChannel / Service)
   │
Step 6: Integrasi ke Lifecycle `PhysicalTimerPage` (Start, Pause, Resume, End)
   │
Step 7: Testing & Verifikasi di iOS Simulator
```

---

### Step 1: Desain UI (Design Tokens & Layout)

Sesuai aturan `docs/design-system.md` (White–Black–Green palette, thin border `edgeSoft`, outline icons):

#### A. Lock Screen Banner Layout

- **Container:** Rounded rectangle (radius 20pt), background dark blur / system ultra-thin material, border tipis neutral.
- **Kiri:** Ikon mushaf/buku (`book-open` outline), label "MUSHAF FISIK" (badge kecil abu-abu), dan target bacaan (contoh: _"Al-Baqarah 21 → 30"_ font semi-bold).
- **Kanan:**
  - Timer live besar dengan format `mm:ss` menggunakan native SwiftUI:
    ```swift
    Text(timerInterval: context.attributes.startTime...Date.distantFuture, countsDown: false)
        .monospacedDigit()
        .font(.system(size: 28, weight: .bold))
        .foregroundColor(Color(hex: "#16A34A")) // Qurafy Accent Green
    ```
  - Status chip kecil: _"Fokus Berjalan"_ / _"Dijeda"_.

#### B. Dynamic Island Presentations

1. **Compact Leading (Kiri Island):** Ikon Al-Quran kecil warna hijau aksen (`#16A34A`).
2. **Compact Trailing (Kanan Island):** Timer live monospaced (`04:12`) warna putih.
3. **Minimal (Saat ada 2 app aktif):** Ikon Qurafy hijau kecil.
4. **Expanded (Saat Dynamic Island di-long press):**
   - Baris Atas: Badge "MUSHAF FISIK" + Judul Target Surah & Ayat.
   - Tengah: Timer live besar (`Text(timerInterval:)`) warna aksen.
   - Bawah: Progress indicator atau info "Buka mushaf fisik Anda".

---

### Step 2: Setup Xcode Widget Extension

1. Buka workspace di Xcode (`open ios/Runner.xcworkspace`).
2. Buat target baru: **File → New → Target → Widget Extension**.
   - Nama: `QurafyWidgets`
   - Uncheck _"Include Configuration Intent"_ (pilih static / ActivityKit).
3. Update `ios/Runner/Info.plist`:
   ```xml
   <key>NSSupportsLiveActivities</key>
   <true/>
   <key>NSSupportsLiveActivitiesFrequentUpdates</key>
   <false/>
   ```
4. Tambahkan target membership ke `Runner` dan pastikan iOS Deployment Target minimal **iOS 16.2**.

---

### Step 3: Model Data Swift (`ReadingTimerAttributes.swift`)

File dibuat di dalam folder target `ios/QurafyWidgets/`:

```swift
import ActivityKit
import Foundation

public struct ReadingTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var isPlaying: Bool
        var targetTitle: String
        var pausedElapsedSeconds: Int
    }

    var startTime: Date
    var scheduleId: String
}
```

---

### Step 4: Implementasi UI SwiftUI (`QurafyLiveActivityWidget.swift`)

Menggunakan framework `ActivityConfiguration` dan `DynamicIsland`:

```swift
import ActivityKit
import SwiftUI
import WidgetKit

struct QurafyLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingTimerAttributes.self) { context in
            // Lock Screen UI
            LockScreenTimerView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Leading
                DynamicIslandExpandedRegion(.leading) { ... }
                // Expanded Trailing
                DynamicIslandExpandedRegion(.trailing) { ... }
                // Expanded Bottom
                DynamicIslandExpandedRegion(.bottom) { ... }
            } compactLeading: {
                // Compact Kiri
                Image(systemName: "book.pages")
                    .foregroundColor(Color(red: 22/255, green: 163/255, blue: 74/255))
            } compactTrailing: {
                // Compact Kanan (Live Clock)
                if context.state.isPlaying {
                    Text(timerInterval: context.attributes.startTime...Date.distantFuture, countsDown: false)
                        .monospacedDigit()
                        .frame(width: 44)
                } else {
                    Text(formatDuration(context.state.pausedElapsedSeconds))
                        .monospacedDigit()
                }
            } minimal: {
                Image(systemName: "book.pages")
                    .foregroundColor(Color(red: 22/255, green: 163/255, blue: 74/255))
            }
        }
    }
}
```

---

### Step 5: Native MethodChannel Bridge (Dart ↔ Swift)

Alih-alih menambahkan dependency external pihak ketiga yang rentan conflict dengan Flutter 3.x, gunakan lightweight native **FlutterMethodChannel**:

1. **Dart Service (`lib/core/services/live_activity_service.dart`):**
   - `@lazySingleton class LiveActivityService`
   - Method:
     - `startPhysicalTimer({required String scheduleId, required String targetTitle, required DateTime startTime})`
     - `pausePhysicalTimer({required int elapsedSeconds})`
     - `resumePhysicalTimer({required DateTime newStartTime, required int accumulatedSeconds})`
     - `endPhysicalTimer()`
2. **Swift Handler (`ios/Runner/AppDelegate.swift`):**
   - Listener `MethodChannel("app.qurafy.quran/live_activity")`
   - Memanggil `Activity<ReadingTimerAttributes>.request(...)` dan `.update(...)`.

---

### Step 6: Integrasi ke `PhysicalTimerPage`

Hubungkan method service ke lifecycle yang sudah ada di `PhysicalTimerPage`:

- Saat `_startFresh()` / `_restoreSession()` → `liveActivityService.startPhysicalTimer(...)`
- Saat `_togglePlayPause()` (Pause) → `liveActivityService.pausePhysicalTimer(...)`
- Saat `_togglePlayPause()` (Play) → `liveActivityService.resumePhysicalTimer(...)`
- Saat `_handleExit()` atau `_completeReading()` → `liveActivityService.endPhysicalTimer()`

---

### Step 7: Testing di iOS Simulator

1. Jalankan Simulator bertipe iPhone dengan Dynamic Island:
   ```bash
   open -a Simulator --args -CurrentDeviceUDID <iPhone-15-Pro-UDID>
   ```
2. Jalankan app:
   ```bash
   flutter run -d "iPhone 15 Pro"
   ```
3. Tekan **Mulai Membaca** di Mushaf Fisik.
4. Swipe app ke Home Screen → **Dynamic Island otomatis menciut dan menampilkan timer**.
5. Kunci layar (`Cmd + L`) → **Lock Screen Live Activity otomatis muncul** dengan timer yang terus bertambah.

---

## 6. Phase 3: Android Live Activity (Notifikasi Persisten)

iOS memakai ActivityKit; Android tidak punya padanannya. Yang tersedia, dan
dipakai di sini, adalah **notifikasi persisten** yang muncul di lock screen
dengan timer berjalan — pola yang sama dengan Strava. Dari sisi Dart keduanya
satu pintu: `LiveActivityService` memanggil MethodChannel
`app.qurafy.quran/live_activity` dengan method `startTimer`, `pauseTimer`,
`resumeTimer`, `endTimer`, persis seperti sisi iOS.

### A. Kenapa notifikasi, bukan widget

| Kandidat                                      | Alasan tidak dipakai                                                                                                                                    |
| --------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Widget home screen (`AppWidgetProvider`)      | Tidak terikat sesi: tidak muncul/hilang otomatis saat start/pause/end, dan tidak bisa menampilkan timer berjalan tanpa pembaruan berkala dari aplikasi. |
| Notifikasi biasa non-ongoing                  | Bisa di-swipe dan disapu sistem saat aplikasi di belakang — justru saat kartu paling dibutuhkan (layar terkunci).                                       |
| **Notifikasi persisten + foreground service** | Muncul di lock screen, bertahan selama sesi, tidak bisa di-swipe. Ini yang dipakai.                                                                     |

### B. Timer tanpa update tiap detik

Sisi iOS memakai `Text(timerInterval:)` yang menghitung di System Clock. Padanan
Android-nya `Notification.Builder.setUsesChronometer(true)` + `setWhen(epochMillis)`:
sistem yang menambah angkanya sendiri, jadi tidak ada update notifikasi per detik
dan tidak ada baterai yang terbakar. Saat dijeda, acuan waktu hilang, jadi durasi
beku ditulis apa adanya lewat `setSubText`.

### C. Live Updates (padanan Dynamic Island)

Android 16 (API 36) bisa mempromosikan notifikasi berjalan menjadi chip "Live
Updates" di status bar lewat `setRequestPromotedOngoing(true)`. SDK stabil yang
dipakai proyek ini belum mengekspos method itu di stub — hanya SDK preview yang
punya — jadi pemanggilannya lewat refleksi dengan guard, bukan dengan menaikkan
`compileSdk`. Di perangkat yang tidak mendukung, hasilnya notifikasi persisten
biasa.

### D. Tampilan

Struktur mengikuti `LockScreenLiveActivityView` iOS: judul plan (`planTitle`) dan
badge hari (`dayInfo`) di baris yang selalu terlihat, timer di baris kanan, dan
target `surah → ayat` masuk ke `BigTextStyle` yang muncul saat kartu ditarik.
Aturan visibilitas `PUBLIC` dipakai supaya isinya tetap terbaca di lock screen
tanpa membuka kunci.

### E. File

```
android/app/src/main/kotlin/id/qurafy/app/liveactivity/ReadingTimerAttributes.kt   # model + salinan iOS
android/app/src/main/kotlin/id/qurafy/app/liveactivity/ReadingTimerNotification.kt # builder notifikasi
android/app/src/main/kotlin/id/qurafy/app/liveactivity/LiveActivityManager.kt      # state sesi
android/app/src/main/kotlin/id/qurafy/app/liveactivity/LiveActivityService.kt      # foreground service
android/app/src/main/kotlin/id/qurafy/app/liveactivity/LiveActivityChannel.kt      # MethodChannel
android/app/src/main/res/drawable/ic_reading_timer.xml                             # ikon mushaf
android/app/src/main/kotlin/id/qurafy/app/MainActivity.kt                          # UBAH: registrasi channel
android/app/src/main/AndroidManifest.xml                                           # UBAH: deklarasi service
lib/core/services/live_activity_service.dart                                       # UBAH: jalur Android
```

Tidak ada izin baru: `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, dan
`FOREGROUND_SERVICE_SPECIAL_USE` sudah ada untuk fitur lain. Tipe service
`specialUse` dipakai karena tidak ada kategori yang cocok untuk kartu status sesi
baca.

### F. Testing di Device Android

1. `flutter run --flavor uat -d <device-id>`
2. Tekan **Mulai Membaca** di Mushaf Fisik → kartu timer muncul.
3. Kunci layar → kartu tetap terlihat, timer bertambah.
4. Buka notifikasi shade → kartu ada, tidak bisa di-swipe.
5. Pause di aplikasi → kartu berubah ke durasi beku.
6. Selesaikan / tekan Batal → kartu hilang, service berhenti.

Yang perlu diperhatikan saat menguji: sebagian vendor (Xiaomi, Oppo, Vivo)
menyembunyikan notifikasi lock screen secara default dan perlu diaktifkan user di
Pengaturan vendor. Itu batas platform, bukan bug aplikasi.
