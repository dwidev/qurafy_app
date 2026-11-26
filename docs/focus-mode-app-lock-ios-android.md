# Plan: Focus Mode App Lock (Screen Time API & Android Overlay)

**Status dokumen:** rencana implementasi, iOS-first.
**Scope v1:** sesi baca **fisik** (`PhysicalTimerPage`) dan **digital** (`KhatamReaderPage`).
**Android:** punya dokumen sendiri, `docs/focus-mode-android-roadmap.md`. Bagian §2C di dokumen ini hanya ringkasan konteks; spec Android yang berlaku ada di sana.
**Dokumen ini adalah spec.** Tidak ada PRD focus-mode terpisah di repo. Kalau ada konflik antara dokumen ini dan `docs/prd-mvp.md`, `docs/prd-mvp.md` menang.

---

## 1. Problem Statement & Batasan Platform

- User menginginkan aplikasi lain (media sosial, chat, game) terkunci sementara selama sesi membaca Quran/Focus Mode aktif.
- **iOS Sandbox Security**: Aplikasi pihak ketiga **TIDAK BISA** mematikan atau mengunci aplikasi lain secara langsung tanpa izin khusus dari Apple Family Controls / Screen Time API.
- **Android Security**: Memerlukan izin `UsageStatsManager` plus izin overlay untuk memasang penutup layar. Spec lengkapnya di `docs/focus-mode-android-roadmap.md`; dokumen ini iOS-first.

### Batasan keras yang membentuk desain

Batasan berikut bukan opini, tapi perilaku platform yang tidak bisa dinegosiasikan. Setiap desain di bawah adalah konsekuensinya.

1. **Qurafy tidak bisa shield bundle id-nya sendiri.** `ManagedSettingsStore` menolak `ActivityCategoryToken`/`ApplicationToken` milik app yang sedang berjalan. Artinya user selalu masih bisa kembali ke Qurafy selama shield aktif. Ini justru yang diinginkan, tapi harus ditulis supaya tidak ada yang mengira shield bisa mengunci total.
2. **Apple tidak pernah membocorkan NAMA aplikasi ke app pihak ketiga.** Setelah user memilih di `FamilyActivityPicker`, Qurafy hanya menerima token opaque. Qurafy bisa tahu _jumlah_ aplikasi yang diblokir, tidak bisa tahu _aplikasi apa_. Karena itu UI tidak boleh berjanji "Instagram diblokir" — hanya boleh bilang "3 aplikasi diblokir".
3. **API Screen Time tidak jalan di Simulator.** Butuh device fisik, dan device itu harus login iCloud (Authorization Center butuh akun Apple ID aktif). Lihat §8C.
4. **Butuh entitlement `com.apple.developer.family-controls`.** Untuk distribusi lewat TestFlight/App Store, entitlement ini butuh approval manual terpisah dari Apple ("Family Controls (Distribution)"). Status per dokumen ini ditulis: **belum diajukan**. Lihat Phase 0.
5. **API Screen Time butuh iOS 16.** Deployment target Runner saat ini 15.0. Kode native wajib di-guard `#available(iOS 16.0, *)` dan mengembalikan status `unsupported` di iOS 15, bukan crash.
6. **Shield persist melewati app termination dan reboot — khusus iOS.** `ManagedSettingsStore` menyimpan setting di level sistem. Kalau Qurafy mati saat shield aktif, shield tetap aktif setelah HP di-restart. Karena itu **reconcile saat cold start wajib**, bukan opsional. Lihat §7 Phase 4. Android berlawanan arah: penegakannya ada di proses Qurafy, jadi force-quit atau reboot langsung menghilangkan blocking (fail-open).

---

## 2. Technical Strategy per Platform

### A. iOS (Screen Time / Family Controls API)

Apple menyediakan framework resmi untuk memblokir aplikasi lain:

1. **Framework**: `FamilyControls`, `ManagedSettings`. (`DeviceActivity` tidak dipakai di v1 — lihat §2B.)
2. **Alur kerja**, enam langkah:
   1. **Authorization.** Panggil `AuthorizationCenter.shared.requestAuthorization(for: .individual)`. Hasilnya `AuthorizationStatus` = `.notDetermined` / `.denied` / `.approved`. Hanya `.individual` yang tersedia untuk app individual — `.child` butuh Family Sharing dan bukan scope v1.
   2. **Pilih aplikasi.** Tampilkan `FamilyActivityPicker` (SwiftUI sheet bawaan iOS). User memilih aplikasi/kategori/web domain. Hasilnya `FamilyActivitySelection` berisi `applicationTokens`, `categoryTokens`, `webDomainTokens`.
   3. **Simpan pilihan.** Serialisasi `FamilyActivitySelection` jadi blob opaque, kirim ke Dart, simpan di lokal. User tidak perlu memilih ulang tiap sesi.
   4. **Apply shield.** Saat sesi baca mulai: `ManagedSettingsStore().shield.applications = selection.applicationTokens` (dan `shield.applicationCategories`, `shield.webDomains` bila dipilih).
   5. **Ikon terkunci.** Ikon aplikasi yang dipilih otomatis tampil dengan layar perisai (Shield) bawaan iOS. Tampilan shield **tidak bisa dikustomisasi** di v1 — butuh target `ShieldConfigurationExtension` terpisah. Lihat §10.
   6. **Release.** Saat sesi selesai/batal: `ManagedSettingsStore().clearAllSettings()`.
3. **Custom UI picker tidak dibuat.** `FamilyActivityPicker` di-render sebagai sheet SwiftUI native di atas Flutter, bukan layar Flutter. Jadi **tidak ada route go_router baru** dan `core/router/app_router.dart` tidak berubah.

