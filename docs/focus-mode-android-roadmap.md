# Plan: Focus Mode App Lock — Android

**Status dokumen:** rencana implementasi. Belum ada kode Android ditulis.
**Scope v1:** sesi baca **fisik** (`PhysicalTimerPage`) dan **digital** (`KhatamReaderPage`) — sama seperti iOS.
**Prasyarat baca:** `docs/focus-mode-app-lock-ios-android.md` (§1, §3, §4, §6, §7).
**Dokumen ini adalah spec Android.** Kalau ada konflik dengan `docs/prd-mvp.md`, `docs/prd-mvp.md` menang.

Dokumen ini memakai penomoran keputusan `D-AD-*` supaya tidak bentrok dengan `D-1..D-5` di dokumen iOS.

---

## 1. Kenapa Dokumen Terpisah

Dokumen iOS+Android yang ada menyisakan Android sebagai §2C setebal delapan baris, ditandai ditunda. Sekarang Android dikerjakan, dan delapan baris itu tidak cukup untuk tiga alasan:

1. **Model izinnya beda total.** iOS punya satu gerbang (entitlement + `AuthorizationCenter`). Android punya dua izin sistem terpisah yang diaktifkan manual user di Settings, plus satu service yang harus hidup terus. §2C tidak menyebut service sama sekali.
2. **Tidak ada `FamilyActivityPicker`.** iOS memanggil picker bawaan sistem. Android tidak punya padanannya, jadi ini menambah **satu layar Flutter baru** dan **satu route baru** — perubahan yang tidak ada di dokumen iOS.
3. **Arah kegagalannya kebalikan.** iOS fail-closed (shield bertahan melewati force-quit dan reboot). Android fail-open (proses mati = blocking hilang). Konsekuensinya ke reconcile, ke copy UI, dan ke janji ke user berbeda.

Bagian §2C dan §10 dokumen iOS tetap ada, tapi diubah jadi penunjuk ke dokumen ini. Tidak ada isi yang dihapus diam-diam.

---

## 2. Batasan Platform Android (Keras)

Enam batasan di bawah ini bukan preferensi desain. Ini bentuk platformnya, dan semuanya harus tercermin di kode dan di copy UI.

1. **Tidak ada `FamilyActivityPicker`.** Android tidak punya UI pemilihan aplikasi milik sistem yang bisa dipanggil app pihak ketiga. Picker harus dibuat sendiri: satu layar Flutter baru, satu route baru di `core/router/app_router.dart`.
2. **Nama dan ikon aplikasi terlihat.** Android tidak menyembunyikan identitas aplikasi seperti Apple. Package name, label, dan ikon bisa dibaca app pihak ketiga. Jadi copy UI **boleh** menyebut nama aplikasi. Ini kebalikan dari batasan iOS §1 nomor 2.
3. **Penegakan dilakukan proses Qurafy, bukan OS.** Overlay adalah window milik proses Qurafy. Kalau proses itu mati — user force-quit, OEM memory killer, atau reboot — blocking **hilang seluruhnya** dan tidak ada yang melepasnya karena memang tidak ada yang tersisa. Arah kegagalan Android: **fail-open**.
4. **Butuh foreground service + notifikasi persisten.** Android 8+ membunuh proses background yang tidak punya foreground service. Guard tidak mungkin hidup tanpa service, dan service tidak mungkin hidup tanpa notifikasi yang terlihat user. Notifikasi persisten itu **wajib**, bukan pilihan desain, dan tidak bisa disembunyikan.
5. **Overlay menutupi, tidak menutup.** Aplikasi yang diblokir tetap berjalan di bawahnya (musik lanjut, unduhan lanjut, panggilan lanjut). Tombol Home dan Recents tetap berfungsi. Overlay **tidak bisa** menutupi launcher, notification shade, power menu, dan Settings.
6. **`TYPE_APPLICATION_OVERLAY` butuh API 26.** `minSdk` proyek ini 24 (`FlutterExtension.kt:26`), jadi API 24–25 butuh cabang `TYPE_PHONE` (deprecated tapi masih jalan). Layar dengan API < 24 tidak ada, jadi tidak perlu dipikirkan.

Konsekuensi jujur dari batasan 5: **user yang mau membuka Settings dan mencabut izin overlay bisa melakukannya kapan saja di tengah sesi.** Tidak ada cara mencegahnya di Android tanpa jadi device owner (MDM). Sama seperti iOS tidak bisa mencegah user mencabut Screen Time. Ini keterbatasan platform, bukan bug, dan tidak perlu dikejar.

---

## 3. Strategi Teknis

Blocking = **deteksi** (siapa yang sedang di depan) × **penegakan** (tutup dengan overlay). Penegakan sudah pasti: overlay full-screen. Yang perlu diputuskan hanya cara deteksinya.

