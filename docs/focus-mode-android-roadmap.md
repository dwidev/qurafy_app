# Plan: Focus Mode App Lock — Android

**Status dokumen:** rencana implementasi. Sebagian kode sudah ditulis untuk arah lama (§0); dokumen ini adalah arah yang berlaku sekarang, dan §8 mencatat apa yang harus dibongkar.
**Scope v1:** sesi baca **fisik** (`PhysicalTimerPage`) dan **digital** (`KhatamReaderPage`) — sama seperti iOS.
**Prasyarat baca:** `docs/focus-mode-app-lock-ios-android.md` (§1, §3, §4, §6, §7).
**Dokumen ini adalah spec Android.** Kalau ada konflik dengan `docs/prd-mvp.md`, `docs/prd-mvp.md` menang.

Dokumen ini memakai penomoran keputusan `D-AD-*` supaya tidak bentrok dengan `D-1..D-5` di dokumen iOS.

---

## 0. Revisi 2026-09-28 — Apa yang Berubah dan Kenapa

Arah dokumen ini dibalik atas keputusan user. Dua perubahan, satu konsekuensi besar.

**Perubahan 1 — Usage Access dibuang; mode kunci jadi blanket.**
Alasan yang menentukan bukan teknis: layar consent `PACKAGE_USAGE_STATS` di Settings memakai kalimat peringatan yang membuat user skeptis, dan variasi teks antar OEM (Xiaomi, Samsung, Oppo) lebih keras daripada AOSP. User menolak meminta izin itu.

Konsekuensinya keras dan harus dinyatakan terang: **tanpa Usage Access, aplikasi terdepan tidak bisa dibaca.** Satu-satunya yang bisa dibedakan adalah "Qurafy sedang di depan" versus "bukan Qurafy". Itu persis definisi mode blanket. **Mode daftar-pilihan menjadi mustahil, bukan sekadar tidak dipilih** — bukan trade-off desain, melainkan konsekuensi langsung dari izin yang dibuang. Picker, `InstalledAppsReader`, dan seluruh tumpukan Dart-nya jadi kode mati.

**Perubahan 2 — DND ditambahkan.**
Menyenyapkan notifikasi selama sesi baca. Izinnya `ACCESS_NOTIFICATION_POLICY`, dan itu izin Settings manual juga — tapi layar consentnya tidak memakai kalimat menakutkan seperti Usage Access, jadi tidak memicu keberatan yang sama.

**Harga yang dibayar, supaya tercatat:**

1. Fitur kehilangan fleksibilitas. Dulu user memilih aplikasi mana yang dikunci. Sekarang semua aplikasi non-pengecualian tertutup. Ini keputusan produk, sudah disetujui.
2. Kode yang sudah ditulis untuk arah lama harus dibongkar (§8 Phase A5).
3. Karena Qurafy tidak tahu aplikasi apa yang di depan, **overlay tidak bisa menyebut nama aplikasi.** Satu pertanyaan di D-AD-2 gugur dengan sendirinya.

Isi lama tidak dihapus diam-diam. Bagian yang tidak berlaku lagi ditandai **gugur** beserta alasannya.

---

## 1. Kenapa Dokumen Terpisah

Dokumen iOS+Android yang ada menyisakan Android sebagai §2C setebal delapan baris, ditandai ditunda. Android dikerjakan karena tiga alasan:

1. **Model izinnya beda total.** iOS punya satu gerbang (entitlement + `AuthorizationCenter`). Android punya izin Settings manual yang diaktifkan user sendiri, plus satu service yang harus hidup terus. §2C tidak menyebut service sama sekali.
2. **Kontrol DND ada di Android, tidak ada di iOS.** ~~Tidak ada `FamilyActivityPicker`.~~ **Gugur** — picker tidak lagi dibutuhkan (§0). Yang menggantikannya justru hal yang tidak ada di iOS sama sekali: kemampuan menyenyapkan notifikasi selama sesi.
3. **Arah kegagalannya kebalikan.** iOS fail-closed (shield bertahan melewati force-quit dan reboot). Android fail-open (proses mati = blocking hilang). Konsekuensinya ke reconcile, ke copy UI, dan ke janji ke user berbeda.

Bagian §2C dan §10 dokumen iOS tetap ada, tapi diubah jadi penunjuk ke dokumen ini.

---

## 2. Batasan Platform Android (Keras)

Batasan di bawah ini bukan preferensi desain. Ini bentuk platformnya, dan semuanya harus tercermin di kode dan di copy UI.

1. ~~**Tidak ada `FamilyActivityPicker`.**~~ **Gugur** — tidak ada picker lagi (§0). Tidak ada layar Flutter baru, tidak ada route baru.
2. **Nama dan ikon aplikasi terlihat.** Android tidak menyembunyikan identitas aplikasi seperti Apple. Batasan ini tidak lagi terpakai karena tidak ada daftar aplikasi, tapi dicatat supaya tidak dikira alasan.
3. **Penegakan dilakukan proses Qurafy, bukan OS.** Overlay adalah window milik proses Qurafy. Kalau proses itu mati — user force-quit, OEM memory killer, atau reboot — blocking **hilang seluruhnya** dan tidak ada yang melepasnya karena memang tidak ada yang tersisa. Arah kegagalan Android: **fail-open**.
4. **Butuh foreground service + notifikasi persisten.** Android 8+ membunuh proses background yang tidak punya foreground service. Guard tidak mungkin hidup tanpa service, dan service tidak mungkin hidup tanpa notifikasi yang terlihat user. Notifikasi persisten itu **wajib**, bukan pilihan desain, dan tidak bisa disembunyikan.
5. **Overlay menutupi, tidak menutup.** Aplikasi yang tertutup tetap berjalan di bawahnya (musik lanjut, unduhan lanjut, panggilan lanjut). Overlay **tidak bisa** menutupi notification shade, power menu, dan status bar. Launcher dan Settings **perlu diverifikasi di device** — lihat §5 D-AD-9, karena jawabannya menentukan ada tidaknya jalan keluar bagi user.
6. **`TYPE_APPLICATION_OVERLAY` butuh API 26.** `minSdk` proyek ini 24 (`FlutterExtension.kt:26`), jadi API 24–25 butuh cabang `TYPE_PHONE` (deprecated tapi masih jalan). Layar dengan API < 24 tidak ada, jadi tidak perlu dipikirkan.
7. **Tidak ada API untuk membaca aplikasi terdepan tanpa izin khusus.** `UsageStatsManager` butuh Usage Access; `AccessibilityService` butuh izin Accessibility. Keduanya ditolak atau tidak diambil. Konsekuensi: deteksi hanya bisa lewat sinyal siklus hidup (§3B), dan sinyal itu menjawab "Qurafy di depan atau bukan", bukan "aplikasi apa yang di depan".
8. **Android 15 memblokir perubahan DND global.** Lihat §3D. `targetSdk` proyek ini 36, jadi pembatasan itu berlaku penuh.

Konsekuensi jujur dari batasan 4 dan 5: **user yang mau membuka Settings dan mencabut izin overlay bisa melakukannya kapan saja di tengah sesi.** Tidak ada cara mencegahnya di Android tanpa jadi device owner (MDM). Ini keterbatasan platform, bukan bug.

---

## 3. Strategi Teknis

Blocking = **deteksi** (Qurafy sedang di depan atau tidak) × **penegakan** (tutup dengan overlay). Penegakan sudah pasti: overlay full-screen. Deteksi berubah total dibanding draf lama.

### A. Penegakan — Overlay (`TYPE_APPLICATION_OVERLAY`)

Window `MATCH_PARENT` × `MATCH_PARENT` yang digambar di atas aplikasi lain, berisi pesan "Kembali ke Qurafy, waktu fokus sedang berjalan" dan satu tombol yang membawa user balik ke Qurafy. Dipasang lewat `WindowManager.addView`, dilepas lewat `removeView`.

Tiga hal yang harus benar:

- **Tombol Back harus tertelan overlay.** Kalau tidak, user menekan Back dan kembali ke aplikasi tertutup di bawahnya — overlay-nya masih ada tapi aplikasinya kelihatan. Ini butuh window yang bisa menerima key event, dan detailnya diverifikasi di device (§9B).
- **Overlay tidak boleh muncul saat Qurafy sendiri di depan.** Karena deteksi sekarang berbasis siklus hidup Activity, ini otomatis: overlay hanya hidup di antara `onActivityStopped` dan `onActivityResumed`. Tidak ada daftar blokir yang perlu disaring, dan tidak ada kemungkinan Qurafy mengunci dirinya sendiri.
- **Satu instance saja.** Tanpa penjagaan, sinyal berulang bisa memasang puluhan overlay. Perlu flag "overlay sedang tampil".

### B. Deteksi — Sinyal Siklus Hidup

Pengganti Jalur A dan Jalur B. Tidak butuh izin apa pun.

Dua sinyal, dari dua tempat:

1. **`MainActivity.onUserLeaveHint()`** — dipanggil sistem saat user meninggalkan Activity atas kemauannya sendiri (Home, Recents, membuka aplikasi lain). Dokumentasi Android menyatakan eksplisit bahwa sinyal ini **tidak** dipanggil saat panggilan masuk membawa Activity in-call ke depan.
2. **`Application.ActivityLifecycleCallbacks`** — `onActivityStopped()` dan `onActivityResumed()`. Ini yang menyatakan _keadaan_, bukan _niat_.

**Aturan yang dipakai, satu baris:**

> Overlay tampil kalau `onUserLeaveHint` sudah menyala **dan** Activity Qurafy sedang stopped. Overlay dilepas saat Activity Qurafy resumed.

Alasan aturan ini berbentuk konjungsi, bukan salah satu saja:

- `onActivityStopped` saja salah, karena sinyal itu juga menyala saat panggilan masuk, saat layar dimatikan, dan saat dialog sistem menutupi Qurafy. Menutupi layar panggilan masuk dengan overlay adalah bahaya nyata, bukan gangguan kosmetik.
- `onUserLeaveHint` saja juga salah, karena sinyal itu menyala **sebelum** Activity benar-benar berhenti. Memasang overlay di titik itu berarti overlay dipasang saat Qurafy masih terlihat, lalu berkedip.
- Konjungsi keduanya memberi arti yang tepat: user pergi, dan Qurafy benar-benar sudah tidak di depan.

Konsekuensi yang harus diterima, dan ini penting: **mekanisme pengecualian berubah bentuk.** Dulu pengecualian berarti daftar package. Sekarang tidak ada package yang bisa dibaca, jadi pengecualian harus diambil dari **sinyal sistem yang memang bisa diamati tanpa izin**:

| Keadaan                              | Sinyal yang dipakai                                                                 | Perilaku                        |
| ------------------------------------ | ----------------------------------------------------------------------------------- | ------------------------------- |
| Panggilan masuk / sedang berlangsung | `AudioManager.getMode()` (`MODE_RINGTONE`, `MODE_IN_CALL`, `MODE_IN_COMMUNICATION`) | Tahan overlay selama panggilan  |
| Layar mati                           | `PowerManager.isInteractive()` dan `ACTION_SCREEN_OFF`                              | Tahan overlay selama layar mati |
| Layar terkunci                       | `KeyguardManager.isKeyguardLocked()`                                                | Tahan overlay selama terkunci   |

Ini bukan daftar putih aplikasi, dan tidak bisa menjadi daftar putih aplikasi. Ini daftar keadaan.

**Dua lubang yang diketahui, dan tidak ditutup:**

1. **Panggilan berlangsung, lalu user membuka aplikasi lain dari dalam panggilan.** Qurafy sudah stopped, jadi `onUserLeaveHint` tidak pernah menyala, jadi overlay tidak pernah muncul. Tidak tertutup.
2. **Notifikasi di-tap, lalu aplikasi lain terbuka.** Apakah `onUserLeaveHint` menyala untuk jalur ini **belum terverifikasi** — dokumentasi Android tidak menyatakannya eksplisit. Ini harus diuji di device (§9B), bukan diasumsikan. Kalau ternyata tidak menyala, lubangnya sejenis lubang 1: pengecualian dari tabel di atas tidak menolong, karena yang tidak menyala adalah sinyal keberangkatannya, bukan sinyal pengecualiannya.

**Split screen juga lubang, dan lubang ini diterima apa adanya.** Qurafy dan aplikasi lain berdampingan: Activity Qurafy belum tentu stopped, jadi overlay tidak muncul — dan kalau muncul, ia menutupi kedua sisi sekaligus. Keputusannya **tidak diurus untuk v1** (D-AD-10, opsi a). Artinya di split screen penjagaan bisa gagal tanpa gejala. Ini batas yang disadari, bukan kelalaian: menutupnya butuh mendeteksi mode multi-window, dan tidak ada sinyal siklus hidup yang bisa dipakai gratis untuk itu.

### C. Jalan Keluar untuk User

Karena overlay tidak bisa menutupi power menu dan notification shade, dua jalan keluar berikut selalu tersedia dan **tidak boleh ditutup**:

1. **Notifikasi persisten di-long-press → App info → Force stop.** Ini jalan keluar tingkat OS yang tidak bisa dicabut oleh Qurafy. Ini juga jawaban untuk pertanyaan "bagaimana kalau overlay ternyata menutupi Settings" — user tidak perlu mencapai Settings.
2. **Tombol "Kembali ke Qurafy" di overlay** membawa user balik ke Qurafy, di mana sesi bisa diakhiri dari UI.

Konsekuensi untuk copy: notifikasi persisten berubah dari sekadar penanda menjadi **satu-satunya jalan keluar darurat**. Teksnya harus menyatakan itu, bukan sekadar "Kunci aplikasi sedang aktif".

### D. DND — Senyapkan Notifikasi Selama Sesi

DND tidak menyentuh overlay sama sekali; ini jalur terpisah yang hidup di rentang waktu yang sama.

**Izin.** `ACCESS_NOTIFICATION_POLICY`, diaktifkan user manual di Settings. Tidak ada dialog runtime. Ini izin ketiga di fitur ini, dan satu-satunya yang masih meminta Settings manual setelah Usage Access dibuang.

**Pembatasan Android 15 yang menentukan desain.** Aplikasi dengan `targetSdk` 35 ke atas tidak bisa lagi mengubah keadaan DND global. Panggilan `setInterruptionFilter` dan `setNotificationPolicy` sekarang membuat atau memperbarui **`AutomaticZenRule` implisit**, yang digabung sistem dengan aturan lain secara most-restrictive-wins. Artinya `setInterruptionFilter(INTERRUPTION_FILTER_ALL)` **tidak** bisa diandalkan untuk mematikan aturan yang tadinya dinyalakan — aturan implisit itu tetap tertinggal. `targetSdk` proyek ini 36, jadi jebakan ini berlaku penuh, dan desain "simpan filter lama, kembalikan saat sesi selesai" **salah**.

**Desain yang dipakai: `AutomaticZenRule` eksplisit.**

1. Saat apply pertama, buat satu rule eksplisit lewat `NotificationManager.addAutomaticZenRule(...)`, simpan ID-nya di SharedPreferences.
2. Saat sesi mulai, nyalakan rule itu berdasarkan ID.
3. Saat sesi selesai, matikan rule itu berdasarkan ID. Bukan mengembalikan filter global.
4. Saat cold start, **reconcile berdasarkan ID**: kalau rule ada dan menyala tapi tidak ada sesi hidup, matikan.

**Biaya yang harus dibayar, dan tidak kecil.** Konstruktor klasik `AutomaticZenRule` menuntut `owner` berupa `ComponentName` dari sebuah `ConditionProviderService`. Itu berarti satu class Kotlin baru **dan** satu entry `<service>` baru di manifest dengan action `android.service.notification.ConditionProviderService`. Ini bukan penambahan sepele, dan bentuk API persisnya harus diverifikasi terhadap `android.jar` API 36 sebelum dikerjakan, bukan diasumsikan dari ingatan.

**DND tidak fail-open, dan ini berlawanan dengan sisa fitur.** Kalau proses Qurafy mati di tengah sesi, overlay hilang sendiri (§2 batasan 3) — tapi rule DND **tetap menyala di sistem**. User ditinggalkan dalam keadaan senyap tanpa apa pun di layar yang menjelaskan kenapa. Reconcile di butir 4 di atas bukan kerapian, itu keharusan. Ini alasan terkuat untuk mengerjakan DND sebagai fase terpisah (§8 Phase A6), bukan dibundel ke fase guard.