### B. Yang TIDAK Dibutuhkan di v1

Bagian ini ditulis eksplisit karena mudah salah kaprah dan menambah kompleksitas tanpa manfaat.

- **Tidak perlu target `DeviceActivityMonitor` extension.** Alasan: sesi baca dimulai dan diakhiri oleh user di dalam app (tombol "Mulai Membaca", tombol "Selesai"/"Keluar"). Shield bisa di-apply dan di-clear langsung dari main app lewat MethodChannel. `DeviceActivityMonitor` dibutuhkan hanya kalau shield harus menyala/mati berdasarkan jadwal waktu tanpa app berjalan — itu bukan v1.
- **Tidak perlu `DeviceActivitySchedule` / `DeviceActivityEvent`.** Sama alasannya.
- **Tidak perlu plugin pub pihak ketiga.** Bridge ditulis tangan pakai `FlutterMethodChannel`, sama seperti Live Activity di `docs/focus-mode-stopwatch-persistence.md` §5 Step 5. Alasan yang sama juga berlaku: plugin pihak ketiga rentan konflik dengan versi Flutter.
- **Tidak perlu App Group di v1.** Tidak ada extension yang perlu berbagi storage dengan main app.

### C. Android (Spec Terpisah)

Ringkasan konteks saja. Spec yang berlaku ada di
**`docs/focus-mode-android-roadmap.md`**.

- **Penegakan:** overlay full-screen lewat `WindowManager` +
  `TYPE_APPLICATION_OVERLAY`. Overlay **menutupi** aplikasi terblokir, bukan
  menutupnya — aplikasi itu tetap berjalan di bawah. Bedanya dari iOS: yang
  menegakkan bukan OS, melainkan proses Qurafy, jadi force-quit atau reboot
  menghilangkan blocking sepenuhnya.
- **Deteksi:** `UsageStatsManager.queryEvents()` polling 500 ms di v1.
  `AccessibilityService` dicatat sebagai upgrade, tidak dikerjakan di v1 karena
  menambah gerbang review Play Console.
- **Pilih aplikasi:** tidak ada padanan `FamilyActivityPicker`, jadi ini
  menambah **satu layar Flutter baru** dan **satu route baru** di
  `core/router/app_router.dart`. Android memperlihatkan nama dan ikon aplikasi
  asli, jadi UI boleh menyebutnya.
- **Izin:** dua izin Settings manual (`PACKAGE_USAGE_STATS` dan
  `SYSTEM_ALERT_WINDOW`), plus **foreground service dengan notifikasi
  persisten yang wajib terlihat**.
- **Screen Pinning (`startLockTask()`):** ditolak, bukan ditunda. Sifatnya
  mengunci seluruh device, bukan memblokir aplikasi tertentu — produk yang
  berbeda.

Entitlement Family Controls **tidak berlaku di Android** — dua platform punya model izin yang sama sekali berbeda, jadi abstraksi lintas platform tetap di level repository, bukan di level native.

---

## 3. Architecture & Data Flow

### A. Diagram alur

```
[ UI ]
  ├── FocusModeSheet              (lib/features/read/presentation/widgets/focus_mode_sheet.dart)
  │     └── entry point: pilih aplikasi + toggle Focus Mode
  ├── PhysicalTimerPage           (lib/features/read/presentation/pages/physical_timer_page.dart)
  │     └── situs apply/release #1 — sesi fisik
  └── KhatamReaderPage            (lib/features/khatam/presentation/pages/khatam_reader_page.dart)
        └── situs apply/release #2 — sesi digital
                │
                │  dispatch event / consume state (tidak pernah panggil usecase langsung)
                ▼
[ FocusLockBloc ]                 (lib/features/focus_lock/presentation/bloc/)
                │
                ▼
[ FocusLockUseCases ]             (lib/features/focus_lock/domain/usecases/)
  GetFocusLockConfig · PickFocusLockApps · ApplyFocusLock · ReleaseFocusLock · ReconcileFocusLock
                │
                ▼
[ FocusLockRepository (abstract) ] (lib/features/focus_lock/domain/repositories/)
                │
                ▼
[ FocusLockRepositoryImpl ]       (lib/features/focus_lock/data/repositories/)
        │                                     │
        ▼                                     ▼
[ FocusLockLocalDataSource ]        [ FocusLockService ]
  SharedPreferences                   MethodChannel 'app.qurafy.quran/focus_lock'
  key: StorageKeys.focusLockConfig    (lib/core/services/focus_lock_service.dart)
  (lib/features/focus_lock/data/              │
   datasources/)                              ▼
                                    [ iOS: FocusLockChannel.swift ]
                                      FamilyControls · ManagedSettings
```

### B. Dua situs apply/release

Keputusan scope "fisik + digital" berarti ada **dua** tempat di presentation layer yang memicu apply dan release. Keduanya punya bentuk lifecycle berbeda dan harus di-wire terpisah.

**Situs 1 — sesi fisik.** `lib/features/read/presentation/pages/physical_timer_page.dart`

| Peran               | Lokasi                             | Keterangan                                                  |
| ------------------- | ---------------------------------- | ----------------------------------------------------------- |
| apply               | `_startFresh()` `:121`             | sesi baru dimulai                                           |
| apply               | `_restoreSession()` `:131`         | sesi lama dipulihkan dari storage                           |
| release             | `_clearSession()` `:190`           | **satu-satunya funnel release**                             |
| release (pemanggil) | `_handleExit()` `:346`, `:350`     | dua cabang: dengan konfirmasi dan tanpa                     |
| release (pemanggil) | `:430`                             | di dalam `BlocListener` setelah `_completeReading()` sukses |
| release (pemanggil) | `:225`                             | dialog recovery, user pilih "Mulai Baru"                    |
| reconcile           | `didChangeAppLifecycleState` `:98` | sudah ada; tambah cabang `resumed`                          |