### A. Penegakan — Overlay (`TYPE_APPLICATION_OVERLAY`)

Window `MATCH_PARENT` × `MATCH_PARENT` yang digambar di atas aplikasi lain, berisi pesan "Kembali ke Qurafy, waktu fokus sedang berjalan" dan satu tombol yang membawa user balik ke Qurafy. Dipasang lewat `WindowManager.addView`, dilepas lewat `removeView`.

Tiga hal yang harus benar:

- **Tombol Back harus tertelan overlay.** Kalau tidak, user menekan Back dan kembali ke aplikasi terblokir di bawahnya — overlay-nya masih ada tapi aplikasinya kelihatan. Ini butuh window yang bisa menerima key event, dan detailnya diverifikasi di device pada Phase A3.
- **Overlay tidak boleh menutupi Qurafy sendiri.** Kalau package Qurafy masuk daftar blokir, user terkunci dari aplikasinya sendiri. Sama seperti batasan iOS §1 nomor 1 — package sendiri di-skip di detektor, bukan disaring di UI.
- **Satu instance saja.** Detektor berjalan tiap 500 ms; tanpa penjagaan, satu aplikasi terblokir bisa memasang puluhan overlay. Perlu flag "overlay sedang tampil" + package yang sedang ditutup.

### B. Deteksi — Dua Route

**Route A — `UsageStatsManager.queryEvents()` polling.** Query event `MOVE_TO_FOREGROUND` (`ACTIVITY_RESUMED` di API 29+, nilai int sama) sejak polling terakhir, ambil package terakhir yang naik ke depan. Interval 500 ms. Butuh izin `PACKAGE_USAGE_STATS`, yang diaktifkan user manual di **Settings → Special app access → Usage access**.

**Route B — `AccessibilityService.onAccessibilityEvent(TYPE_WINDOW_STATE_CHANGED)`.** Event didorong sistem, jadi deteksi **instan** dan tanpa polling — lebih hemat baterai. Butuh `BIND_ACCESSIBILITY_SERVICE`, diaktifkan user manual di **Settings → Accessibility**.

| | Route A (UsageStats) | Route B (Accessibility) |
|---|---|---|
| Latency deteksi | 500 ms – 1 s | instan |
| Baterai | polling terus selama sesi | event-driven, lebih hemat |
| Izin yang diminta user | Usage access | Accessibility service |
| Play Console | tanpa deklarasi tambahan | **butuh deklarasi Accessibility API + review manual** |
| Risiko rilis | rendah | menengah — review bisa menolak, butuh video demo |

**Rekomendasi v1: Route A saja.** Alasannya bukan teknis — Route B memang lebih baik secara teknis. Alasannya rilis: deklarasi Accessibility API di Play Console menambah satu gerbang review manual di jalur rilis, persis jenis gerbang yang sekarang sedang menahan fitur iOS. Latency 500 ms tidak terasa mengganggu untuk kasus pakai ini (user membuka Instagram, setengah detik kemudian tertutup overlay).

Route B tetap dicatat sebagai upgrade yang disengaja, bukan dibuang. Bentuk kodenya disiapkan supaya bisa ditambah tanpa mengubah Dart: detektor adalah interface dengan dua implementasi, dan Dart tidak pernah tahu yang mana yang jalan.

### C. Yang Ditolak

**`startLockTask()` / Screen Pinning — ditolak.** Mengunci seluruh device ke Qurafy. User tidak bisa pindah aplikasi sama sekali, termasuk aplikasi yang tidak masuk daftar blokir, termasuk saat butuh menjawab telepon. Ini produk yang berbeda, bukan implementasi lain dari produk yang sama. Tidak masuk scope, dalam bentuk apa pun.

**Jadwal blokir otomatis (mis. "setiap hari 05:00–06:00").** Butuh `AlarmManager` + pengecualian, dan tidak ada sesi baca yang jadi acuannya. Di luar scope v1.

**Device owner / MDM.** Satu-satunya cara menutup celah "user bisa mencabut izin di tengah sesi" (batasan 6). Tidak proporsional untuk aplikasi konsumen.

---

## 4. Arsitektur & Aliran Data

Abstraksi lintas platform tetap **di level repository**, sama seperti yang sudah ditulis di §2C dokumen iOS. Yang berubah hanya isi `FocusLockService` dan satu tambahan layar.

```
FocusModeSheet ──pick──> FocusLockBloc ──> FocusLockUseCases
                                              │
PhysicalTimerPage ──┐                         ▼
KhatamReaderPage ───┴──apply/release──> FocusLockRepository (domain)
                                              │
                                              ▼
                                    FocusLockRepositoryImpl
                                       │                │
                                       ▼                ▼
                    FocusLockLocalDataSource      FocusLockService
                       (SharedPreferences)      (MethodChannel
                    StorageKeys.focusLockConfig   com.qurafy.app/focus_lock)
                                                        │
                                                        ▼
                                          ┌─────────────┴─────────────┐
                                          ▼                           ▼
                                    iOS (sudah ada)            Android (baru)
                                    FocusLockChannel.swift     FocusLockChannel.kt
                                    FocusLockManager.swift     FocusLockManager.kt
                                                               ForegroundAppDetector.kt
                                                               FocusOverlay.kt
                                                               FocusGuardService.kt
```