**Kebijakan breakout: diputuskan 2026-09-28 (D-AD-8).** Alarm dan panggilan dari kontak berbintang **boleh menembus**. Menyenyapkan alarm punya implikasi keselamatan nyata — alarm obat, alarm bangun — dan fokus tidak sebanding dengan risiko itu. Diwujudkan lewat `ZenPolicy.allowAlarms(true)` dan `allowCalls(PEOPLE_TYPE_STARRED)`; kategori yang tidak disebut (pesan, email) tetap senyap selama filternya Prioritas.

### E. Yang Ditolak

**`startLockTask()` / Screen Pinning — tetap ditolak.** Draf lama menolaknya dengan kalimat "mengunci seluruh device ke Qurafy... Ini produk yang berbeda... Tidak masuk scope, dalam bentuk apa pun." Kalimat itu **tidak lagi akurat** setelah §0: mode blanket memang menutupi seluruh device. Yang membedakan bukan cakupannya, tapi dua hal yang tetap benar:

1. `startLockTask()` **mencabut** kemampuan user pindah aplikasi dan keluar. Overlay **tidak** — power menu, notification shade, panggilan, dan force-stop lewat App info semuanya masih berfungsi (§3C). Yang dilakukan overlay adalah menutupi, bukan mengunci.
2. `startLockTask()` tidak punya jalan keluar yang bisa dipakai user sendiri. Overlay punya.

Jadi yang ditolak adalah mekanismenya, bukan cakupannya. Kalimat "dalam bentuk apa pun" dihapus karena sudah tidak mewakili keputusan yang berlaku.

**Daftar blokir per aplikasi — gugur, bukan ditolak.** Tidak bisa diwujudkan tanpa Usage Access (§0). Bukan pilihan yang dibuang, melainkan kemampuan yang hilang bersama izinnya.

**Jadwal blokir otomatis (mis. "setiap hari 05:00–06:00").** Butuh `AlarmManager` + pengecualian, dan tidak ada sesi baca yang jadi acuannya. Di luar scope v1.

**Device owner / MDM.** Satu-satunya cara menutup celah "user bisa mencabut izin di tengah sesi" (§2 batasan 4). Tidak proporsional untuk aplikasi konsumen.

---

## 4. Arsitektur & Aliran Data

Abstraksi lintas platform tetap **di level repository**, sama seperti §2C dokumen iOS. Yang berubah: tidak ada layar baru, dan `applyShield` tidak lagi membawa data pilihan.

```
FocusModeSheet ──toggle──> FocusLockBloc ──> FocusLockUseCases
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
                    StorageKeys.focusLockConfig  app.qurafy.quran/focus_lock)
                                                        │
                                                        ▼
                                          ┌─────────────┴─────────────┐
                                          ▼                           ▼
                                    iOS (sudah ada)            Android (baru)
                                    FocusLockChannel.swift     FocusLockChannel.kt
                                    FocusLockManager.swift     FocusLockManager.kt
                                                               FocusSessionSignal.kt
                                                               FocusOverlay.kt
                                                               FocusGuardService.kt
                                                               FocusDndController.kt
```

Perbedaan alur yang nyata dibanding iOS:

1. **Tidak ada layar picker, tidak ada route baru.** ~~`pickApps` mengarah ke `FocusLockAppPickerPage`.~~ **Gugur** (§0). `FocusLockAppsPickRequested` tidak lagi punya arti di Android.
2. **`applyShield` tidak menerima argumen.** Android tidak punya token opaque, dan sekarang juga tidak punya daftar package. Nama method tetap sama supaya `FocusLockService` tetap satu pintu; argumennya kosong.
3. **`applyShield` di Android sekaligus menyalakan guard dan DND.** Di iOS, apply shield hanya menulis ke `ManagedSettingsStore` dan selesai. Di Android ada langkah kedua: menyalakan foreground service dan menyalakan rule DND. Menggabungkannya lebih sedikit method dan lebih kecil kemungkinan lupa. `clearShield` melakukan kebalikannya: matikan service, lepas overlay, matikan rule DND.
4. **Reconcile cold start jadi tidak seragam.** Untuk overlay, hampir selalu `none` — proses mati berarti overlay mati (§2 batasan 3). Untuk DND, reconcile **wajib dan bisa menemukan sisa**: rule menyala tanpa sesi hidup (§3D). Satu pemanggilan, dua pekerjaan berbeda.
5. **Kegagalan apply harus terlihat.** Sama seperti iOS: `FocusLockService` tidak menelan error. Sesi fokus yang jalan tanpa guard, atau sesi yang mengaku senyap padahal izinnya tidak ada, adalah janji palsu ke user, dan itu harus muncul sebagai `FocusLockFailure`, bukan diam.

---

## 5. Keputusan yang Menunggu Konfirmasi

| ID          | Pertanyaan                                                                                                                                                                                                 | Rekomendasi                                                                                                                                                                                                                                                                                                                                                             | Blocking?                                              |
| ----------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------ |
| **D-AD-1**  | Bentuk `FocusLockConfig` untuk Android.                                                                                                                                                                    | ~~Tambah `blockedPackages`.~~ **Gugur** (§0). Config tidak lagi membawa daftar aplikasi. Yang tersisa hanya state sesi + status izin. Ini **menyederhanakan** entity, tapi menyentuh model, repository, dan test iOS yang sudah ada.                                                                                                                                    | Ya — menyentuh entity, model, repository, dan test iOS |
| **D-AD-2**  | Overlay digambar sebagai apa.                                                                                                                                                                              | **Native Android View di Kotlin**, di-styling tangan memakai token `docs/design-system.md`. Alternatif (FlutterEngine kedua di dalam service) menambah dependency dan ±40 MB memori per instance hanya untuk satu layar statis. Pertanyaan "sebut nama aplikasi" **gugur** — Qurafy tidak tahu aplikasi apa yang di depan (§2 batasan 7).                               | Ya — butuh persetujuan desain                          |
| **D-AD-3**  | ~~Di mana layar picker duduk dan route-nya.~~                                                                                                                                                              | **Gugur** (§0). Tidak ada picker. Route `focusLockAppPickerPath` yang sudah terlanjur ada di `app_router.dart` harus dihapus (§8 Phase A5).                                                                                                                                                                                                                             | Tidak                                                  |
| **D-AD-4**  | Mekanisme deteksi.                                                                                                                                                                                         | Sinyal siklus hidup: `onUserLeaveHint` **dan** Activity stopped (§3B). Tidak butuh izin. Penegcualian lewat sinyal sistem (telephony, layar, keyguard), bukan daftar package.                                                                                                                                                                                           | Ya — ini inti fitur                                    |
| **D-AD-5**  | Perilaku service saat user menggeser Qurafy dari Recents.                                                                                                                                                  | `android:stopWithTask="false"` + `onTaskRemoved` **menghentikan** service. Swipe dari Recents mematikan Activity, dan sesi baca hidup di dalam Activity itu — tidak ada sesi hidup yang tersisa untuk dijaga.                                                                                                                                                           | Tidak                                                  |
| **D-AD-6**  | Pemetaan status izin Android ke `FocusLockAuthStatus` (`approved`/`denied`/`notDetermined`/`unsupported`).                                                                                                 | `approved` kalau izin overlay sudah ada. **Bukan lagi dua izin** (§0). `notDetermined` kalau belum pernah memberi dan belum menolak; `denied` kalau pernah diberikan lalu dicabut; `unsupported` untuk API < 26. Status DND **dipisah**, tidak dipaksa masuk enum yang sama — DND opsional, overlay wajib, dan mencampurnya membuat "approved" berarti dua hal berbeda. | Ya — menentukan copy subtitle tile dan perilaku tombol |
| **D-AD-7**  | Apakah status DND memakai enum yang sama dengan `FocusLockAuthStatus`.                                                                                                                                     | Enum baru yang kecil (`dndApproved`/`dndNotDetermined`/`dndDenied`/`dndUnsupported`) atau field boolean terpisah di state. Rekomendasi: field boolean terpisah — DND tidak pernah memblokir sesi, jadi tidak perlu ikut kontrak auth.                                                                                                                                   | Ya — menyentuh state BLoC dan copy UI                  |
| **D-AD-8**  | Kebijakan breakout DND: apakah alarm dan panggilan berbintang boleh menembus.                                                                                                                              | **Dijawab (2026-09-28): boleh.** Menyenyapkan alarm punya implikasi keselamatan (alarm obat, alarm bangun). Fokus tidak sebanding dengan risiko itu.                                                                                                                                                                                                                    | Tidak — sudah diputuskan                               |
| **D-AD-9**  | Apakah overlay menutupi launcher dan Settings.                                                                                                                                                             | Perlu **diverifikasi di device**, bukan diasumsikan. Kalau Settings bisa tertutup, jalan keluar user hanya lewat notifikasi → App info → Force stop (§3C), dan itu harus dinyatakan di copy UI. Kalau ternyata tidak bisa tertutup, user punya jalan keluar langsung dan tidak ada yang perlu diubah.                                                                   | Tidak — tapi menentukan copy                           |
| **D-AD-10** | Perilaku saat split screen: Qurafy dan aplikasi lain berdampingan.                                                                                                                                         | **Dijawab: opsi (a) — tidak diurus untuk v1.** Di split screen penjagaan bisa gagal tanpa gejala (§3B). Opsi (b) ditolak karena overlay yang menutupi kedua sisi membuat split screen tidak bisa dipakai sama sekali, dan opsi (c) menolak sesi yang sah hanya karena kebetulan ada aplikasi lain di layar.                                                             | Tidak — sudah diputuskan                               |
| **D-AD-11** | Tabrakan nama: `docs/prd-mvp.md` memakai istilah **"Focus Mode"** untuk hal yang berbeda — membatasi _konten bacaan_ ke rentang hari berjalan (PRD baris 58, 166). Fitur di dokumen ini adalah _app lock_. | Ganti istilah di UI dan kode Android menjadi **"Kunci Aplikasi"**, dan sisakan "Focus Mode" untuk arti PRD. Kalau tidak, dua hal berbeda memakai satu nama di satu aplikasi.                                                                                                                                                                                            | Ya — menyentuh copy UI, nama class, dan nama file      |