Sesi fisik **terpersist** lewat `FocusSessionLocalDataSource`, jadi reconcile setelah force-quit bisa tahu bahwa sesi masih hidup, dan shield tidak perlu dilepas.

**Situs 2 — sesi digital.** `lib/features/khatam/presentation/pages/khatam_reader_page.dart`

| Peran     | Lokasi                                                                | Keterangan                                                                                                  |
| --------- | --------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| apply     | `_onReadyToStart()` `:256-265`, tepat di `_session.start(...)` `:261` | sesi mulai saat user menekan tombol di `ReadyToReadSheet`                                                   |
| release   | `_onFinishTargetPressed()` `:271-321`                                 | user menyelesaikan target                                                                                   |
| release   | `_onBack()` `:323-342`                                                | user keluar lewat tombol back                                                                               |
| release   | `dispose()` `:100-108`                                                | jaring pengaman terakhir                                                                                    |
| reconcile | `didChangeAppLifecycleState` `:110-116`                               | **saat ini hanya menangani `paused`/`inactive`** (untuk `_session.saveSilently()`); tambah cabang `resumed` |

Plumbing state digital sudah ada dan tidak perlu diubah: `core/router/app_router.dart:97-99` mengirim `focus=$isFocusMode` di route `khatamReaderPath`, lalu `:189` mem-parsing dan `:222` meneruskannya ke `initialFocusMode`. Yang kurang hanya hook start/end di atas.

**Keterbatasan yang diketahui (v1).** Durasi sesi digital hidup di `lib/features/khatam/presentation/pages/reading_session_controller.dart`, sebuah `ChangeNotifier` in-memory tanpa persistensi (`Timer.periodic` di `:70-77`). Konsekuensinya:

> Kalau app di-force-quit di tengah sesi digital, tidak ada record sesi yang tersisa. Reconcile saat cold start akan melihat "tidak ada sesi aktif" dan melepas shield.

Artinya: force-quit saat sesi digital membuat app lain tetap terkunci sampai Qurafy dibuka lagi, lalu shield langsung dilepas. Ini **tidak disembunyikan** — ditulis sebagai known limitation v1.

Mitigasi yang dipakai di v1: shield tetap dilepas saat cold start (fail-open), karena membiarkan shield terkunci permanen lebih berbahaya bagi user daripada melepasnya lebih awal. Fail-open bukan pilihan ideal, tapi pilihan sadar. Perbaikan sesungguhnya adalah mempersistensikan durasi sesi digital dengan pola epoch timestamp yang sudah dipakai `PhysicalTimerPage` (lihat `docs/focus-mode-stopwatch-persistence.md` §2A) — **di luar scope v1**, dicatat sebagai technical debt.

### C. Konsekuensi di UI

Copy peringatan di `lib/features/read/presentation/widgets/focus_mode_sheet.dart:349-357` harus ditulis ulang. Cabang digital saat ini berbunyi:

> 'Perangkat akan memblokir pembukaan aplikasi lain (simulasi Guided Access / App Pinning) selama sesi ini berlangsung.'

Kata **"simulasi"** jadi salah begitu fitur ini jalan, karena kedua cabang memakai shield asli. Cabang fisik juga perlu disesuaikan karena shield kini ikut aktif di sana. Penyusunan ulang copy masuk Phase 4. Aturan yang mengikat: `docs/design-system.md` — palet white–black–green, status "diblokir"/"ditolak" tetap netral (`muted`/`edge`), **tidak ada warna merah**.

### D. State Storage

Preferensi aplikasi yang diblokir disimpan lokal agar user tidak perlu memilih ulang setiap sesi fokus. Key baru: `StorageKeys.focusLockConfig`, sejajar `StorageKeys.focusSession` di `lib/core/constants/storage_keys.dart:10`.

```json
{
  "selectionBlob": "<base64 opaque, isi ditentukan sisi iOS>",
  "authStatus": "approved",
  "blockedCount": 3,
  "updatedAtMillis": 1758931200000
}
```

Catatan penting soal `selectionBlob`: **Dart tidak pernah mem-parse isinya.** Blob diperlakukan sebagai opaque. Daripada Dart mengurai struktur `FamilyActivitySelection` (yang field-nya bisa berubah antar versi iOS), seluruh siklus encode/decode dilakukan sisi Swift. Dart hanya menyimpan dan mengembalikan string. Batas ini ditegakkan lewat test di Phase 1.

---

## 4. Keputusan yang Menunggu Konfirmasi

Scope fisik-vs-digital sudah diputuskan user (fisik + digital) dan entitlements sudah dikonfirmasi belum diajukan. Keputusan berikut masih terbuka.

