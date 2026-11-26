# Guide: Phase 3 iOS Native — Sisa Langkah Manual

Panduan ini memuat **hanya langkah yang benar-benar masih harus dikerjakan
manusia** untuk menyelesaikan Phase 3 (iOS native) dari
`docs/focus-mode-app-lock-ios-android.md` §7.

Pekerjaan yang bisa diselesaikan dari sesi Claude Code sudah selesai dan sudah
ada di repo. Tidak ada lagi bagian "tulis kode Swift" atau "daftarkan file ke
target Runner" di dokumen ini — keduanya sudah beres, dan rinciannya ada di §0
sebagai catatan, bukan sebagai langkah.

Urutan langkah di bawah adalah urutan nyata yang harus dijalankan. Langkah 1
adalah gerbang keras: tanpa itu, langkah 4 sampai 6 tidak mungkin dikerjakan.

---

## 0. Status — Apa yang Sudah Selesai

**Sisi Dart (Phase 1, 2, 4).** Selesai dan hijau. Sisi Dart memanggil
`MethodChannel('app.qurafy.quran/focus_lock')` dengan 5 method persis seperti §6A
dokumen roadmap: `requestAuthorization`, `pickApps`, `applyShield`,
`clearShield`, `getStatus`.

**Sisi Swift (Phase 3).** Selesai ditulis dan sudah terdaftar di target Runner.

| File                                        | Status   | Isi                                                                                                         |
| ------------------------------------------- | -------- | ----------------------------------------------------------------------------------------------------------- |
| `lib/core/services/focus_lock_service.dart` | ada      | Kontrak MethodChannel sisi Dart.                                                                            |
| `lib/features/focus_lock/**`                | ada      | Domain, data, BLoC, widget. 21 test lulus.                                                                  |
| `ios/Runner/FocusLockManager.swift`         | **baru** | Wrapper `FamilyControls` + `ManagedSettings`: otorisasi, picker, encode/decode, apply/clear shield, status. |
| `ios/Runner/FocusLockChannel.swift`         | **baru** | Handler method channel `app.qurafy.quran/focus_lock`.                                                       |
| `ios/Runner/AppDelegate.swift`              | diubah   | Satu baris `setupFocusLockChannel(...)` di `didInitializeImplicitFlutterEngine`.                            |
| `ios/Runner.xcodeproj/project.pbxproj`      | diubah   | Empat entri pendaftaran kedua file Swift ke target Runner.                                                  |

Dua file Swift duduk **flat di `ios/Runner/`**, tanpa subfolder. Itu konvensi
repo ini — `LiveActivityManager.swift` dan `SceneDelegate.swift` juga di sana.
Subfolder hanya menambah satu entri `PBXGroup` lagi tanpa manfaat.

Pendaftaran ke target Runner wajib karena `ios/Runner/` memakai `PBXGroup`
klasik, bukan `PBXFileSystemSynchronizedRootGroup`. File yang sekadar ditaruh di
folder tidak ikut ter-compile. Kalau nanti ada file Swift baru, polanya sama:
satu pasang UUID per file (satu `PBXFileReference`, satu `PBXBuildFile`), lalu
diisikan di empat titik — bagian `PBXBuildFile`, bagian `PBXFileReference`,
daftar anak grup `Runner`, dan `PBXSourcesBuildPhase` target Runner.

**Yang tersisa untuk Anda:**

1. Akun Apple Developer berbayar (§1). Gerbang keras, tidak bisa dilewati.
2. Capability Family Controls di App ID (§2). Butuh GUI portal Apple.
3. File entitlements + build setting (§3).
4. Signing team, build, jalankan ke device (§4).
5. Uji manual di device (§5).

**Yang bisa dikerjakan sekarang tanpa akun berbayar** ada di §1.

---

## 1. Blocker Pertama: Akun Apple Developer Berbayar