### D-AD-5 — catatan implementasi

`onTaskRemoved` terpasang di `FocusGuardService.kt` dan berhenti sendiri, seperti rekomendasi di tabel. Cabang "kalau sesi masih hidup, service lanjut" tidak pernah tercapai, jadi tidak ditulis sebagai kondisi: sesi baca hidup di dalam Activity Flutter, dan swipe dari Recents justru mematikan Activity itu.

**Ini berubah bentuk di bawah §3B, bukan berubah keputusan.** Sinyal deteksi sekarang datang dari `MainActivity`, bukan dari polling service. Kalau Activity mati, tidak ada lagi yang mengirim sinyal, jadi service kehilangan sumbernya. `onTaskRemoved` yang menghentikan service justru jadi satu-satunya perilaku yang benar. Jaring pengaman `isHostAlive()` di `MainActivity.onCreate`/`onDestroy` tetap dipertahankan — fungsinya sama, menutup jalur Activity dibunuh sistem untuk menghemat memori.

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
- ~~Apakah nama aplikasi yang diblokir disebut.~~ **Gugur** (§0) — Qurafy tidak tahu aplikasi apa yang di depan. Overlay selalu generik.
- Penanda durasi sisa ("12:34 tersisa"). Masih butuh data dari sesi, dan berarti overlay perlu tahu state sesi lewat channel tambahan — biaya naik.

---

## 6. File Structure Checklist

### A. Kotlin (`android/`)

```
android/app/src/main/
├── AndroidManifest.xml                          # UBAH
└── kotlin/id/qurafy/app/
    ├── MainActivity.kt                          # UBAH: ActivityLifecycleCallbacks + onUserLeaveHint
    └── focuslock/
        ├── FocusLockChannel.kt                  # UBAH: buang tiga method
        ├── FocusLockManager.kt                  # UBAH: satu izin, status DND, reconcile rule
        ├── FocusSessionSignal.kt                # BARU: sumber sinyal §3B, termasuk tahan saat panggilan
        ├── FocusOverlay.kt                      # UBAH: tanpa nama package
        ├── FocusGuardService.kt                 # UBAH: dibalik, lihat di bawah
        ├── FocusDndController.kt                # BARU (Phase A6)
        ├── FocusDndRuleProvider.kt              # BARU (Phase A6, ConditionProviderService)
        ├── InstalledAppsReader.kt               # HAPUS (§0)
        └── ForegroundAppDetector.kt             # HAPUS (§0)
```

`FocusGuardService.kt` **tidak dihapus, tapi dibalik arahnya.** Perannya berubah dari "yang mendeteksi" menjadi "yang menegakkan": ia berhenti polling, berhenti memegang daftar blokir, dan hanya menunggu perintah tampil/sembunyi dari `FocusSessionSignal`. Ia tetap harus ada, karena hanya foreground service yang bisa menjaga proses Qurafy tetap hidup saat Activity-nya sudah tidak di depan.

Konvensi nama folder `focuslock/` (huruf kecil, tanpa garis bawah) mengikuti gaya package Kotlin. Berbeda dari `ios/Runner/` yang menaruh semua file flat — di sisi Android subfolder justru wajib, karena `MainActivity.kt` berada di root package dan tidak boleh tercampur.

Tidak ada file Gradle baru. Tidak ada dependency baru: seluruh API yang dibutuhkan (`WindowManager`, `NotificationManager`, `TelephonyManager`, `PowerManager`, `KeyguardManager`) ada di Android SDK.

`AndroidManifest.xml` berubah:

| Perubahan                                                                                     | Alasan                                                                                                                                                                                                                                                                                                                                                                                                               |
| --------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **HAPUS** `<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" />`         | Usage Access dibuang (§0)                                                                                                                                                                                                                                                                                                                                                                                            |
| **HAPUS** `<queries>` intent `MAIN`/`CATEGORY_LAUNCHER`                                       | Hanya dipakai picker (§0). Blok `<queries>` untuk `PROCESS_TEXT` **tetap**                                                                                                                                                                                                                                                                                                                                           |
| **TAMBAH** `<uses-permission android:name="android.permission.ACCESS_NOTIFICATION_POLICY" />` | DND (§3D)                                                                                                                                                                                                                                                                                                                                                                                                            |
| **TIDAK DITAMBAH** `READ_PHONE_STATE` — **diputuskan tidak dipakai**                          | `TelephonyCallback` batal dipakai untuk menahan overlay saat panggilan. Izin ini runtime dengan dialog, jadi ia menambah satu popup yang justru jenis gangguan yang ingin dihindari (§0). Gantinya `AudioManager.getMode()`, yang tidak butuh izin apa pun dan menutup keadaan yang sama (§3B). Perangkat yang tidak melaporkan mode dengan benar adalah risiko yang harus diuji di §9B, bukan alasan menambah izin. |
| **TAMBAH** `<service android:name=".focuslock.FocusDndRuleProvider" ...>`                     | Phase A6 (§3D)                                                                                                                                                                                                                                                                                                                                                                                                       |
| **TETAP** `SYSTEM_ALERT_WINDOW`                                                               | Overlay. Diaktifkan manual lewat `ACTION_MANAGE_OVERLAY_PERMISSION`                                                                                                                                                                                                                                                                                                                                                  |
| **TETAP** `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_SPECIAL_USE`                             | Service                                                                                                                                                                                                                                                                                                                                                                                                              |
| **TETAP** `<service android:name=".focuslock.FocusGuardService" ...>`                         | Termasuk `android:stopWithTask="false"`                                                                                                                                                                                                                                                                                                                                                                              |

`POST_NOTIFICATIONS` sudah ada di manifest — dibutuhkan notifikasi persisten di Android 13+, jadi tidak perlu ditambah.