| ID  | Pertanyaan                                                                                                                                                                       | Rekomendasi                                                                                                                                                                                                                                                          | Blocking?             |
| --- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------- |
| D-1 | Format serialisasi `FamilyActivitySelection` — `JSONEncoder` atau `PropertyListEncoder`? Keduanya ada di atas kertas, tapi mana yang stabil lintas versi iOS belum diverifikasi. | Verifikasi empiris di Phase 3 spike, bukan diasumsikan. Kalau keduanya gagal, fallback: simpan token individual, bukan seluruh `FamilyActivitySelection`.                                                                                                            | Blocking Phase 3      |
| D-2 | Tiga usecase terpisah (`ApplyFocusLock`, `ReleaseFocusLock`, `ReconcileFocusLock`) atau satu usecase dengan parameter aksi?                                                      | Tiga terpisah. Lebih mudah dites dan lebih jelas di log.                                                                                                                                                                                                             | Tidak                 |
| D-3 | Taksonomi error: `PlatformException` dipetakan ke `PlatformFailure` baru, atau ke `CacheFailure`/`ServerFailure` yang sudah ada?                                                 | `PlatformFailure` baru di `lib/core/network/error/failures.dart`. Butuh satu cabang `on PlatformException` tambahan di `lib/core/usecase/usecase.dart` — tanpa itu `PlatformException` jatuh ke catch-all dan salah dipetakan jadi `ServerFailure`. Sifatnya aditif. | Tidak                 |
| D-4 | Lokasi folder `FocusLock` — `lib/features/focus_lock/` baru, atau di dalam `features/read/`?                                                                                     | `lib/features/focus_lock/` baru. Dipakai dua fitur (`read` dan `khatam`), jadi tidak boleh numpang di salah satunya. Lihat catatan di bawah.                                                                                                                         | Tidak, tapi butuh ack |
| D-5 | Deployment target Runner dinaikkan ke 16.0, atau tetap 15.0 dengan `#available` guard?                                                                                           | Tetap 15.0 + guard. Menaikkan target memutus device iOS 15 dan itu keputusan produk, bukan keputusan teknis.                                                                                                                                                         | Tidak                 |

**Catatan D-4.** `FocusLock` dipakai dua fitur, jadi folder baru `lib/features/focus_lock/` adalah satu-satunya penempatan yang tidak melanggar `AGENTS.md` §2.3 (larangan import widget lintas fitur) atau §8 (larangan menggabungkan dua domain dalam satu folder). Konsekuensi yang perlu di-ack: `features/read/` dan `features/khatam/` akan meng-import **BLoC dan usecase** dari `features/focus_lock/`. Ini tidak melanggar §2.3 karena §2.3 mengatur widget, dan tidak ada widget yang menyeberang — entry point picker memakai widget lokal di folder masing-masing. Kalau tim lebih suka tidak ada import lintas fitur sama sekali, alternatifnya adalah menaikkan `FocusLockBloc` ke `core/`, tapi itu melanggar §2 karena `core/` bukan tempat logika bisnis fitur.

---

## 5. File Structure Checklist

### A. Dart

```
lib/core/
├── constants/storage_keys.dart                       # UBAH: tambah focusLockConfig
├── network/error/failures.dart                       # UBAH: tambah PlatformFailure (D-3)
├── usecase/usecase.dart                              # UBAH: tambah cabang on PlatformException (D-3)
└── services/
    └── focus_lock_service.dart                       # BARU: @lazySingleton, MethodChannel bridge
                                                      #   pola ikut live_activity_service.dart,
                                                      #   beda: TIDAK menelan error (lihat catatan)

lib/features/focus_lock/                              # FOLDER BARU (D-4)
├── domain/                                           # pure Dart, tanpa Flutter/Dio
│   ├── entities/focus_lock_config.dart               #   selectionBlob, authStatus, blockedCount
│   ├── repositories/focus_lock_repository.dart       #   abstract class
│   └── usecases/
│       ├── get_focus_lock_config_use_case.dart
│       ├── pick_focus_lock_apps_use_case.dart
│       ├── apply_focus_lock_use_case.dart
│       ├── release_focus_lock_use_case.dart
│       └── reconcile_focus_lock_use_case.dart
├── data/
│   ├── models/focus_lock_config_model.dart           #   fromJson/toJson + fromDomain
│   ├── datasources/
│   │   └── focus_lock_local_data_source.dart         #   SharedPreferences, @lazySingleton
│   │                                                 #   pola ikut focus_session_local_data_source.dart
│   └── repositories/
│       └── focus_lock_repository_impl.dart           #   @LazySingleton(as: FocusLockRepository)
└── presentation/
    ├── bloc/
    │   ├── focus_lock_bloc.dart                      #   @injectable
    │   ├── focus_lock_event.dart
    │   └── focus_lock_state.dart
    └── widgets/
        └── focus_lock_status_tile.dart               #   status + tombol "Pilih Aplikasi"

lib/features/read/presentation/
├── pages/physical_timer_page.dart                    # UBAH: situs apply/release #1
└── widgets/focus_mode_sheet.dart                     # UBAH: entry point picker + copy §3C

lib/features/khatam/presentation/pages/
└── khatam_reader_page.dart                           # UBAH: situs apply/release #2
```

**Catatan `focus_lock_service.dart`.** `lib/core/services/live_activity_service.dart` jadi templatenya, **tapi satu perbedaan disengaja**: service lama membungkus setiap panggilan dengan `try/catch` + `debugPrint`, sehingga kegagalan tidak pernah terlihat user. Shield gagal aktif adalah kegagalan yang harus terlihat dan bisa ditindaklanjuti, jadi `FocusLockService` **tidak menelan error** — error dibiarkan naik ke repository, dipetakan ke `Failure`, dan ditampilkan lewat BLoC state.

**Catatan widget lintas fitur.** `focus_lock_status_tile.dart` tinggal di `features/focus_lock/presentation/widgets/`. Sesuai §2.3, `focus_mode_sheet.dart` **tidak** meng-import widget itu; sheet menyusun ulang tile status-nya sendiri dengan token yang sama. Yang menyeberang hanya event dan state BLoC.

### B. iOS (Xcode)