Perbedaan alur yang nyata dibanding iOS:

1. **`pickApps` tidak lagi memanggil picker native.** Di Android, `FocusLockAppsPickRequested` pada BLoC mengarahkan ke **layar Flutter** `FocusLockAppPickerPage` (route baru), bukan memanggil `pickApps` di channel. Layar itu meminta daftar aplikasi terpasang lewat method channel baru (`listInstalledApps`), menampilkannya, lalu menyimpan hasil pilihan sebagai daftar package name. Jadi method `pickApps` **tidak pernah dipanggil di Android**.
2. **`applyShield` menerima daftar package, bukan blob.** Android tidak punya token opaque. Argumennya `packages: List<String>`. Nama method tetap sama supaya `FocusLockService` tetap satu pintu.
3. **`applyShield` di Android sekaligus menyalakan guard.** Di iOS, apply shield hanya menulis ke `ManagedSettingsStore` dan selesai. Di Android masih ada langkah kedua: menyalakan foreground service. Menggabungkannya ke dalam `applyShield` lebih sedikit method dan lebih kecil kemungkinan lupa. `clearShield` melakukan kebalikannya: matikan service, lepas overlay, hapus daftar.
4. **Reconcile cold start jadi jauh lebih sederhana.** Di iOS, shield bertahan melewati reboot sehingga `SplashPage` harus membereskan shield yatim. Di Android tidak ada yang bertahan: proses mati = service mati = overlay mati. Reconcile tetap dipanggil agar kontraknya seragam, tapi di Android hasilnya hampir selalu `none`.
5. **Kegagalan apply harus terlihat.** Sama seperti iOS: `FocusLockService` tidak menelan error. Sesi fokus yang jalan tanpa guard adalah janji palsu ke user, dan itu harus muncul sebagai `FocusLockFailure`, bukan diam.

---

## 5. Keputusan yang Menunggu Konfirmasi

| ID | Pertanyaan | Rekomendasi | Blocking? |
|---|---|---|---|
| **D-AD-1** | Bentuk `FocusLockConfig` untuk Android. iOS memakai `selectionBlob` opaque; Android butuh daftar package yang bisa dibaca Dart (picker harus tahu mana yang sudah tercentang). | Tambah field `blockedPackages: List<String>` di entity + model. iOS tetap memakai `selectionBlob` dan meninggalkan `blockedPackages` kosong; Android sebaliknya. `hasSelection` jadi sadar-platform. | Ya — menyentuh entity, model, repository, dan test iOS |
| **D-AD-2** | Overlay digambar sebagai apa. | **Native Android View di Kotlin**, di-styling tangan memakai token `docs/design-system.md`. Alternatif (FlutterEngine kedua di dalam service) menambah dependency dan ±40 MB memori per instance hanya untuk satu layar statis. | Ya — butuh persetujuan desain |
| **D-AD-3** | Di mana layar picker duduk dan route-nya. | `lib/features/focus_lock/presentation/pages/focus_lock_app_picker_page.dart`, route `focusLockAppPickerPath` di `core/router/app_router.dart`. Fitur `focus_lock` yang memiliki layarnya; `read` hanya mengirim event. | Tidak — tapi route baru wajib menurut AGENTS.md §2.2 |
| **D-AD-4** | Route deteksi: UsageStats (A) atau Accessibility (B). | Route A untuk v1 (§3B). Detektor dibuat sebagai interface supaya Route B bisa masuk tanpa mengubah Dart. | Tidak |
| **D-AD-5** | Perilaku service saat user menggeser Qurafy dari Recents. | `android:stopWithTask="false"` + `onTaskRemoved` memeriksa ulang apakah sesi masih hidup; kalau ya, service lanjut dan overlay menyediakan jalan kembali ke Qurafy. Kalau tidak, service berhenti sendiri. | Tidak |
| **D-AD-6** | Pemetaan status izin Android ke `FocusLockAuthStatus` yang sudah ada (`approved`/`denied`/`notDetermined`/`unsupported`). | `approved` kalau **kedua** izin (usage access + overlay) sudah ada; `notDetermined` kalau user belum pernah memberi dan belum menolak (baris tile bisa ditekan untuk membuka Settings); `denied` kalau salah satu pernah diberikan lalu dicabut; `unsupported` untuk API < 26. **Tidak menambah nilai enum baru** supaya kontrak lintas platform tetap utuh. | Ya — menentukan copy subtitle tile dan perilaku tombol |