`MainActivity.kt` sudah memuat `configureFlutterEngine` untuk channel, plus `setHostAlive(true)` di `onCreate` dan `setHostAlive(false)` di `onDestroy`. Yang belum ada: override `onUserLeaveHint()` dan pendaftaran `ActivityLifecycleCallbacks`. `onUserLeaveHint` **wajib** memanggil `super.onUserLeaveHint()`; kalau tidak, perilaku bawaan FlutterActivity ikut rusak.

### B. Dart (`lib/`)

```
lib/core/services/focus_lock_service.dart                       # UBAH
lib/core/router/app_router.dart                                  # UBAH: HAPUS route picker
lib/features/focus_lock/domain/entities/focus_lock_config.dart   # UBAH  (D-AD-1)
lib/features/focus_lock/data/models/focus_lock_config_model.dart # UBAH  (D-AD-1)
lib/features/focus_lock/data/datasources/focus_lock_local_data_source.dart  # UBAH
lib/features/focus_lock/data/repositories/focus_lock_repository_impl.dart   # UBAH
lib/features/focus_lock/domain/repositories/focus_lock_repository.dart      # UBAH
lib/features/focus_lock/domain/usecases/apply_focus_lock_use_case.dart      # UBAH
lib/features/focus_lock/domain/usecases/open_focus_lock_permission_settings_use_case.dart  # UBAH
lib/features/focus_lock/presentation/bloc/focus_lock_bloc.dart   # UBAH
lib/features/focus_lock/presentation/bloc/focus_lock_event.dart  # UBAH
lib/features/focus_lock/presentation/bloc/focus_lock_state.dart  # UBAH (D-AD-7)
lib/features/focus_lock/presentation/widgets/focus_lock_status_tile.dart    # UBAH (copy)
lib/core/constants/focus_lock_status.dart                        # UBAH: buang `usageAccess`
lib/features/read/presentation/widgets/focus_mode_sheet.dart     # UBAH: buang pemanggil route picker
lib/core/di/injection.config.dart                                # REGENERATE via build_runner
```

Dihapus (§8 Phase A5):

```
lib/features/focus_lock/presentation/pages/focus_lock_app_picker_page.dart
lib/features/focus_lock/presentation/bloc/focus_lock_app_picker_bloc.dart
lib/features/focus_lock/presentation/bloc/focus_lock_app_picker_event.dart
lib/features/focus_lock/presentation/bloc/focus_lock_app_picker_state.dart
lib/features/focus_lock/domain/entities/focus_lock_app.dart
lib/features/focus_lock/domain/entities/focus_lock_pick_outcome.dart
lib/features/focus_lock/domain/usecases/list_focus_lock_apps_use_case.dart
lib/features/focus_lock/domain/usecases/pick_focus_lock_apps_use_case.dart
lib/features/focus_lock/domain/usecases/save_focus_lock_apps_use_case.dart
```

Di `focus_lock_service.dart`, getter `_isUnavailable` sudah berbunyi `!(_isIos || _isAndroid) || _isDisabled`, jadi Android **tidak** jatuh ke `unsupported` hari ini. Yang harus berubah bukan getter itu, melainkan `usesInAppPicker`, yang dibuang bersama seluruh cabang picker. Setelah itu method Android tinggal satu: `applyShieldPackages`, dan ia kehilangan argumennya karena tidak ada lagi daftar package (`applyShield` tanpa parameter). Method `listInstalledApps` dan `openUsageAccessSettings` ikut terhapus.

Dua file di luar daftar di atas ikut berubah, dan keduanya mudah terlewat:

- `lib/core/constants/focus_lock_status.dart` — `enum FocusLockPermissionSettings` kehilangan nilai `usageAccess`, dan `focusLockPermissionCopy` kehilangan cabang "akses pakai & overlay" di sisi Android.
- `lib/features/read/presentation/widgets/focus_mode_sheet.dart` baris 455 — pemanggil `context.push(AppRouter.focusLockAppPickerPath)`. Ini satu-satunya pemanggil lintas fitur, dan kalau tidak dihapus `flutter analyze` gagal.

`lib/core/di/injection.config.dart` adalah keluaran build_runner. Jangan disunting tangan; ia ikut berubah setelah `dart run build_runner build --delete-conflicting-outputs`.

---

## 7. MethodChannel Contract — Android

Channel tetap satu: `app.qurafy.quran/focus_lock`. Tiga dari lima method iOS dipakai ulang; dua method Android dibuang, satu ditambah.

| Method                        | Arah              | Android                                                                                                                                                                                                                        | Catatan                 |
| ----------------------------- | ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------- |
| `requestAuthorization`        | Dart → native     | Dipertahankan. Mengembalikan `approved` kalau izin overlay sudah ada; selain itu `notDetermined`. Tidak membuka dialog apa pun                                                                                                 | D-AD-6                  |
| `pickApps`                    | Dart → native     | **Tidak dipakai di Android**                                                                                                                                                                                                   | Tetap                   |
| ~~`listInstalledApps`~~       | ~~Dart → native~~ | **HAPUS** (§0)                                                                                                                                                                                                                 | —                       |
| `applyShield`                 | Dart → native     | **Tanpa argumen.** Menyalakan guard service **dan** menyalakan rule DND                                                                                                                                                        | §4 butir 3              |
| `clearShield`                 | Dart → native     | Mematikan service, melepas overlay, mematikan rule DND                                                                                                                                                                         | —                       |
| `getStatus`                   | Dart → native     | Bentuk balikan sama: `isShieldActive`, `isSelectionValid`, `authStatus`. `isSelectionValid` **berubah arti**: dulu "ada daftar aplikasi tersimpan", sekarang "service benar-benar sedang jalan". Ditambah `dndStatus` (D-AD-7) | —                       |
| ~~`openUsageAccessSettings`~~ | ~~Dart → native~~ | **HAPUS** (§0)                                                                                                                                                                                                                 | —                       |
| `openOverlaySettings`         | Dart → native     | Membuka `Settings.ACTION_MANAGE_OVERLAY_PERMISSION` dengan `package:` Qurafy                                                                                                                                                   | Tombol di subtitle tile |
| `openDndSettings`             | Dart → native     | **BARU.** Membuka `Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS`                                                                                                                                                        | Tombol DND              |

iOS → Dart tetap tidak ada di Android juga. Reconcile tetap tarik-ulang lewat `getStatus` saat `AppLifecycleState.resumed`, seperti §6B dokumen iOS — dan di Android reconcile itu **juga** yang membereskan rule DND yatim (§3D).

---

## 8. Roadmap Fase

Tidak ada long-lead eksternal di Android. Beda dari iOS yang tertahan entitlement Apple. Yang ada hanya keputusan D-AD yang harus dijawab sebelum fase terkait.

**Catatan status.** Phase A1 sampai A4 sudah ditandai selesai di draf sebelumnya, dan kodenya memang ada di disk. Revisi §0 membuat sebagian hasil itu tidak berlaku lagi. Karena itu Phase A5 di bawah berisi **pembongkaran**, bukan penambahan. Ini bukan pekerjaan yang salah dikerjakan — spec-nya yang berubah setelah kodenya ditulis, dan itu memang hak user.

### Phase A0 — Keputusan

- [ ] Jawab **D-AD-1** (bentuk config) — blocking untuk A5.
- [ ] Jawab **D-AD-2** (desain overlay) — blocking untuk A3.
- [ ] Jawab **D-AD-4** (mekanisme deteksi) — blocking untuk A3.
- [ ] Jawab **D-AD-6**, **D-AD-7** (pemetaan status) — blocking untuk A5.
- [x] Jawab **D-AD-8** (breakout DND) — **dijawab: alarm dan panggilan berbintang boleh menembus**, sesuai rekomendasi. Diwujudkan sebagai `ZenPolicy.allowAlarms(true)` + `allowCalls(PEOPLE_TYPE_STARRED)` dengan `INTERRUPTION_FILTER_PRIORITY`.
- [ ] Jawab **D-AD-11** (tabrakan nama "Focus Mode") — blocking untuk copy UI.
- [ ] Konfirmasi **D-AD-5**. Catat **D-AD-9** sebagai terbuka. **D-AD-10** sudah dijawab (opsi a) dan tidak lagi blocking.

### Phase A5 — Pembongkaran tumpukan picker