```
ios/Runner/
├── Runner.entitlements                               # BARU: capability Family Controls
│                                                     #   repo saat ini NOL file .entitlements
├── AppDelegate.swift                                 # UBAH: tambah setupFocusLockChannel
│                                                     #   sejajar setupLiveActivityChannel (:22)
│                                                     #   konvensi channelapp.qurafy.quran/<fitur>
├── FocusLock/
│   ├── FocusLockChannel.swift                        # BARU: handler MethodChannel, routing 5 method
│   └── FocusLockManager.swift                        # BARU: wrapper FamilyControls + ManagedSettings
│                                                     #   semua API di-guard #available(iOS 16.0, *)
└── Info.plist                                        # TIDAK berubah (tidak ada key baru di v1)

ios/Runner.xcodeproj/project.pbxproj                  # UBAH: daftarkan 3 file baru +
                                                      #   entitlements ke target Runner
```

**Peringatan Xcode yang mudah menjebak.** `ios/Runner/` memakai `PBXGroup` klasik, **bukan** `PBXFileSystemSynchronizedRootGroup`. Hanya `ios/QurafyWidgets/` yang synchronized. Artinya: menaruh file `.swift` baru ke dalam folder `ios/Runner/FocusLock/` **tidak cukup** — file itu tidak akan ikut ter-compile sampai didaftarkan ke target Runner lewat Xcode. Ini penyebab paling umum "kenapa class saya tidak ditemukan".

Dependency iOS proyek ini pakai SPM, bukan CocoaPods — tidak ada `Podfile`. Tidak ada dependency native baru yang perlu ditambah, karena semua framework yang dibutuhkan (`FamilyControls`, `ManagedSettings`) adalah system framework.

---

## 6. MethodChannel Contract

Nama channel: `app.qurafy.quran/focus_lock`, mengikuti konvensi yang sudah dipakai `app.qurafy.quran/live_activity`.

### A. Dart → iOS

| Method                 | Arguments               | Return                                                                         | Error code                                           | Dipanggil dari                                    |
| ---------------------- | ----------------------- | ------------------------------------------------------------------------------ | ---------------------------------------------------- | ------------------------------------------------- |
| `requestAuthorization` | —                       | `String` — `'approved'` \| `'denied'` \| `'notDetermined'` \| `'unsupported'`  | `AUTH_FAILED`                                        | `PickFocusLockAppsUseCase` sebelum membuka picker |
| `pickApps`             | —                       | `String?` — base64 blob, atau `null` kalau user cancel                         | `PICKER_UNAVAILABLE`                                 | `PickFocusLockAppsUseCase`                        |
| `applyShield`          | `selectionBlob: String` | `bool`                                                                         | `INVALID_SELECTION`, `AUTH_DENIED`, `UNSUPPORTED_OS` | `ApplyFocusLockUseCase`                           |
| `clearShield`          | —                       | `bool`                                                                         | `UNSUPPORTED_OS`                                     | `ReleaseFocusLockUseCase`                         |
| `getStatus`            | —                       | `Map` — `{ isShieldActive: bool, isSelectionValid: bool, authStatus: String }` | `UNSUPPORTED_OS`                                     | `ReconcileFocusLockUseCase`                       |

Semua error dikirim sebagai `FlutterError` dengan `code` di atas, sehingga sisi Dart menerimanya sebagai `PlatformException` dengan `code` yang bisa dibedakan. Karena `UseCase.call` di `lib/core/usecase/usecase.dart` memetakan error tak dikenal ke `ServerFailure(message: 'Unexpected error: $e')`, `PlatformException` **harus** ditangkap lebih dulu oleh cabang `on PlatformException` baru (D-3). Tanpa itu, user akan melihat pesan error generik alih-alih pesan yang berguna.

`isSelectionValid` di `getStatus` penting: token aplikasi bisa jadi tidak valid kalau user menghapus aplikasi bersangkutan dari device. Kalau tidak valid, reconcile harus meminta user memilih ulang, bukan apply shield yang menunjuk aplikasi yang sudah tidak ada.

### B. iOS → Dart

**v1 sengaja tidak ada.** Tidak ada callback dari native ke Dart, dan tidak ada `EventChannel`.

Alasannya: seluruh transisi shield dikendalikan user dari dalam app (mulai sesi, selesai sesi, keluar). Satu-satunya momen di mana sisi native tahu sesuatu yang Dart tidak tahu adalah saat app kembali dari background — dan itu sudah tersedia lewat `didChangeAppLifecycleState` di kedua halaman. Jadi rekonsiliasi bersifat **pull** (`getStatus` dipanggil saat `resumed`), bukan push.

Keuntungan pola pull: tidak ada stream yang harus di-subscribe/unsubscribe, tidak ada risiko leak setelah hot restart, dan reconciliation tetap idempotent sehingga aman dipanggil berkali-kali.

Kalau ke depan shield perlu berubah **tanpa** app dibuka (mis. jadwal otomatis), pola push baru dibutuhkan, dan itu berarti masuknya `DeviceActivityMonitor` extension (§2B). Itu bukan v1.

---

## 7. Roadmap Fase Implementasi (iOS-First)

Urutan fase disusun berdasarkan panjangnya lead time. Phase 0 dikerjakan hari pertama walaupun hasilnya baru dibutuhkan di Phase 3, karena review-nya manual.

### Phase 0 — Entitlement (Lead Time Terpanjang, Kerjakan Duluan)

- [ ] Ajukan request **Family Controls (Distribution)** ke Apple lewat Apple Developer portal. Status saat dokumen ini ditulis: **belum diajukan**.
- [ ] Aktifkan capability **Family Controls** di Xcode untuk target Runner. Ini menghasilkan file `ios/Runner/Runner.entitlements` (repo saat ini tidak punya file `.entitlements` sama sekali).
- [ ] Konfirmasi entitlement versi **development** cukup untuk menguji di device fisik dengan Personal Team, tanpa menunggu approval distribution.
- [ ] Catat tanggal submit dan nomor case. Approval manual, waktu tunggu hari sampai minggu.