> **Pertanyaan: bisa tidak uji di device fisik tanpa membeli Apple Developer
> Program?**
>
> **Tidak bisa.** Family Controls hanya tersedia untuk developer berbayar.
> Personal Team (akun Apple ID gratis) tidak bisa memakai capability ini, dan
> Apple menyatakannya tanpa pengecualian. Uji device untuk fitur ini butuh
> keanggotaan Apple Developer Program, USD 99 per tahun.

Bentuk kegagalannya perlu dipahami supaya tidak salah diagnosa:

- **Bukan error compile.** Build tetap jalan. Yang berhenti adalah **signing**
  saat app mau dipasang ke device.
- **Capability Family Controls tidak akan muncul** di daftar **+ Capability**
  Xcode kalau team-nya Personal Team. Itu gejala paling mudah dikenali.

Konsekuensinya, tanpa akun berbayar dua hal ini masih bisa dikerjakan:

1. **Verifikasi compile sisi Swift:**
   ```bash
   flutter build ios --debug --no-codesign
   ```
   Perintah ini tidak butuh signing dan tidak butuh entitlement, jadi ia
   membuktikan kedua file Swift benar-benar ikut ter-compile di target Runner.
2. **Uji jalur fallback Guided Access.** Guided Access tidak butuh entitlement
   sama sekali — dia fitur bawaan iOS yang dinyalakan user sendiri dari
   Settings. Jalur ini dijelaskan di §9 dokumen roadmap dan bisa dirilis tanpa
   persetujuan Apple.

Yang **tidak** bisa dikerjakan tanpa akun berbayar: seluruh checklist §5.
Otorisasi `AuthorizationCenter`, pemasangan shield, dan perilaku shield di app
lain hanya bisa dibuktikan di device dengan entitlement aktif.

Sumber:

- [You Cannot Run Family Controls on a Real Device with a Personal Team](https://hsb.horse/en/blog/personal-team-family-controls-limitation/)
- [Family Controls Capabilities missing from capabilities menu in Xcode — Apple Developer Forums](https://developer.apple.com/forums/thread/764682)
- [How to Get the Apple Family Controls Entitlement](https://newly.app/how-to/family-controls-entitlement)

---

## 2. Aktifkan Capability Family Controls di App ID

Ini Phase 0 di dokumen roadmap, dan statusnya saat dokumen ini ditulis: **belum
diajukan ke Apple**. Langkah ini butuh GUI portal Apple — tidak ada cara
mengerjakannya dari sesi Claude Code.

1. Pastikan App ID eksplisit `app.qurafy.quran` ada di Apple Developer portal dan
   dimiliki team Anda (`DEVELOPMENT_TEAM = B4MMBDVUGG` di `project.pbxproj`).
2. Buka project: `open ios/Runner.xcworkspace`.
3. Klik `Runner` di Project navigator, lalu **TARGETS → Runner**.
4. Tab **Signing & Capabilities**.
5. Klik **+ Capability**, cari **Family Controls**, double-click.

Dengan automatic signing dan team berbayar, Xcode mengurus permintaan capability
di sisi App ID. Kalau Xcode menolak atau capability-nya tidak ada di daftar,
ajukan lewat formulir **Family Controls & Personal Device Usage Entitlement
Request** di portal. Review-nya manual, waktu tunggu hari sampai minggu.

Bedakan dua entitlement berikut — Xcode memilih yang sesuai konfigurasi signing
Anda:

| Kunci                                             | Untuk                                                  |
| ------------------------------------------------- | ------------------------------------------------------ |
| `com.apple.developer.family-controls.development` | Uji lokal di device. Cukup untuk §4.                   |
| `com.apple.developer.family-controls`             | Distribution. Blocker rilis, bukan blocker uji device. |

Entitlement distribution diminta **per bundle id**, dan nanti per bundle id
extension juga kalau ada extension. Di v1 hanya target Runner yang butuh, karena
`DeviceActivityMonitor` tidak dipakai (lihat §2B dokumen roadmap).

### Saklar rilis di sisi Dart

Kode iOS di repo ini sudah lengkap, tapi fiturnya **mati** secara default.
Saklarnya `FeatureFlags.focusLockEnabled` di
`lib/core/constants/feature_flags.dart`, nilainya `false`.

Selama `false`:

- Blok Focus Mode tidak dirender di sheet fokus: saklar fokus dan tile "Kunci
  Aplikasi Lain" sama-sama hilang.
- Sesi membaca berjalan sebagai sesi biasa: mode imersif dan penahan tombol
  keluar tidak aktif.
- `FocusLockService` tidak memanggil MethodChannel sama sekali, jadi tidak ada
  dialog izin Screen Time, tidak ada picker, dan tidak ada shield.

Nyalakan jadi `true` setelah §3 selesai dan checklist §5 lulus, lalu build ulang.
Urutannya penting: menyalakan saklar sebelum entitlement terpasang hanya
memunculkan UI yang tidak bisa bekerja.

---

## 3. File Entitlements

**Kerjakan langkah ini hanya setelah §2 selesai.** Kalau file `.entitlements`
sudah memuat kunci yang belum ada di provisioning profile, build ke device gagal
saat signing dengan pesan seperti _Provisioning profile doesn't include the
com.apple.developer.family-controls entitlement_. Build yang tadinya jalan ikut
rusak.

Hasil §2 di Xcode adalah dua perubahan teks, dan keduanya bisa dikerjakan dari
sesi Claude Code kalau diminta:

1. File baru `ios/Runner/Runner.entitlements` (repo ini sebelumnya **nol** file
   `.entitlements`), berisi kunci entitlement dari tabel §2.
2. Build setting `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;` di
   setiap konfigurasi target Runner.

Kalau Xcode yang membuat file itu lewat **+ Capability**, kedua perubahan di
atas terjadi otomatis dan tidak ada yang perlu diketik.

Yang penting dipahami: entitlement adalah gerbang **signing dan runtime**, bukan
gerbang **compile**. Karena itu verifikasi build di §1 bisa lulus sebelum §2 dan
§3 selesai.

---

## 4. Build dan Jalankan ke Device

1. Cek device terdeteksi: `flutter devices`.
2. Set signing: Xcode → **Runner target → Signing & Capabilities** → **Team** =
   akun Apple Developer Anda → **Automatically manage signing** tercentang.
3. Jalankan: `flutter run -d <device-id>`.
4. **Izin Screen Time.** Saat `requestAuthorization` dipanggil pertama kali
   (yaitu saat user menekan "Pilih Aplikasi" di sheet fokus), iOS menampilkan
   dialog izin Screen Time. Setuju.
5. Cek di **Settings → Screen Time**: aplikasi Qurafy harus muncul di daftar
   aplikasi yang memakai Screen Time.
6. Buka sheet fokus (tombol mulai membaca), toggle Focus Mode menyala, tekan
   **Pilih Aplikasi** → picker native terbuka → pilih aplikasi → **Simpan**.
   Subtitle tile berubah jadi "N aplikasi siap dikunci saat sesi baca dimulai."
7. Mulai sesi baca (fisik atau digital) → buka aplikasi yang dipilih → shield
   bawaan iOS muncul.

Tidak ada key baru di `Info.plist` untuk v1.

---

## 5. Checklist Uji Manual di Device

Semua ini **tidak bisa** dijalankan di Simulator: API Screen Time memang tidak
bekerja di sana.

Prasyarat: `FeatureFlags.focusLockEnabled` sudah dinyalakan jadi `true`. Selama
masih `false`, blok Focus Mode tidak dirender, jadi checklist ini tidak bisa
dimulai.

- [ ] Device login iCloud dengan Apple ID aktif.
- [ ] Otorisasi pertama kali: dialog izin muncul, user setuju, status jadi
      `approved` (subtitle tile tidak lagi menyebut izin ditolak).
- [ ] User menolak izin: app menjelaskan lewat subtitle tile
      "Izin Screen Time ditolak. Aktifkan di Pengaturan iOS.", tidak crash,
      tidak diam.
- [ ] Picker terbuka, user memilih aplikasi, pilihan **bertahan setelah app
      di-kill dan dibuka lagi**.
- [ ] User cancel picker: tidak ada perubahan state, tidak ada shield
      ter-apply.
- [ ] Sesi fisik mulai → buka app yang diblokir → shield muncul. Tekan
      "Selesai" → shield hilang.
- [ ] Sesi digital mulai → buka app yang diblokir → shield muncul. Selesaikan
      target / tekan kembali → shield hilang.
- [ ] Force-quit app saat shield aktif → buka Qurafy lagi → shield dilepas
      oleh reconcile cold start di `SplashPage` (paling lambat setelah splash
      selesai).
- [ ] Restart HP saat shield aktif → buka Qurafy → shield dilepas. Ini yang
      membuktikan shield memang bertahan melewati reboot.
- [ ] Sesi **biasa** (Focus Mode toggle mati) → app lain **tidak** terkunci.
- [ ] Sesi fokus di **iOS 15** (kalau ada device-nya): subtitle tile berbunyi
      "Kunci aplikasi butuh iOS 16 ke atas.", tidak crash.

---

## 6. Troubleshooting

| Gejala                                                                                         | Sebab                                                                                                           | Tindakan                                                                                                     |
| ---------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| `Provisioning profile ... doesn't include the com.apple.developer.family-controls entitlement` | File `.entitlements` memuat kunci yang belum ada di provisioning profile                                        | §2 dulu, §3 belakangan. Jangan dibalik                                                                       |
| Capability **Family Controls** tidak ada di daftar **+ Capability**                            | Team-nya Personal Team (akun gratis), atau tab yang dibuka bukan **Signing & Capabilities** milik target Runner | §1. Akun gratis tidak bisa; perlu Apple Developer Program berbayar                                           |
| `Cannot find 'FocusLockManager' in scope`                                                      | File belum masuk target Runner                                                                                  | Ulangi §0 bagian pendaftaran: empat entri pbxproj                                                            |
| `MissingPluginException(No implementation found for method requestAuthorization)`              | Channel belum terdaftar, atau build belum diulang penuh                                                         | Cek baris `setupFocusLockChannel` di `AppDelegate.swift`, lalu `flutter run` ulang (hot restart tidak cukup) |
| Dialog izin tidak muncul, status tetap `notDetermined`                                         | Dijalankan di **Simulator**                                                                                     | Pakai device fisik. API Screen Time memang tidak jalan di Simulator                                          |
| Picker kosong / langsung tertutup                                                              | Belum login iCloud, atau otorisasi belum `approved`                                                             | Login iCloud di Settings, ulangi otorisasi                                                                   |
| Shield tidak muncul di app yang dipilih                                                        | App target belum dipilih di picker, atau shield dilepas oleh reconcile                                          | Ulangi picker, lalu ulangi sesi                                                                              |
| `store.shield.applications` di-set tapi tidak berdampak                                        | App target **sedang** terbuka saat shield dipasang; shield berlaku saat app berikutnya dibuka                   | Uji dengan membuka app target setelah shield aktif                                                           |
| Upload TestFlight gagal karena entitlement distribution                                        | Entitlement distribution belum diajukan ke Apple                                                                | §2. Ini blocker rilis, bukan blocker uji device                                                              |

Catatan tambahan yang sering bikin bingung:

- **Qurafy tidak bisa memblokir dirinya sendiri.** Shield hanya berlaku untuk
  aplikasi lain. Jadi jangan heran kalau Qurafy tetap bisa dibuka saat shield
  aktif.
- **Tidak ada nama aplikasi.** Apple tidak pernah membocorkan nama aplikasi ke
  app pihak ketiga, hanya token opaque. UI hanya boleh menyebut jumlah.
- **Shield bertahan melewati force-quit dan reboot.** Itu bukan bug; itu
  perilaku platform, dan itulah alasan `ReconcileFocusLockUseCase` ada.

---

## 7. Setelah Selesai — Yang Harus Di-commit

File Phase 3 yang masuk repo:

```
ios/Runner/FocusLockManager.swift     # BARU, flat di ios/Runner/
ios/Runner/FocusLockChannel.swift     # BARU, flat di ios/Runner/
ios/Runner/AppDelegate.swift          # UBAH: satu baris setupFocusLockChannel
ios/Runner.xcodeproj/project.pbxproj  # UBAH: pendaftaran file ke target Runner
```

Sisi Dart ikut di-commit bersama, karena satu fitur:

```
lib/core/constants/feature_flags.dart  # BARU: saklar rilis, default mati
lib/features/focus_lock/**             # BARU: domain, data, BLoC, widget
lib/core/services/focus_lock_service.dart
lib/features/read/presentation/widgets/focus_mode_sheet.dart
lib/features/read/presentation/pages/physical_timer_page.dart
lib/features/khatam/presentation/pages/khatam_reader_page.dart
lib/features/splash/presentation/pages/splash_page.dart
lib/main.dart
```

Tambahan menyusul hanya kalau Anda mengerjakan §3:

```
ios/Runner/Runner.entitlements        # BARU, dari capability di §2
```

Yang **tidak** boleh di-commit: `ios/Runner.xcworkspace/xcuserdata/`,
`ios/Runner.xcodeproj/xcuserdata/`, dan `*.xcuserstate`. Cek `.gitignore`
sebelum `git add`.

`.entitlements` aman di-commit: isinya hanya deklarasi capability, bukan secret.

Setelah build hijau, jalankan gerbang AGENTS.md §2.11 dari sisi Flutter sekali
lagi untuk memastikan tidak ada yang rusak:

```bash
dart format lib test
flutter analyze
flutter test
```

---

## 8. Deviasi dari `docs/focus-mode-app-lock-ios-android.md`

Tiga hal di implementasi ini berbeda dari dokumen roadmap, dan semuanya
disengaja:

1. **`getStatus` butuh cermin blob di native.** §6A mendefinisikan `getStatus`
   tanpa argumen, padahal `isSelectionValid` perlu blob untuk diperiksa. Solusi
   di sini: native menyimpan cermin blob terakhir yang dipasang di `UserDefaults`
   (kunci `qurafy.focusLock.appliedBlob`). Sumber kebenaran tetap di Dart;
   cermin hanya dipakai untuk probe validitas. Alternatif yang lebih bersih
   adalah menambah argumen `selectionBlob` di `getStatus`, tapi itu berarti
   mengubah kontrak, service Dart, repository, dan test — tidak sepadan untuk v1.
2. **`isSelectionValid` adalah proksi, bukan pemeriksaan pasti.** v1
   menyimpulkan "valid" dari keberhasilan decode. Aplikasi yang di-uninstall
   tidak terdeteksi — shield-nya hanya tidak berdampak. Ditulis apa adanya di
   komentar `FocusLockManager.selectionIsValid()` supaya tidak jadi kejutan.
3. **`pickApps` mengembalikan `Map`, bukan `String?`.** §6A menulis `String?`
   (base64 blob). Implementasi butuh `blockedCount` juga, dan hanya native yang
   tahu angkanya. Kontrak yang sudah berjalan di Dart
   (`FocusLockService.pickApps` mengembalikan `FocusLockPickedSelection`) memakai
   `Map` berisi `selectionBlob` + `blockedCount`. Dokumen roadmap §6A perlu
   di-update agar cocok.