Dikerjakan lebih dulu, sebelum apa pun yang baru. Fungsinya: menyisakan basis kode yang bersih untuk arah baru, supaya tidak ada dua desain hidup bersamaan.

- [ ] Hapus sembilan file Dart di §6B.
- [ ] Hapus route `focusLockAppPickerPath` + import-nya di `app_router.dart`.
- [ ] Hapus `InstalledAppsReader.kt` dan `ForegroundAppDetector.kt`; hapus entry `<queries>` LAUNCHER dan `PACKAGE_USAGE_STATS` di manifest.
- [ ] Ganti method `listInstalledApps` dan `openUsageAccessSettings` di `FocusLockChannel.kt`.
- [ ] Sederhanakan `FocusLockConfig` + model: buang `blockedPackages` (D-AD-1).
- [ ] Ganti `_isUnavailable` di `focus_lock_service.dart` jadi sadar-platform (§6B).
- [ ] `FocusLockBloc`: buang cabang picker; `FocusLockAppsPickRequested` tidak lagi punya padanan Android.
- [ ] Gerbang AGENTS.md §2.11: `dart format lib test`, `flutter analyze`, test relevan.

### Phase A2 — Kotlin: izin dan channel

Cek izin overlay dan DND, `getStatus`, dan channel dua arah. Belum ada overlay, belum ada deteksi.

- [x] `FocusLockChannel.kt` + `setupFocusLockChannel(...)` di `MainActivity.kt`.
- [x] `FocusLockManager.kt`: `Settings.canDrawOverlays` untuk overlay, `getStatus`.
- [ ] `FocusLockManager.kt`: cek `NotificationManager.isNotificationPolicyAccessGranted()` untuk DND.
- [ ] Verifikasi: `requestAuthorization` melaporkan status izin dengan benar. — butuh device Android; tertahan blocker Gradle di bawah.

### Phase A3 — Kotlin: sinyal sesi, overlay, dan guard service

Inti fiturnya. Butuh D-AD-2 dan D-AD-4 sudah dijawab.

- [x] `FocusOverlay.kt`: pasang/lepas window, cabang `TYPE_APPLICATION_OVERLAY` (26+) dan `TYPE_PHONE` (24–25), tombol Back tertelan, tombol "Kembali ke Qurafy" membuka Qurafy.
- [x] `FocusGuardService.kt`: foreground service, notifikasi persisten, `stopWithTask="false"`, `onDestroy` melepas overlay.
- [ ] `FocusSessionSignal.kt`: `onUserLeaveHint` + `ActivityLifecycleCallbacks` (§3B). **Menggantikan** peran detektor lama, termasuk menahan overlay saat panggilan lewat `AudioManager.getMode()`.
- [ ] `FocusGuardService.kt`: buang polling dan daftar blokir; terima perintah tampil/sembunyi dari `FocusSessionSignal`.
- [ ] `FocusOverlay.kt`: buang argumen nama package.
- [ ] Notifikasi persisten: teksnya menyatakan jalan keluar darurat (§3C).
- [ ] Verifikasi awal di device: lihat §9B.

### Phase A4 — Wiring Dua Situs

Sama seperti Phase 4 iOS, karena abstraksinya di level repository.

- [x] Sesi fisik (`physical_timer_page.dart`): apply/release sudah terpasang.
- [x] Sesi digital (`khatam_reader_page.dart`): idem.
- [x] `focus_mode_sheet.dart`: subtitle tile berhenti berbunyi "Perlu iOS 16 ke atas." saat berjalan di Android.
- [x] `focus_lock_status_tile.dart`: baris DND ditambahkan (Phase A6). `focus_mode_sheet.dart` masih memakai copy lama — satu izin overlay sudah berlaku, tapi baris DND belum ditambahkan di sana.
- [x] **Focus Mode menuntut izin, dan itu ditegakkan di titik masuk.** Tombol "Mulai Membaca"/"Lanjutkan Membaca" di `focus_mode_sheet.dart` mati selama Focus Mode menyala dan kuncinya belum siap; sesi biasa (Focus Mode dimatikan user) tidak menuntut izin apa pun. Status yang belum terbaca — `null` atau `FocusLockFailure` — **tidak** memblokir: memblokir di situ mengunci user dari sesi baca hanya karena satu pembacaan gagal. Satu-satunya jalan masuk sesi ada di `khatam_plan_page.dart` lewat sheet ini, jadi tidak ada jalur lain yang melewatinya.
- [x] **Bug sumber status diperbaiki.** State yang disusun sesudah rekonsiliasi, pemasangan, dan pelepasan kunci dulu membaca `authStatus` dari config tersimpan lebih dulu. Di Android config tidak pernah menyimpan izin overlay — yang menyimpannya sistem — jadi setiap state itu melaporkan `notDetermined` dan kartu status kembali menampilkan "Izinkan" padahal izinnya sudah ada, sampai aplikasi keluar-masuk foreground. Sekarang platform yang dibaca lebih dulu, config hanya cadangan (`FocusLockBloc._ready`).
- [ ] Overlay dan guard dilepas di semua jalur keluar sesi, termasuk `dispose()`.

### Phase A6 — Kotlin: DND

**Fase terpisah, tidak dibundel ke A3.** Alasannya di §3D: DND punya izin sendiri, siklus hidup rule sendiri, dan — yang paling menentukan — ia **tidak fail-open**. Menggabungkannya ke A3 berarti mencampur dua model kegagalan yang berlawanan dalam satu fase, dan itu jenis kekeliruan yang baru ketahuan saat user mengeluh ponselnya senyap.

- [x] `FocusDndController.kt`: buat, nyalakan, matikan, dan rekonsiliasi `AutomaticZenRule` berdasarkan ID tersimpan.
- [x] `FocusDndRuleProvider.kt`: `ConditionProviderService` + entry manifest. Verifikasi bentuk API terhadap `android.jar` API 36 dulu.
- [x] `FocusDndController`: reconcile di cold start — matikan rule menyala yang tidak punya sesi hidup.
- [x] Hormati keputusan D-AD-8 soal alarm dan panggilan berbintang.
- [x] `openDndSettings` di channel.

**Bentuk API yang diverifikasi terhadap `android.jar` API 36** (`javap` + `platforms/android-36/data/api-versions.xml`), bukan dari ingatan:

| Simbol                                                                                                         | API               | Catatan                                             |
| -------------------------------------------------------------------------------------------------------------- | ----------------- | --------------------------------------------------- |
| `AutomaticZenRule(String id, ComponentName owner, ComponentName configActivity, Uri, ZenPolicy, int, boolean)` | 29                | Dipakai di API 29 ke atas, dengan ID milik aplikasi |
| `AutomaticZenRule(String name, ComponentName owner, Uri, int, boolean)`                                        | 24, deprecated 29 | Dipakai di API 24–28                                |
| `ZenPolicy.Builder.allowAlarms(boolean)` / `allowCalls(int)`                                                   | 29                | Breakout D-AD-8                                     |
| `NotificationManager.add/update/remove/getAutomaticZenRule`                                                    | 24                | —                                                   |
| `NotificationManager.isNotificationPolicyAccessGranted()`                                                      | 23                | —                                                   |
| `ConditionProviderService.onConnected/onSubscribe/onUnsubscribe`                                               | 24, deprecated 29 | Ketiganya abstrak, jadi wajib di-override           |

**Yang belum terbukti, dan hanya bisa dibuktikan di device** (§9B): apakah rule yang dinyalakan manual benar-benar menyala tanpa provider melaporkan kondisi, dan apakah force-quit serta reboot meninggalkan rule yatim. Perilaku reconcile-nya sendiri sudah ada di `MainActivity.onCreate` dan `FocusGuardService.onDestroy`, tapi keduanya belum pernah dijalankan di perangkat nyata.

**Bentuk rule di API 24–28 memakai konstruktor lama**, yang tidak menerima `ZenPolicy`. Breakout-nya di sana mengikuti bawaan mode Prioritas, bukan kebijakan eksplisit — dua perilaku yang sama-sama memenuhi D-AD-8, tapi lewat jalur yang berbeda.

### Phase A7 — Verifikasi dan Rilis