**Blocking untuk rilis, bukan blocking untuk ngoding.** Phase 1 dan Phase 2 tidak menyentuh native sama sekali, jadi keduanya tetap jalan sambil menunggu.

### Phase 1 — Domain + Data Dart (Tidak Butuh Entitlement)

- [ ] Buat `lib/features/focus_lock/domain/entities/focus_lock_config.dart` (Equatable, plain Dart, **tanpa** import Flutter).
- [ ] Buat `lib/features/focus_lock/domain/repositories/focus_lock_repository.dart` sebagai abstract class.
- [ ] Buat 5 usecase di `lib/features/focus_lock/domain/usecases/`. Semua meng-extend `UseCase<T, Params>` dari `lib/core/usecase/usecase.dart` dan mengembalikan `Either<Failure, T>`.
- [ ] Tambah `PlatformFailure` di `lib/core/network/error/failures.dart` (D-3).
- [ ] Tambah cabang `on PlatformException` di `lib/core/usecase/usecase.dart`, **sebelum** catch-all. Tanpa cabang ini, `PlatformException` salah dipetakan jadi `ServerFailure`.
- [ ] Tambah `focusLockConfig` di `lib/core/constants/storage_keys.dart`, sejajar `focusSession` (`:10`).
- [ ] Buat `lib/features/focus_lock/data/models/focus_lock_config_model.dart` — `fromJson`/`toJson`/`fromDomain`. Field persis seperti §3D.
- [ ] Buat `lib/features/focus_lock/data/datasources/focus_lock_local_data_source.dart` — `@lazySingleton`, `SharedPreferences` + `dart:convert`. Pola ikut `lib/features/read/data/datasources/focus_session_local_data_source.dart`.
- [ ] Buat `lib/features/focus_lock/data/repositories/focus_lock_repository_impl.dart` — `@LazySingleton(as: FocusLockRepository)`. Orkestrasi local storage + `FocusLockService`. **Tidak** ada logika cache di service.
- [ ] Jalankan `dart run build_runner build --delete-conflicting-outputs`.
- [ ] Tulis unit test dengan fake `FocusLockService`. **Wajib**: test yang membuktikan `selectionBlob` diperlakukan sebagai opaque — repository tidak boleh mem-parse, memvalidasi, atau memodifikasi isinya.

### Phase 2 — Presentation BLoC (Tidak Butuh Entitlement)

- [ ] Buat `focus_lock_event.dart`, `focus_lock_state.dart`, `focus_lock_bloc.dart` di `lib/features/focus_lock/presentation/bloc/`. `@injectable`. Pakai `equatable`.
- [ ] State minimal: `FocusLockInitial`, `FocusLockLoading`, `FocusLockReady(config, authStatus, isShieldActive)`, `FocusLockFailure(message)`.
- [ ] Buat `lib/features/focus_lock/presentation/widgets/focus_lock_status_tile.dart` — menampilkan jumlah aplikasi yang diblokir (bukan namanya, lihat §1 batasan 2) dan tombol "Pilih Aplikasi".
- [ ] Pastikan tidak ada satu pun pemanggilan `getIt<UseCase>()` dari widget. Semua lewat `context.read<FocusLockBloc>().add(...)`.
- [ ] Tulis widget test untuk `FocusLockBloc` memakai `blocTest`.

### Phase 3 — iOS Native (Butuh Entitlement untuk Uji di Device)

- [ ] **Spike D-1 lebih dulu, sebelum menulis kode produksi.** Buktikan `FamilyActivitySelection` benar-benar bisa di-encode lalu di-decode kembali setelah app restart. Ini asumsi yang belum diverifikasi, bukan fakta.
- [ ] Buat `ios/Runner/FocusLock/FocusLockManager.swift` — wrapper `AuthorizationCenter` + `ManagedSettingsStore`. Semua API di-guard `#available(iOS 16.0, *)`, kembalikan `UNSUPPORTED_OS` di iOS 15.
- [ ] Buat `ios/Runner/FocusLock/FocusLockChannel.swift` — handler `MethodChannel`, routing 5 method di §6A, error sebagai `FlutterError` dengan `code` yang sesuai.
- [ ] Daftarkan kedua file Swift ke target Runner **lewat Xcode**. Runner pakai `PBXGroup` klasik, jadi file tidak ikut ter-compile hanya dengan ditaruh di folder (lihat §5B).
- [ ] Tambah `setupFocusLockChannel(with:)` di `ios/Runner/AppDelegate.swift`, dipanggil dari `didInitializeImplicitFlutterEngine` (`:22`) sejajar `setupLiveActivityChannel`.
- [ ] Buat `lib/core/services/focus_lock_service.dart` — `@lazySingleton`, `MethodChannel('app.qurafy.quran/focus_lock')`. **Tidak menelan error.**
- [ ] Uji manual di device fisik: authorize, pick, apply, clear. Lihat §8B.

### Phase 4 — UI Wiring di Dua Situs + Copy