### D-AD-5 — catatan implementasi

`onTaskRemoved` terpasang di `FocusGuardService.kt` dan berhenti sendiri, seperti rekomendasi di tabel. Cabang "kalau sesi masih hidup, service lanjut" tidak pernah tercapai, jadi tidak ditulis sebagai kondisi: sesi baca hidup di dalam Activity Flutter, dan swipe dari Recents justru mematikan Activity itu. Tidak ada sesi hidup yang tersisa untuk dijaga pada titik itu.

Ditambah satu jaring pengaman di luar tabel: `MainActivity.onCreate`/`onDestroy` menandai `FocusLockManager.setHostAlive(...)`, dan tiap putaran polling memeriksa `isHostAlive()`. Ini menutup jalur yang tidak lewat `onTaskRemoved` — Activity dibunuh sistem untuk menghemat memori. Hasil akhirnya sama dengan maksud D-AD-5: Activity mati berarti penjagaan berhenti.

### D-AD-2 perlu dibahas terpisah

Overlay adalah **komponen visual baru yang tidak ada di `docs/design-system.md`**. AGENTS.md §3 berbunyi: kalau design system tidak mencakup kasusnya, berhenti dan tanya dulu. Karena itu bagian ini tidak diputuskan sendiri di dokumen ini.

Yang diajukan — sketsa kasar, bukan spesifikasi final:

```
┌──────────────────────────────────┐
│                                  │
│                                  │
│              (ikon)              │   ikon gembok, outline,
│                                  │   warna accent, ukuran besar
│                                  │
│      Waktu fokus sedang          │   heading, ink, bold
│           berjalan               │
│                                  │
│   Selesaikan bacaanmu dulu       │   body, muted
│   sebelum membuka aplikasi       │
│   lain.                          │
│                                  │
│   ┌────────────────────────────┐ │
│   │     Kembali ke Qurafy      │ │   tombol, bg ink,
│   └────────────────────────────┘ │   teks paper, radius 12
│                                  │
│                                  │
└──────────────────────────────────┘
```

Token yang dipakai, dari `docs/design-system.md` §2: latar `paper`, teks judul `ink`, teks sekunder `muted`, ikon dan aksen `accent`. **Tanpa gradient** (AGENTS.md §3: maksimal satu per layar, dan itu untuk hero banner). **Tanpa warna merah** — tidak ada keadaan darurat di sini, overlay ini penanda, bukan peringatan.

Yang perlu diputuskan sebelum Phase A3 dikerjakan:

- Susunan persisnya (satu baris pesan atau dua, ada tidaknya judul terpisah).
- Apakah perlu penanda durasi sisa ("12:34 tersisa") atau tidak. Itu butuh data dari sesi, dan berarti overlay perlu tahu state sesi lewat channel tambahan — biaya naik.
- Apakah nama aplikasi yang diblokir disebut ("Instagram terkunci") atau cukup generik. Android mengizinkan menyebut nama, tapi menampilkan ikon aplikasi pihak ketiga di overlay Qurafy adalah keputusan merek, bukan keputusan teknis.

Kalau ketiganya tidak diputuskan, Phase A1 dan A2 tetap bisa jalan — keduanya tidak menyentuh overlay sama sekali.

---

## 6. File Structure Checklist

### A. Kotlin (`android/`)

```
android/app/src/main/
├── AndroidManifest.xml                          # UBAH
└── kotlin/id/qurafy/app/
    ├── MainActivity.kt                          # UBAH
    └── focuslock/                               # BARU, satu folder
        ├── FocusLockChannel.kt                  # handler MethodChannel
        ├── FocusLockManager.kt                  # izin, apply/clear, status
        ├── InstalledAppsReader.kt               # daftar aplikasi + ikon untuk picker
        ├── ForegroundAppDetector.kt             # interface + implementasi UsageStats
        ├── FocusOverlay.kt                      # WindowManager + View overlay
        └── FocusGuardService.kt                 # foreground service
```

Konvensi nama folder `focuslock/` (huruf kecil, tanpa garis bawah) mengikuti gaya package Kotlin. Berbeda dari `ios/Runner/` yang menaruh semua file flat — di sisi Android subfolder justru wajib, karena `MainActivity.kt` berada di root package dan tidak boleh tercampur.

Tidak ada file Gradle baru. Tidak ada dependency baru: seluruh API yang dibutuhkan (`UsageStatsManager`, `WindowManager`, `NotificationManager`, `AppOpsManager`) ada di Android SDK.

`AndroidManifest.xml` bertambah:

| Tambahan | Alasan |
|---|---|
| `<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" />` | Route A. Izin ini tidak diberikan lewat dialog — hanya menandai bahwa app memakainya; user tetap harus mengaktifkan manual di Settings |
| `<uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />` | Overlay. Sama, diaktifkan manual lewat `ACTION_MANAGE_OVERLAY_PERMISSION` |
| `<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />` | Service |
| `<uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE" />` | Wajib API 34+ |
| `<service android:name=".focuslock.FocusGuardService" ...>` | Deklarasi service, termasuk `foregroundServiceType="specialUse"` dan blok `<property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" ...>` untuk API 34+ |

`POST_NOTIFICATIONS` sudah ada di manifest — dibutuhkan notifikasi persisten di Android 13+, jadi tidak perlu ditambah.

`MainActivity.kt` saat ini 115 byte dan hanya berisi `class MainActivity : FlutterActivity()`. Bertambah satu override `configureFlutterEngine` yang memanggil `setupFocusLockChannel(...)`, sejajar dengan pola `AppDelegate.swift` di iOS.

### B. Dart (`lib/`)

```
lib/core/services/focus_lock_service.dart                       # UBAH
lib/features/focus_lock/domain/entities/focus_lock_config.dart   # UBAH  (D-AD-1)
lib/features/focus_lock/data/models/focus_lock_config_model.dart # UBAH  (D-AD-1)
lib/features/focus_lock/presentation/pages/focus_lock_app_picker_page.dart  # BARU
lib/features/focus_lock/presentation/bloc/focus_lock_bloc.dart   # UBAH: cabang platform
lib/core/router/app_router.dart                                  # UBAH: 1 route
```

Perubahan di `focus_lock_service.dart` yang paling menentukan: getter `_isUnavailable` sekarang berbunyi `!_isIos || _isDisabled`, yang membuat seluruh Android jatuh ke `unsupported`. Getter itu harus jadi sadar-platform — `Platform.isIOS || Platform.isAndroid` — dan setiap method memilih bentuk argumen sesuai platform. Ini bukan penambahan satu baris; lima method di file itu semuanya bercabang.

---

## 7. MethodChannel Contract — Android

Channel tetap satu: `com.qurafy.app/focus_lock`. Empat dari lima method iOS dipakai ulang dengan argumen berbeda. Dua method baru khusus Android.

| Method | Arah | Android | Catatan |
|---|---|---|---|
| `requestAuthorization` | Dart → native | Dipertahankan. Mengembalikan `approved` hanya kalau usage access **dan** overlay sudah ada; selain itu `notDetermined`. Tidak membuka dialog apa pun | D-AD-6 |
| `pickApps` | Dart → native | **Tidak dipakai di Android.** Picker adalah layar Flutter (§4) | — |
| `listInstalledApps` | Dart → native | **Baru.** Mengembalikan daftar `{packageName, label, iconPngBase64, isSystem}` untuk aplikasi yang bisa diluncurkan user | Dipakai `FocusLockAppPickerPage` |
| `applyShield` | Dart → native | Argumen `packages: List<String>`, bukan `selectionBlob`. Menyimpan daftar **dan** menyalakan guard service | §4 butir 3 |
| `clearShield` | Dart → native | Mematikan service, melepas overlay, menghapus daftar | — |
| `getStatus` | Dart → native | Bentuk balikan sama: `isShieldActive`, `isSelectionValid`, `authStatus`. `isSelectionValid` = service benar-benar sedang jalan untuk daftar yang tersimpan | — |
| `openUsageAccessSettings` | Dart → native | **Baru.** Membuka `Settings.ACTION_USAGE_ACCESS_SETTINGS` | Untuk tombol di subtitle tile |
| `openOverlaySettings` | Dart → native | **Baru.** Membuka `Settings.ACTION_MANAGE_OVERLAY_PERMISSION` dengan `package:` Qurafy | idem |

iOS → Dart tetap tidak ada di Android juga. Reconcile tetap tarik-ulang lewat `getStatus` saat `AppLifecycleState.resumed`, seperti §6B dokumen iOS.

---

## 8. Roadmap Fase

Tidak ada long-lead eksternal di Android. Beda dari iOS yang tertahan entitlement Apple, di sini Phase A1 bisa mulai hari ini. Yang ada hanya keputusan D-AD yang harus dijawab sebelum fase terkait.

### Phase A0 — Keputusan

- [x] Jawab **D-AD-1** (bentuk config) — blocking untuk A1.
- [x] Jawab **D-AD-2** (desain overlay) — blocking untuk A3, bukan A1/A2.
- [x] Jawab **D-AD-6** (pemetaan status izin) — blocking untuk A1.
- [x] Konfirmasi **D-AD-3**, **D-AD-4**, **D-AD-5**.

### Phase A1 — Dart: platform dispatch + bentuk config

Tidak menyentuh native sama sekali, jadi bisa dikerjakan tanpa device Android.