- [ ] Unit test Dart hijau (§9A).
- [ ] Checklist manual device §9B lulus.
- [ ] Tidak ada kebocoran: setelah sesi selesai, tidak ada notifikasi persisten, tidak ada overlay, **dan tidak ada rule DND yang menyala**.
- [ ] `FeatureFlags.focusLockEnabled` dinyalakan `true` — setelah checklist lulus, tidak sebelum.

### Blocker Gradle — pre-existing, di luar fitur ini

Dua hal ini membuat `flutter run`/`flutter build` tidak bisa dipakai untuk verifikasi di device. Keduanya **bukan** berasal dari kerja focus lock, dan keduanya sudah ada di `main`:

1. **Versi plugin google-services bentrok.** `android/settings.gradle.kts` memakai `com.google.gms.google-services` **4.4.2**, sementara `android/build.gradle.kts` baris 26–28 mendeklarasikan ulang plugin yang sama dengan versi **4.5.0**. Satu versi harus dihapus dari salah satu sisi.
2. **`Product Flavor uat contains custom resource values, but the feature is disabled.`** `productFlavors` memakai `resValue("string", "app_name", …)`, dan di AGP 9 (dipaksa lewat `android.newDsl=false` di `gradle.properties`) fitur itu perlu dinyalakan dulu dengan `buildFeatures { resValues = true }` di `android/app/build.gradle.kts`.

Keduanya menunggu keputusan user sebelum diubah (AGENTS.md §8). Sampai beres, verifikasi Kotlin dikerjakan di luar Gradle: seluruh sumber dikompilasi langsung dengan `K2JVMCompiler` memakai `android.jar` API 36 dan jar Flutter embedding dari cache Gradle.

**Status 2026-09-28: keduanya sudah tidak mereproduksi.** `resValues = true` sudah ada di `build.gradle.kts`, dan plugin `com.google.gms.google-services` sekarang hanya dideklarasikan sekali dengan versi 4.5.0 di `settings.gradle.kts`. Buktinya: `./gradlew :app:compileUatDebugKotlin :app:processUatDebugMainManifest` berakhir `BUILD SUCCESSFUL`. Jalur kompilasi luar Gradle di atas tidak lagi diperlukan untuk perubahan berikutnya — yang masih menuntut device adalah §9B, bukan kompilasinya.

**Ini makin menghambat setelah §0.** Draf lama bisa mengklaim A2/A3 selesai sebagian tanpa device. Arah baru tidak bisa: seluruh §3B adalah perilaku siklus hidup yang **hanya** bisa dibuktikan di device — kapan `onUserLeaveHint` menyala, apakah notifikasi-tap memicunya, apakah panggilan masuk benar-benar tidak memicunya. Blocker Gradle ini naik dari "mengganggu" menjadi **blocking untuk verifikasi inti fitur**.

---

## 9. Verifikasi

### A. Unit test Dart (jalan tanpa device)

Kelima poin di bawah **dilewati atas permintaan user** untuk pass integrasi sebelumnya (deviasi sadar dari AGENTS.md §2.11). Ini utang yang harus dibayar sebelum `FeatureFlags.focusLockEnabled` dinyalakan, bukan pekerjaan yang boleh hilang.

- [ ] `FocusLockConfig` round-trip JSON tanpa `blockedPackages`.
- [ ] Config iOS lama (hanya `selectionBlob`) tetap terbaca — tidak ada migrasi yang merusak data user yang sudah ada.
- [ ] Config Android lama yang **masih berisi** `blockedPackages` tetap terbaca tanpa crash — field itu diabaikan, bukan jadi penyebab gagal parse. Ini penting: ada build yang sudah menyimpan bentuk lama.
- [ ] `FocusLockService` di platform non-iOS/non-Android tetap mengembalikan `unsupported`.
- [ ] `_focusLockSubtitle` mengembalikan string Android yang benar untuk tiap `authStatus`.
- [ ] Test yang sudah ada di `test/features/khatam/domain/` tidak berubah perilakunya.
- [ ] Test DND: `focusLockDndCopy` untuk ketiga keadaan, dan `FocusLockReady` yang membawa `isDndGranted`/`isDndActive` dari status platform. **Belum ditulis — dilewati atas permintaan user pada pass Phase A6**, bersama kelima poin di atas.

### B. Checklist Manual di Device

Prasyarat: `FeatureFlags.focusLockEnabled` sudah `true`, dan blocker Gradle §8 sudah beres.

**Izin & pengaturan**

- [ ] **Izin overlay.** Pertama kali menekan toggle, app mengarahkan ke Settings overlay. Setelah diaktifkan dan kembali, status tile berubah — tidak diam, tidak crash.
- [ ] **Izin DND.** Alur yang sama untuk DND.
- [ ] **Tidak ada permintaan Usage Access.** Tidak ada layar Settings usage access yang muncul di jalur mana pun.
- [ ] **Daftar aplikasi.** UI tidak lagi punya layar picker; route `/settings/focus-lock-apps` tidak bisa dicapai.

**Deteksi (§3B) — ini inti yang paling perlu diuji**

- [ ] **Sesi fisik.** Mulai sesi → tekan Home → overlay muncul → tombol "Kembali ke Qurafy" membawa balik ke Qurafy → selesaikan target → overlay tidak pernah muncul lagi.
- [ ] **Sesi digital.** Sama, untuk jalur `KhatamReaderPage`.
- [ ] **Buka aplikasi lain langsung.** Tekan Home lalu buka aplikasi apa pun → overlay muncul.
- [ ] **Panggilan masuk.** Telepon device saat sesi jalan dan Qurafy di depan → overlay **tidak** muncul → panggilan bisa dijawab → setelah selesai dan kembali ke Qurafy, tidak ada overlay nyangkut.
- [ ] **Panggilan masuk saat overlay sudah tampil.** Telepon device saat overlay sedang tampil → overlay menahan diri selama panggilan.
- [ ] **Layar mati.** Matikan layar saat sesi jalan → nyalakan lagi → overlay tidak muncul mendadak saat layar masih terkunci.
- [ ] **Tap notifikasi.** Kirim notifikasi ke device, tap, biarkan aplikasi lain terbuka. Catat: apakah overlay muncul? **Ini lubang yang belum terverifikasi (§3B) — hasilnya harus ditulis di dokumen ini, bukan ditebak.**
- [ ] **Split screen.** Buka Qurafy dan aplikasi lain berdampingan. Catat perilakunya. Ini memang gagal tanpa gejala menurut D-AD-10, jadi yang dicatat adalah seberapa sering jalur ini kena, bukan apakah ia lulus.
- [ ] **Tombol Back di overlay.** Tekan Back saat overlay tampil → tetap di overlay, tidak menembus ke aplikasi di bawahnya.
- [ ] **Launcher dan Settings (D-AD-9).** Catat apakah overlay menutupi keduanya. Kalau Settings tertutup, verifikasi jalan keluar lewat notifikasi → App info → Force stop benar-benar bisa dicapai.

**DND (Phase A6)**

- [ ] Mulai sesi → kirim pesan/email ke device → tidak ada suara, tidak ada getaran.
- [ ] Alarm tetap berbunyi (sesuai keputusan D-AD-8).
- [ ] Selesaikan sesi → notifikasi berbunyi normal lagi. **Bukan** sesudah beberapa menit.
- [ ] **Force-quit saat sesi jalan** → buka Qurafy lagi → rule DND ikut mati. Kalau tidak, ini bug paling serius di fitur ini (§3D).
- [ ] **Reboot saat sesi jalan** → DND tidak menyala kembali; overlay tidak muncul.
- [ ] Mode DND yang sudah ada sebelumnya (mis. jadwal tidur milik user) tidak rusak.

**Siklus hidup lain**