- [ ] **Situs 1, fisik.** Apply di `_startFresh()` (`:121`) dan `_restoreSession()` (`:131`) `lib/features/read/presentation/pages/physical_timer_page.dart`.
- [ ] **Situs 1, fisik.** Release di `_clearSession()` (`:190`) — satu funnel, jadi satu titik sisip menutupi keempat pemanggilnya (`:225`, `:346`, `:350`, `:430`).
- [ ] **Situs 1, fisik.** Tambah cabang `resumed` di `didChangeAppLifecycleState` (`:98`) untuk reconcile.
- [ ] **Situs 2, digital.** Apply di `_onReadyToStart()` (`:256-265`) `lib/features/khatam/presentation/pages/khatam_reader_page.dart`, tepat di `_session.start(...)` (`:261`).
- [ ] **Situs 2, digital.** Release di `_onFinishTargetPressed()` (`:271-321`), `_onBack()` (`:323-342`), dan `dispose()` (`:100-108`).
- [ ] **Situs 2, digital.** Tambah cabang `resumed` di `didChangeAppLifecycleState` (`:110-116`), yang saat ini hanya menangani `paused`/`inactive`.
- [ ] **Reconcile cold start.** Di `SplashPage` atau titik masuk pertama setelah login: kalau tidak ada sesi tersimpan tapi `getStatus` bilang shield aktif, panggil `clearShield()`. Ini yang menangani shield orphan setelah app di-kill atau HP di-restart (§1 batasan 6).
- [ ] Sambungkan entry point picker + toggle di `lib/features/read/presentation/widgets/focus_mode_sheet.dart`. Toggle yang ada (`Switch.adaptive` di `:312-321`) dipertahankan — sudah sesuai design system, bukan komponen baru.
- [ ] Tulis ulang copy peringatan di `focus_mode_sheet.dart:349-357` (§3C). Hapus kata "simulasi". Pastikan tidak ada warna merah untuk status diblokir/ditolak.
- [ ] Pastikan copy tidak menyebut nama aplikasi spesifik, hanya jumlah (§1 batasan 2).
- [ ] Jalankan `dart run build_runner build --delete-conflicting-outputs` setelah semua `@injectable` final.

### Phase 5 — Verifikasi & Fallback

- [ ] Jalankan seluruh checklist §8A dan §8B.
- [ ] Tulis dan verifikasi jalur Guided Access (§9).
- [ ] `dart format lib test`
- [ ] `flutter analyze` — nol warning/error baru. Catatan: repo saat ini sudah punya 5 error pra-eksisting di `test/features/home/presentation/bloc/home_bloc_test.dart:194`, `test/features/khatam/domain/khatam_business_rules_test.dart:50`, `:118`, `:154`, dan `test/features/khatam/domain/reading_session_test.dart:64`. Error itu **bukan** dari fitur ini dan tidak boleh ditambah.
- [ ] `flutter test`
- [ ] Catat technical debt: durasi sesi digital belum terpersist (§3B), dan `getIt<...>()` di `initState` masih ada di `physical_timer_page.dart:71-72` serta `khatam_reader_page.dart:80` — keduanya melanggar `AGENTS.md` §2.5. Fitur baru tidak meniru pola itu, tapi dua pelanggaran lama sengaja tidak dibetulkan di task ini karena tidak terkait.

---

## 8. Verifikasi

### 8A. Unit Test Dart (Jalan Tanpa Device, Tanpa Entitlement)

Bisa dijalankan di CI dan di laptop mana pun.

- [ ] `selectionBlob` diperlakukan sebagai opaque: repository tidak mem-parse, memvalidasi, atau memodifikasi isinya.
- [ ] `FocusLockConfigModel.fromJson`/`toJson` round-trip tanpa kehilangan field.
- [ ] `getStatus` yang mengembalikan `isSelectionValid: false` memicu state yang meminta user memilih ulang, bukan apply shield.
- [ ] `PlatformException` dari `FocusLockService` dipetakan ke `PlatformFailure`, **bukan** `ServerFailure`. Ini yang membuktikan cabang baru di `lib/core/usecase/usecase.dart` benar posisinya.
- [ ] `ReconcileFocusLockUseCase` bersifat idempotent: dipanggil dua kali berturut-turut menghasilkan aksi yang sama, bukan clear ganda.
- [ ] Shield orphan: tidak ada sesi tersimpan + `isShieldActive: true` → `clearShield()` dipanggil.
- [ ] `UNSUPPORTED_OS` di iOS 15 memunculkan state yang menjelaskan fitur tidak tersedia, bukan crash dan bukan diam-diam gagal.

### 8B. Manual On-Device (Wajib, Device Fisik)

Tidak bisa dijalankan di Simulator — lihat §8C.

- [ ] Device login iCloud dengan Apple ID aktif.
- [ ] Authorization pertama kali: dialog izin muncul, user setuju, status jadi `approved`.
- [ ] User menolak izin: app menampilkan penjelasan, tidak crash, tidak diam.
- [ ] Picker terbuka, user memilih aplikasi, pilihan bertahan setelah app di-kill dan dibuka lagi.
- [ ] User cancel picker: tidak ada perubahan state, tidak ada shield yang ter-apply.
- [ ] Sesi fisik mulai → buka app yang diblokir → muncul shield bawaan iOS. Tekan "Selesai" → shield hilang.
- [ ] Sesi digital mulai (`KhatamReaderPage` dengan focus mode aktif) → shield aktif. Tekan tombol kembali → shield hilang.
- [ ] Sesi fokus + tekan tombol back → dialog konfirmasi muncul → user batal → shield **tetap aktif**.
- [ ] Force-quit saat sesi fisik → buka app lagi → reconcile mendeteksi sesi tersimpan, shield tetap aktif.
- [ ] Force-quit saat sesi digital → buka app lagi → shield dilepas (perilaku fail-open yang didokumentasikan di §3B, bukan bug).
- [ ] HP di-restart saat shield aktif → buka Qurafy → shield orphan dilepas oleh reconcile cold start.
- [ ] User menghapus aplikasi yang diblokir dari device → `isSelectionValid: false` → app minta memilih ulang.
- [ ] Qurafy sendiri **tidak** ikut terkunci (lihat §1 batasan 1).