- [x] `FocusLockConfig` + model: tambah `blockedPackages` (D-AD-1).
- [x] `FocusLockService`: ganti `_isUnavailable` jadi sadar-platform; lima method bercabang argumen.
- [x] Method channel baru: `listInstalledApps`, `openUsageAccessSettings`, `openOverlaySettings`.
- [x] `FocusLockBloc`: `FocusLockAppsPickRequested` di Android mengarah ke route picker, bukan memanggil `pickApps`.
- [ ] Unit test: config dengan `blockedPackages` bertahan lewat round-trip JSON; iOS dengan `selectionBlob` tidak berubah perilakunya. — **dilewati atas permintaan user** (deviasi sadar dari AGENTS.md §2.11), utang yang harus dibayar sebelum rilis.
- [x] Gerbang AGENTS.md §2.11: `dart format lib test`, `flutter analyze`, test relevan. — `dart format` bersih; `flutter analyze` menyisakan 5 error lama di luar focus lock (`home_bloc_test.dart:194`, `khatam_business_rules_test.dart:50/118/154`, `reading_session_test.dart:64`), tidak ada temuan baru.

### Phase A2 — Kotlin: izin dan channel

Belum ada overlay, belum ada deteksi. Bisa dites dengan memanggil method dari Dart manual.

- [x] `FocusLockChannel.kt` + `setupFocusLockChannel(...)` di `MainActivity.kt`.
- [x] `FocusLockManager.kt`: cek `AppOpsManager` untuk usage access, `Settings.canDrawOverlays` untuk overlay, `getStatus`.
- [x] `InstalledAppsReader.kt`: `PackageManager.queryIntentActivities` untuk `ACTION_MAIN` + `CATEGORY_LAUNCHER`, ikon di-encode PNG base64.
- [ ] Verifikasi: `listInstalledApps` mengembalikan daftar yang masuk akal, `requestAuthorization` melaporkan status izin dengan benar. — butuh device Android; baru bisa dijalankan setelah dua blocker Gradle di bawah beres.

### Phase A3 — Kotlin: overlay dan guard service

Inti fiturnya. Butuh D-AD-2 sudah dijawab.

- [x] `FocusOverlay.kt`: pasang/lepas window, cabang `TYPE_APPLICATION_OVERLAY` (26+) dan `TYPE_PHONE` (24–25), tombol Back tertelan, tombol "Kembali ke Qurafy" membuka Qurafy.
- [x] `ForegroundAppDetector.kt`: interface + implementasi `UsageStatsManager` dengan interval 500 ms.
- [x] `FocusGuardService.kt`: foreground service, notifikasi persisten, `stopWithTask="false"` (D-AD-5), siklus hidup penuh (start, stop, `onDestroy` melepas overlay).
- [x] Penjagaan satu-instance overlay (§3A).
- [ ] Verifikasi awal: satu sesi fiktif yang menyalakan service dan memblokir satu package. — butuh device Android. Yang sudah bisa dikerjakan tanpa device: seluruh sumber Kotlin A3 dikompilasi bersih lewat `K2JVMCompiler` (0 error, 0 warning) di luar Gradle, karena Gradle masih tertahan dua blocker di §8.

### Phase A4 — Wiring Dua Situs

Sama seperti Phase 4 iOS, karena abstraksinya di level repository. Tidak ada perubahan baru di halaman sesi selain yang sudah ada.

- [x] Sesi fisik (`physical_timer_page.dart`): pastikan apply/release yang sudah terpasang ikut memanggil jalur Android.
- [x] Sesi digital (`khatam_reader_page.dart`): idem.
- [x] `focus_mode_sheet.dart`: subtitle tile berhenti berbunyi "Perlu iOS 16 ke atas." saat berjalan di Android; cabang `unsupported` jadi sadar-platform.
- [x] Overlay dan guard dilepas di semua jalur keluar sesi, termasuk `dispose()`.

### Phase A5 — Verifikasi dan Rilis

- [ ] Unit test Dart hijau.
- [ ] Checklist manual device §9 lulus.
- [ ] Tidak ada kebocoran service: setelah sesi selesai, tidak ada notifikasi persisten tersisa dan tidak ada overlay tersisa.
- [ ] `FeatureFlags.focusLockEnabled` dinyalakan `true` — setelah checklist lulus, tidak sebelum.

### Blocker Gradle — pre-existing, di luar fitur ini

Dua hal ini membuat `flutter run`/`flutter build` tidak bisa dipakai untuk verifikasi A2/A3/A5 di device. Keduanya **bukan** berasal dari kerja focus lock, dan keduanya sudah ada di `main`:

1. **Versi plugin google-services bentrok.** `android/settings.gradle.kts` memakai `com.google.gms.google-services` **4.4.2**, sementara `android/build.gradle.kts` baris 26–28 mendeklarasikan ulang plugin yang sama dengan versi **4.5.0**. Satu versi harus dihapus dari salah satu sisi.
2. **`Product Flavor uat contains custom resource values, but the feature is disabled.`** `productFlavors` memakai `resValue("string", "app_name", …)`, dan di AGP 9 (dipaksa lewat `android.newDsl=false` di `gradle.properties`) fitur itu perlu dinyalakan dulu dengan `buildFeatures { resValues = true }` di `android/app/build.gradle.kts`.