- [ ] **Qurafy sendiri.** Tidak mungkin mengunci diri sendiri; overlay hanya hidup saat Activity Qurafy stopped.
- [ ] **Force-quit.** Kill Qurafy saat sesi jalan → overlay dan notifikasi ikut hilang (fail-open, §2 batasan 3). Buka lagi → state sesi konsisten dengan UI.
- [ ] **Reboot.** Ulang device saat sesi jalan → tidak ada blocking tersisa, tidak ada service hantu.
- [ ] **Sesi biasa** (Kunci Aplikasi mati) → tidak ada notifikasi, tidak ada service, tidak ada blocking, tidak ada DND.
- [ ] **Baterai.** Satu sesi 15 menit dengan layar hidup: tidak ada anomali baterai. Arah baru mestinya **lebih hemat** dari draf lama karena polling 500 ms hilang seluruhnya.
- [ ] **OEM killer.** Ulangi uji sesi di device Xiaomi/Realme/Oppo/Vivo kalau ada — MIUI dan ColorOS membunuh foreground service kalau app belum di-allowlist "Autostart" dan "Battery: no restrictions". Catat di dokumen ini kalau perlu instruksi tambahan untuk user.

### C. Kenapa Emulator Tidak Cukup

Emulator bisa dipakai untuk Phase A2. Yang **tidak** bisa dipercaya di emulator:

- Perilaku siklus hidup terhadap panggilan masuk — emulator tidak punya panggilan sungguhan, dan ini justru sinyal pengecualian utama di §3B.
- Perilaku OEM memory killer — emulator tidak menirunya sama sekali.
- Perilaku baterai di perangkat nyata.
- Izin overlay di beberapa image emulator berperilaku berbeda dari device.
- Tombol Back dan gestur navigasi.

Checklist §9B dijalankan di device fisik, minimal satu device dengan API 34+ dan satu dengan API 26–28 kalau tersedia.

---

## 10. Play Console dan Rilis

- **Tidak ada akun berbayar yang dibutuhkan untuk mengerjakan atau menguji fitur ini.** Sideload APK ke device sendiri sudah cukup.
- **Tidak ada izin di fitur ini yang butuh formulir deklarasi Play.** `SYSTEM_ALERT_WINDOW`, `ACCESS_NOTIFICATION_POLICY`, dan ~~`PACKAGE_USAGE_STATS`~~ bukan izin runtime yang menuntut justifikasi di muka. Ini tetap benar setelah §0, dan sekarang lebih sederhana karena satu izin lebih sedikit.
- ~~**Route B (Accessibility) butuh deklarasi.**~~ **Tidak berlaku** — Route B tidak lagi punya peran setelah §0. Tidak ada jalur upgrade ke Accessibility yang disiapkan, karena sinyal siklus hidup sudah cukup untuk mode blanket.
- **`FOREGROUND_SERVICE_SPECIAL_USE` menuntut deklarasi Play Console, dan itu utang yang sudah ada sekarang.** Untuk `targetSdk` 14+, app content declaration mensyaratkan empat hal: deskripsi, dampak ke user kalau service ditunda atau dihentikan, **tautan video**, dan pemilihan use case. `specialUse` tidak dikecualikan. Ini **bukan** disebabkan oleh §0 — `FOREGROUND_SERVICE_SPECIAL_USE` sudah ada di manifest sebelum revisi ini — tapi §0 tidak menghapusnya, jadi utangnya tetap dan harus dibayar sebelum rilis.
- **Kebijakan gangguan Play perlu dibaca ulang terhadap perilaku baru.** Policy melarang "mengganggu, merusak, atau mengakses perangkat user... aplikasi lain di perangkat" — contoh yang disebut adalah pemblokir iklan dan kecurangan game, bukan pemblokir distraksi. Yang berubah dengan §0: overlay sekarang menutupi **semua** aplikasi, bukan sebagian. Syarat amannya tetap sama dan sekarang lebih penting: jalan keluar yang jelas dan tidak bisa disembunyikan (§3C), tidak memblokir iklan, tidak menghalangi uninstall.
- **Notifikasi persisten tidak bisa dimatikan** (§2 batasan 4). Copy notifikasi harus jelas kenapa ada **dan** bagaimana cara keluarnya (§3C). Notifikasi yang tidak menjelaskan diri akan dilaporkan sebagai iklan/spam.
- **Flavor.** Kedua flavor (`uat.app.qurafy.quran`, `app.qurafy.quran`) memakai permission yang sama. Tidak ada perbedaan perilaku antar flavor.

---

## 11. Perbandingan iOS vs Android

|                       | iOS (sudah ada)                           | Android (dokumen ini)                                                     |
| --------------------- | ----------------------------------------- | ------------------------------------------------------------------------- |
| Penegak               | OS, lewat `ManagedSettingsStore`          | Proses Qurafy, lewat overlay                                              |
| Cakupan               | Hanya aplikasi yang dipilih user          | **Semua aplikasi**, kecuali pengecualian sistem                           |
| Pilih aplikasi        | `FamilyActivityPicker` bawaan sistem      | Tidak ada (D-AD-3 gugur)                                                  |
| Data pilihan          | Blob opaque, Dart tidak pernah parse      | Tidak ada                                                                 |
| Deteksi               | OS tahu aplikasi terdepan                 | Sinyal siklus hidup Activity, tanpa izin                                  |
| Izin                  | `AuthorizationCenter` + entitlement       | Izin Settings manual + foreground service. Usage Access **tidak** dipakai |
| Senyapkan notifikasi  | Tidak ada                                 | `ACCESS_NOTIFICATION_POLICY` + `AutomaticZenRule`                         |
| Ikon shield           | Ikon bawaan sistem                        | Digambar sendiri, token design system                                     |
| Force-quit saat aktif | Shield **tetap** terpasang                | Blocking **hilang**                                                       |
| Reboot saat aktif     | Shield **tetap** terpasang                | Blocking **hilang**                                                       |
| DND saat force-quit   | Tidak berlaku                             | **Tetap menyala** — satu-satunya bagian yang tidak fail-open              |
| Reconcile cold start  | Wajib, membereskan shield yatim           | Overlay hampir selalu `none`; DND **wajib**                               |
| Notifikasi persisten  | Tidak ada                                 | Wajib, dan sekaligus jalan keluar darurat                                 |
| Blocker rilis         | Entitlement Apple (hari–minggu)           | Deklarasi FGS `specialUse` + video                                        |
| Menutupi launcher     | Tidak berlaku                             | Perlu diverifikasi (D-AD-9)                                               |
| Menutupi Settings     | Tidak berlaku                             | Perlu diverifikasi (D-AD-9)                                               |
| Minimum OS            | iOS 16 (target 15.0, dijaga `#available`) | API 26 untuk `TYPE_APPLICATION_OVERLAY`, API 24–25 pakai `TYPE_PHONE`     |

Satu hal yang **sama** di kedua platform: Qurafy tidak bisa memblokir dirinya sendiri, dan abstraksi lintas platform tetap di level repository, bukan di level native.

---

## 12. Di Luar Scope Android v1

- **Route B (AccessibilityService).** Tidak lagi disiapkan sebagai upgrade (§10). Sinyal siklus hidup sudah cukup.
- **Blokir per aplikasi.** Mustahil tanpa Usage Access (§0), bukan sekadar ditunda.
- **Screen Pinning (`startLockTask`).** Ditolak sebagai mekanisme (§3E).
- **Jadwal blokir otomatis.** Butuh `AlarmManager`, tidak ada acuan sesi (§3E).
- **Device owner / MDM.** Tidak proporsional untuk aplikasi konsumen (§3E).
- **Blokir level jaringan (VPN service).** Produk berbeda; memblokir lalu lintas, bukan aplikasi.
- **Penanda durasi sisa di overlay.** Butuh kanal data sesi ke native, biaya naik (D-AD-2).
- **Split screen.** Diterima sebagai batas v1 (D-AD-10): penjagaan bisa gagal tanpa gejala saat Qurafy dan aplikasi lain berdampingan.
- **Entry point di Settings.** Sama seperti iOS, v1 hanya lewat sheet pengaturan.
- **Memperbaiki pelanggaran `getIt<...>()` di `physical_timer_page.dart:71-72` dan `khatam_reader_page.dart:80`.** Technical debt terpisah, dilarang dibundel oleh AGENTS.md §7.4.
- **Memperbaiki 5 test yang sudah gagal sebelum fitur ini** (`home_bloc_test.dart:194`, `khatam_business_rules_test.dart:50`, `:118`, `:154`, `reading_session_test.dart:64`). Bukan regresi dari pekerjaan ini.
- **Blocker Gradle (§8).** Pre-existing, di luar fitur ini, menunggu keputusan user.