### 8C. Kenapa Simulator Tidak Cukup

> **TIDAK BISA dijalankan di iOS Simulator.**

- API `FamilyControls` dan `ManagedSettings` tidak tersedia di Simulator. `AuthorizationCenter.shared.requestAuthorization` gagal, dan `ManagedSettingsStore` tidak berefek.
- Tidak ada UI shield di Simulator karena tidak ada SpringBoard yang bisa di-shield.
- Authorization Center butuh login iCloud dengan Apple ID aktif, yang tidak tersedia di Simulator.

Ini berbeda dengan Live Activity, yang **bisa** jalan di Simulator (lihat `docs/focus-mode-stopwatch-persistence.md` §4B). Jangan asumsikan keduanya sama.

Yang **bisa** dikerjakan tanpa device: seluruh Phase 1 dan Phase 2 (Dart murni) lewat `flutter test`. Yang **tidak bisa**: semua verifikasi §8B.

---

## 9. Fallback: Guided Access (Bisa Rilis Tanpa Entitlement)

Jalur ini bisa dirilis **sekarang**, tanpa menunggu approval Apple dan tanpa entitlement apa pun. Trade-off-nya: kontrolnya jauh lebih kasar.

### Cara kerja

User mengaktifkan **Guided Access** secara manual di **Settings → Accessibility → Guided Access**, lalu menyalakannya dengan triple-click Side Button. Device terkunci pada Qurafy sampai user mematikannya dengan Face ID / Touch ID / passcode.

### Yang bisa dan tidak bisa dilakukan app

- **BISA dibaca**: `UIAccessibility.isGuidedAccessEnabled` dan notifikasi `UIAccessibility.guidedAccessStatusDidChangeNotification`.
- **TIDAK BISA**: mengaktifkan atau mematikan Guided Access secara programatik. Tidak ada API-nya. User harus menyalakan sendiri.

Karena app tidak bisa menyalakannya, Guided Access adalah fitur **edukasi + deteksi**, bukan fitur yang bisa dijamin jalan. Qurafy bisa mendeteksi bahwa Guided Access aktif dan menyesuaikan UI (mis. menyembunyikan tombol keluar, atau menampilkan badge "Device terkunci"), tapi tidak bisa memaksa.

### Kapan dipakai

- **Sekarang**, sementara entitlement Family Controls belum di-approve.
- **Seterusnya**, sebagai jalur untuk user yang tidak mau memberi izin Screen Time.
- **iOS 15**, di mana API Screen Time tidak tersedia sama sekali (§1 batasan 5).

### Perbedaan perilaku yang harus jelas di UI

|                                | Shield (Family Controls) | Guided Access                               |
| ------------------------------ | ------------------------ | ------------------------------------------- |
| Perlu approval Apple           | Ya                       | Tidak                                       |
| Perlu izin user di dalam app   | Ya (dialog sistem)       | Tidak ada dialog                            |
| Perlu setup manual di Settings | Tidak                    | Ya                                          |
| Bisa diaktifkan app            | Ya                       | **Tidak** — user harus triple-click sendiri |
| Cakupan                        | hanya app yang dipilih   | seluruh device                              |
| Bisa dipakai di iOS 15         | Tidak (butuh iOS 16)     | Ya                                          |

Karena Guided Access mengunci **seluruh** device termasuk Qurafy, app tidak bisa keluar sendiri. Ini harus disebut di copy edukasinya, supaya user tidak panik saat tidak bisa keluar.

---

## 10. Di Luar Scope v1

Daftar ini sengaja eksplisit supaya tidak ada yang mengira sudah tercakup.

- **`ShieldConfigurationExtension` dan custom shield UI.** v1 memakai tampilan shield bawaan iOS. Kustomisasi (logo Qurafy, teks "Waktunya baca Quran", tombol custom) butuh target extension baru di Xcode plus App Group untuk berbagi data dengan main app. Bukan v1.
- **`ShieldActionExtension`.** Butuh kalau tombol di layar shield harus melakukan sesuatu selain perilaku bawaan.
- **Target `DeviceActivityMonitor` extension.** Tidak dibutuhkan karena sesi dikendalikan user dari dalam app (§2B).
- **Blokir otomatis berdasarkan jadwal.** Mis. "setiap hari 05:00–06:00 semua app terkunci". Butuh `DeviceActivitySchedule` dan extension. Bukan v1.
- **Laporan pemakaian / Device Activity Report.** Butuh `DeviceActivityReport` extension dan otorisasi tambahan.
- **Memilih aplikasi dari dalam layar Settings.** Entry point v1 hanya di `FocusModeSheet` (§7 Phase 4). Settings menyusul.
- **Nama aplikasi di UI.** Apple tidak membocorkannya (§1 batasan 2). Tidak akan pernah masuk scope dengan API yang ada.
- **Mempersistensikan durasi sesi digital.** Diperlukan untuk memperbaiki keterbatasan force-quit di §3B, tapi mengubah `reading_session_controller.dart` adalah perubahan tak terkait dan dilarang `AGENTS.md` §7.4 untuk dibundel di sini. Technical debt terpisah.
- **Refactor `getIt<...>()` di `initState`.** `physical_timer_page.dart:71-72` dan `khatam_reader_page.dart:80` melanggar `AGENTS.md` §2.5. Fitur ini tidak menambah pelanggaran baru, tapi tidak juga memperbaiki yang lama — itu commit terpisah.
- **Android.** Bukan bagian dari dokumen ini. Spec dan daftar out-of-scope-nya sendiri ada di `docs/focus-mode-android-roadmap.md`.