Keduanya menunggu keputusan user sebelum diubah (AGENTS.md §8). Sampai beres, verifikasi Kotlin dikerjakan di luar Gradle: seluruh sumber A3 dikompilasi langsung dengan `K2JVMCompiler` memakai `android.jar` API 36 dan jar Flutter embedding dari cache Gradle.

---

## 9. Verifikasi

### A. Unit test Dart (jalan tanpa device)

Kelima poin di bawah **dilewati atas permintaan user** untuk pass integrasi ini (deviasi sadar dari AGENTS.md §2.11). Ini utang yang harus dibayar sebelum `FeatureFlags.focusLockEnabled` dinyalakan, bukan pekerjaan yang boleh hilang.

- [ ] `FocusLockConfig` dengan `blockedPackages` round-trip JSON tanpa kehilangan elemen.
- [ ] Config iOS lama (hanya `selectionBlob`) tetap terbaca — tidak ada migrasi yang merusak data user yang sudah ada.
- [ ] `FocusLockService` di platform non-iOS/non-Android tetap mengembalikan `unsupported`.
- [ ] `_focusLockSubtitle` mengembalikan string Android yang benar untuk tiap `authStatus`.
- [ ] Test yang sudah ada di `test/features/khatam/domain/` tidak berubah perilakunya.

### B. Checklist Manual di Device

Prasyarat: `FeatureFlags.focusLockEnabled` sudah `true`. Selama masih `false`, blok Focus Mode tidak dirender sama sekali dan checklist ini tidak bisa dimulai.

- [ ] **Izin usage access.** Pertama kali menekan "Pilih", app mengarahkan ke Settings usage access. Setelah diaktifkan dan kembali, status tile berubah — tidak diam, tidak crash.
- [ ] **Izin overlay.** Alur yang sama untuk overlay.
- [ ] **Picker.** Daftar aplikasi terpasang muncul dengan nama dan ikon asli. Pilihan bertahan setelah app di-kill dan dibuka lagi.
- [ ] **Sesi fisik.** Mulai sesi → keluar ke aplikasi terblokir → overlay muncul dalam ≤ 1 detik → tombol "Kembali ke Qurafy" membawa balik ke Qurafy → selesaikan target → overlay tidak pernah muncul lagi.
- [ ] **Sesi digital.** Sama, untuk jalur `KhatamReaderPage`.
- [ ] **Tombol Back di overlay.** Tekan Back saat overlay tampil → tetap di overlay, tidak menembus ke aplikasi di bawahnya.
- [ ] **Aplikasi tidak terblokir.** Buka aplikasi yang **tidak** ada di daftar → tidak ada overlay.
- [ ] **Qurafy sendiri.** Jangan pernah memblokir Qurafy; tambahkan package Qurafy ke daftar secara manual kalau perlu untuk membuktikan detektornya menolak.
- [ ] **Force-quit.** Kill Qurafy saat sesi jalan → overlay dan notifikasi ikut hilang (fail-open, §2 batasan 3). Buka Qurafy lagi → state sesi konsisten dengan yang ditampilkan UI.
- [ ] **Reboot.** Ulang device saat sesi jalan → tidak ada blocking tersisa, tidak ada service hantu.
- [ ] **Sesi biasa** (Focus Mode mati) → tidak ada notifikasi, tidak ada service, tidak ada blocking.
- [ ] **Baterai.** Satu sesi 15 menit dengan layar hidup: tidak ada anomali baterai yang terlihat user.
- [ ] **OEM killer.** Ulangi uji sesi di device Xiaomi/Realme/Oppo/Vivo kalau ada — MIUI dan ColorOS membunuh foreground service kalau app belum di-allowlist "Autostart" dan "Battery: no restrictions". Catat di dokumen ini kalau perlu instruksi tambahan untuk user.

### C. Kenapa Emulator Tidak Cukup

Emulator bisa dipakai untuk Phase A2 dan sebagian A3. Yang **tidak** bisa dipercaya di emulator:

- Perilaku OEM memory killer — emulator tidak menirunya sama sekali.
- Perilaku baterai dan latensi polling di perangkat nyata.
- Izin overlay dan usage access di beberapa image emulator berperilaku berbeda dari device.
- Tombol Back dan gestur navigasi.

Checklist §9B dijalankan di device fisik, minimal satu device dengan API 34+ dan satu dengan API 26–28 kalau tersedia.

---

## 10. Play Console dan Rilis

- **Tidak ada akun berbayar yang dibutuhkan untuk mengerjakan atau menguji fitur ini.** Sideload APK ke device sendiri sudah cukup. Play Console (USD 25 sekali bayar) hanya dibutuhkan saat mau mempublikasikan, dan tidak ada pre-approval untuk fitur ini.
- **Route A (UsageStats + overlay) tidak butuh deklarasi Play.** `PACKAGE_USAGE_STATS` dan `SYSTEM_ALERT_WINDOW` bukan izin runtime yang butuh formulir, dan Google tidak meminta justifikasi di muka. Ini alasan tambahan memilih Route A untuk v1 (§3B).
- **Route B (Accessibility) butuh deklarasi.** Kalau nanti diambil, Play Console meminta formulir deklarasi Accessibility API plus bukti pemakaian, dan review-nya manual. Jangan tempel deklarasi "untuk memblokir aplikasi lain" apa adanya — policy Accessibility Google ditujukan untuk membantu user dengan disabilitas, dan blocker aplikasi adalah kasus yang sering ditolak. Ini risiko yang harus ditimbang sebelum Route B, bukan sesudah.
- **Notifikasi persisten tidak bisa dimatikan** (batasan 4). Copy notifikasi harus jelas kenapa ada: user harus bisa tahu Qurafy sedang menjaga sesi fokus. Notifikasi yang tidak menjelaskan diri akan dilaporkan sebagai iklan/spam.
- **Flavor.** Kedua flavor (`uat.id.qurafy.app`, `id.qurafy.app`) memakai permission yang sama. Tidak ada perbedaan perilaku antar flavor.

---

## 11. Perbandingan iOS vs Android

| | iOS (sudah ada) | Android (dokumen ini) |
|---|---|---|
| Penegak | OS, lewat `ManagedSettingsStore` | Proses Qurafy, lewat overlay |
| Pilih aplikasi | `FamilyActivityPicker` bawaan sistem | Layar Flutter baru + route baru |
| Data pilihan | Blob opaque, Dart tidak pernah parse | Daftar package name, Dart membacanya |
| Nama aplikasi di UI | Tidak boleh (Apple tidak membocorkan) | Boleh (Android membocorkan) |
| Izin | `AuthorizationCenter` + entitlement | Dua izin Settings manual + foreground service |
| Ikon shield | Ikon bawaan sistem | Digambar sendiri, token design system |
| Force-quit saat aktif | Shield **tetap** terpasang | Blocking **hilang** |
| Reboot saat aktif | Shield **tetap** terpasang | Blocking **hilang** |
| Reconcile cold start | Wajib, membereskan shield yatim | Hampir selalu `none` |
| Notifikasi persisten | Tidak ada | Wajib, tidak bisa disembunyikan |
| Blocker rilis | Entitlement Apple (hari–minggu) | Tidak ada untuk Route A |
| Menutupi launcher/Home | Tidak berlaku | Tidak bisa |
| Menutupi Settings | Tidak berlaku | Tidak bisa (user bisa cabut izin kapan saja) |
| Minimum OS | iOS 16 (target 15.0, dijaga `#available`) | API 26 untuk `TYPE_APPLICATION_OVERLAY`, API 24–25 pakai `TYPE_PHONE` |

Satu hal yang **sama** di kedua platform: Qurafy tidak bisa memblokir dirinya sendiri, dan abstraksi lintas platform tetap di level repository, bukan di level native.

---

## 12. Di Luar Scope Android v1

- **Route B (AccessibilityService).** Disiapkan bentuknya, tidak dikerjakan (§3B).
- **Screen Pinning (`startLockTask`).** Ditolak, bukan ditunda (§3C).
- **Jadwal blokir otomatis.** Butuh `AlarmManager`, tidak ada acuan sesi (§3C).
- **Device owner / MDM.** Tidak proporsional untuk aplikasi konsumen (§3C).
- **Blokir level jaringan (VPN service).** Produk berbeda; memblokir lalu lintas, bukan aplikasi.
- **Overlay yang menyebut nama atau ikon aplikasi yang diblokir.** Keputusan merek, ditunda (D-AD-2).
- **Penanda durasi sisa di overlay.** Butuh kanal data sesi ke native, biaya naik (D-AD-2).
- **Entry point pilih-aplikasi di Settings.** Sama seperti iOS, v1 hanya lewat `FocusModeSheet`.
- **Memperbaiki pelanggaran `getIt<...>()` di `physical_timer_page.dart:71-72` dan `khatam_reader_page.dart:80`.** Technical debt terpisah, dilarang dibundel oleh AGENTS.md §7.4.
- **Memperbaiki 5 test yang sudah gagal sebelum fitur ini** (`home_bloc_test.dart:194`, `khatam_business_rules_test.dart:50`, `:118`, `:154`, `reading_session_test.dart:64`). Bukan regresi dari pekerjaan ini.
