# Analisa Fitur: Suara Adzan & Pengaturan Waktu Sholat

**Status:** analisa final, siap koding. Belum ada perubahan kode.
**Rujukan:** `docs/prayertime.md` (perhitungan waktu sholat), `docs/notifications.md` (presenter notifikasi), `docs/reminders.md` (pola pengaturan perangkat), `docs/design-system.md` (§7 komponen, §8 warna).
**Cakupan:** suara adzan saat masuk waktu sholat + layar pengaturan (mode, sakelar per waktu, matikan). Satu suara adzan default, tanpa pemilih qari.

---

## 0. Keputusan Final (Disetujui Pengguna)

| # | Topik | Keputusan |
| --- | --- | --- |
| 1 | Mode | **Adzan · Getar saja · Hening (hanya notif)** + sakelar induk untuk **Mati** |
| 2 | Kondisi awal | **Default mati**. Pengguna menyalakan sendiri dari Pengaturan → Suara adzan |
| 3 | Sakelar | Sakelar induk global + sakelar per waktu (5 waktu) |
| 4 | App terbuka saat adzan | Putar adzan penuh + tombol "Hentikan adzan" |
| 5 | Berkas audio | **Satu** adzan default, dicari dari sumber bebas lisensi (tanggung jawab pengembang) |
| 6 | Musik app lain (Spotify dst.) | Di-*duck* (dikecilkan), tidak dihentikan |
| 7 | Tier | Gratis untuk semua |

Default mati mengikuti `BR-REM-1`: tidak ada alarm, tidak ada permintaan izin, sampai pengguna menyalakan sakelar induk. Saat sakelar dinyalakan dan izin exact (Android) belum ada, layar izin sistem diminta pada aksi itu juga; bukan saat aplikasi dibuka.

---

## 1. Ringkasan Keputusan yang Harus Dibaca Dulu

Ini pola yang dipakai aplikasi Muslim besar (Muslim Pro, Pray Watch, Athan, Pillars), terverifikasi dari dokumentasi bantuan resmi mereka:

| Keadaan aplikasi | Android | iOS |
| --- | --- | --- |
| App ditutup / background | **Adzan penuh bisa** — rekaman 2–4 menit jadi bunyi notifikasi (`raw resource`, tanpa batas 30 detik, tanpa foreground service). Bunyi terhenti bila panel notifikasi ditarik / notifikasi lain berbunyi | **Hanya potongan ≤30 detik** sebagai bunyi notifikasi (batas keras Apple) |
| App terbuka (foreground) | Adzan penuh (just_audio) | Adzan penuh (just_audio) |
| Ketuk notifikasi | Membuka app | **Ini satu-satunya cara iOS memutar adzan penuh** — notifikasi ditekan → app terbuka → adzan diputar |
| Mode getar / hening / mati | Bisa, per kanal | Bisa, per notifikasi |

Yang **tidak** dipakai: foreground service + kode native audio di Android. Bunyi notifikasi `raw resource` sudah cukup untuk adzan penuh.

---

## 2. Keadaan Sekarang (Fakta di Kode)

| Hal | Status |
| --- | --- |
| Waktu sholat dihitung lokal | `lib/features/prayer_time/data/datasources/prayer_time_local_data_source.dart` — 5 waktu + terbit, sudah final (ihtiyat sudah masuk), tidak perlu dihitung ulang |
| Penjadwalan notifikasi waktu sholat | **Belum ada.** `zonedSchedule` tidak dipakai di mana pun (`grep` kosong) |
| Notifikasi yang ada | Hanya tampil langsung (`plugin.show`) dari push server: `BaseNotificationPresenter`, `ReminderNotificationPresenter` (id 1000+), `SystemNotificationPresenter` (id dari hashCode) |
| Izin notifikasi | Sudah diminta saat start: `NotificationPermissionService.requestNotificationPermission()` di `lib/main.dart:51`; manifest sudah punya `POST_NOTIFICATIONS` + `VIBRATE` |
| Izin alarm exact | **Belum ada** `SCHEDULE_EXACT_ALARM` di `AndroidManifest.xml` |
| Pemutar audio | `just_audio` + `audio_service` sudah terpasang; `ChapterAudioHandler` (murottal) adalah satu-satunya handler audio_service. Ada `BaseAudioPlayerService` |
| Aset audio | Belum ada audio adzan; belum ada mekanisme unduh audio selain cache quran |
| Paket `timezone` | Hanya dependensi transitif `flutter_local_notifications` 19.5.0. Untuk `tz.TZDateTime` harus jadi dependensi langsung (**perlu izin**, AGENTS.md §8) |
| Pengaturan preferensi | `UserSettings` disimpan di server (`/api/v1/settings`), hanya preferensi baca/tema |

Fitur ini **menambah modul baru di `features/prayer_time/`** + satu service di `core/services`. Tidak ada endpoint baru yang wajib.

---

## 3. Spesifikasi Perilaku

### 3.1 Mode

```dart
enum PrayerSoundMode { adhan, vibrateOnly, silent }
```

- `adhan` — notifikasi berbunyi (kanal suara, satu adzan default).
- `vibrateOnly` — kanal tanpa suara, getar pola panjang.
- `silent` — kanal senyap, tetap muncul di shade.

"Mati" bukan nilai mode, melainkan **sakelar induk** (`enabled == false` → tidak ada penjadwalan sama sekali).

### 3.2 Sakelar per waktu

5 waktu wajib (Subuh, Dzuhur, Ashar, Maghrib, Isya). **Terbit tidak** — bukan waktu sholat. Tiap waktu punya sakelar sendiri; default semua menyala. Alarm hanya dibuat untuk waktu yang `activePrayers` berisi.

### 3.3 Kondisi awal

Saat pertama kali: `enabled = false` sehingga tidak ada alarm dan tidak ada permintaan izin. Mode bawaan `adhan` dan 5 waktu aktif baru berlaku setelah pengguna menyalakan sakelar induk. Izin notifikasi tetap diminta saat aplikasi dibuka (sudah ada di `main.dart`); izin alarm exact (Android 12+) diminta ketika pengguna menyalakan sakelar atau menekan "Izinkan" di layar Suara adzan.

### 3.4 Adzan penuh saat app terbuka & lewat ketuk-notifikasi

Dua jalur menuju adzan penuh:

1. **App terbuka** saat waktu masuk — putar adzan penuh via `just_audio`, jeda murottal sendiri (`ChapterAudioHandler`), dan *duck* musik app lain via `audio_session`. Tombol "Hentikan adzan" di Home.
2. **Ketuk notifikasi** (krusial untuk iOS) — payload berisi `{ prayer, fullAdhan: true }`; app terbuka di Home lalu langsung memutar adzan penuh.

Saat adzan in-app selesai, murottal yang tadi dijeda **dilanjutkan** (musik app lain dikembalikan volume normalnya oleh audio session).

### 3.5 Berkas audio (satu adzan default)

Tidak ada pemilih qari. Rekaman yang dipakai:

**Nasser al-Qatami – Adhan** (Internet Archive, *Adhan Notifications*, **Public
Domain Mark 1.0**). Atribusi tampil di layar Pengaturan → Suara adzan. Foto di
banner dari Wikimedia Commons (Ayman dhū alghiná, CC BY-SA 4.0).

| Berkas | Ukuran | Dipakai untuk |
| --- | --- | --- |
| `assets/audio/adhan/adhan_full.m4a` (2 mnt 12 dtk, AAC stereo 96 kbps, sumber 22,05 kHz) | 1,5 MB | Pemutaran adzan penuh in-app (Android + iOS) |
| `android/app/src/main/res/raw/adhan_full.m4a` | 1,5 MB | Bunyi notifikasi Android |
| `ios/Runner/adhan_29s.wav` (PCM 16-bit mono 22,05 kHz, 29 dtk) | 1,2 MB | Bunyi notifikasi iOS |

Catatan teknis:

- Bunyi notifikasi Android **wajib** `raw resource`; aset Flutter tidak bisa
  dipakai. Karena itu berkas penuh ada dua salinan.
- Resource itu dirujuk lewat nama dari Dart, jadi **tidak terlihat** oleh
  resource shrinker. `android/app/src/main/res/raw/keep.xml` menahannya
  (`tools:keep="@raw/adhan_full"`). Tanpa penanda ini APK rilis kehilangan
  bunyi dan plugin melaporkan `invalid_sound`.
- Bunyi notifikasi iOS dibundel langsung di target Xcode Runner
  (Copy Bundle Resources). Aset Flutter berada di
  `App.framework/flutter_assets` sehingga tidak bisa dipakai sebagai bunyi
  notifikasi; jalur `Library/Sounds` juga dihindari karena terbukti tidak
  berbunyi di perangkat uji. Format PCM dipilih karena paling kompatibel.

### 3.6 Perilaku iOS per keadaan app

| Keadaan app | Notifikasi | Yang berbunyi | Adzan penuh? |
| --- | --- | --- | --- |
| Foreground (sedang dipakai) | Banner senyap (bunyi notifikasi dimatikan default di foreground) | `just_audio` di dalam app | **Ya**, 2–4 menit |
| Background (app switcher / terkunci / pindah app) | Ya | Bunyi notifikasi `.caf` ≤30 dtk | Hanya lewat **ketuk notifikasi** |
| Di-kill (swipe up / force quit) | Ya — dijadwalkan **oleh OS**, bukan proses app | Bunyi notifikasi `.caf` ≤30 dtk | Hanya lewat **ketuk notifikasi** (cold start) |

Aturan implementasi:

1. **Foreground**: `DarwinInitializationSettings(defaultPresentSound: false, defaultPresentBanner: true)` supaya tidak dobel. Adzan penuh diputar `just_audio`, dijadwalkan dengan `Timer` ke jam yang tepat (`PrayerTimeBloc` tick 15 detik terlalu kasar untuk memulai audio).
2. **Background**: proses di-suspend, tidak ada kode Dart yang jalan. Suara = bunyi notifikasi. Ditekan → `onDidReceiveNotificationResponse` → putar adzan penuh.
3. **Di-kill**: permintaan disimpan `UNUserNotificationCenter`, tetap dikirim setelah force-quit dan reboot. Ketuk → cold start → baca payload `getNotificationAppLaunchDetails()` → putar adzan penuh setelah frame pertama.
4. **Jendela jadwal**: iOS membatasi 64 notifikasi tertunda → 5 × 12 hari = 60. Jadwalkan 12 hari, isi ulang tiap app dibuka. Tidak dibuka 12 hari = adzan berhenti sampai dibuka lagi.
5. **Audio in-app** `AVAudioSession` kategori `playback` — tetap berbunyi walau sakelar senyap aktif (berbeda dari bunyi notifikasi). Musik app lain di-*duck*.
6. **Batasan tak terakali**: bunyi notifikasi mati saat sakelar senyap / Focus-DND; `Critical Alerts` tidak tersedia untuk app sholat; app tidak bisa membuka diri sendiri; bunyi notifikasi berhenti bila banner ditutup (pengguna bisa set Banner Style → Persistent).

---

## 4. Model Data

### 4.1 Domain

```dart
enum PrayerSoundMode { adhan, vibrateOnly, silent }

class AdhanSettings extends Equatable {
  final bool enabled;                 // sakelar induk; false = tidak ada alarm
  final PrayerSoundMode mode;         // berlaku hanya bila enabled
  final Set<PrayerType> activePrayers; // default 5 waktu, terbit tidak pernah
  final bool playFullAdhanInApp;      // adzan penuh saat app terbuka (default true)
}
```

`AdhanSettings.defaults` = `enabled: true, mode: adhan, activePrayers: {5 waktu}, playFullAdhanInApp: true`.

### 4.2 Penyimpanan: lokal perangkat, bukan server

Alasan: jadwal dihitung per perangkat, bunyi notifikasi bergantung aset per perangkat, dan `/api/v1/settings` belum punya field ini.

Tempat: `shared_preferences`, key `adhan_settings_v1`, JSON. Konsekuensi: pengguna dua perangkat mengatur dua kali (diterima untuk MVP).

---

## 5. Arsitektur & Rencana File

Mengikuti AGENTS.md §2 (clean architecture per fitur, BLoC, Injectable, route go_router).

```
lib/features/prayer_time/
├── domain/
│   ├── entities/
│   │   └── adhan_settings.dart                    (baru)
│   ├── services/
│   │   └── prayer_alarm_planner.dart              (baru, PURE DART — wajib unit test)
│   ├── repositories/
│   │   └── adhan_settings_repository.dart         (baru, abstrak)
│   └── usecases/
│       ├── get_adhan_settings_use_case.dart       (baru)
│       ├── save_adhan_settings_use_case.dart      (baru)
│       └── sync_prayer_alarms_use_case.dart       (baru: simpan + jadwalkan ulang)
├── data/
│   ├── models/
│   │   └── adhan_settings_model.dart              (baru, toJson/fromJson)
│   ├── datasources/
│   │   ├── adhan_settings_local_data_source.dart  (SharedPreferences)
│   │   └── prayer_alarm_local_data_source.dart    (bungkus flutter_local_notifications)
│   └── repositories/
│       └── adhan_settings_repository_impl.dart
└── presentation/
    ├── bloc/
    │   ├── adhan_settings_bloc.dart / event / state
    ├── pages/
    │   └── adhan_settings_page.dart               (satu file = satu layar)
    └── widgets/
        ├── adhan_master_switch.dart
        ├── adhan_mode_selector.dart
        └── prayer_alarm_toggles.dart

lib/core/services/audio/
└── adhan_audio_service.dart                       (baru, just_audio; dipakai lintas layar)

assets/audio/adhan/                                (baru: adzan penuh + potongan .caf)
```

Perubahan di luar fitur:

| File | Perubahan |
| --- | --- |
| `lib/core/router/app_router.dart` | `adhanSettingsPath = '/settings/adhan'` + `GoRoute` |
| `lib/features/settings/presentation/pages/settings_page.dart` | Baris "Suara adzan" (ikon `LucideIcons.volume2`), `trailingText` = mode aktif |
| `lib/main.dart` | `tz.initializeTimeZones()` + set zona lokal; panggil `SyncPrayerAlarmsUseCase` saat start |
| `AndroidManifest.xml` | `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, receiver `ScheduledNotificationReceiver` + `ScheduledNotificationBootReceiver` |
| `ios/Runner/Info.plist` | tidak perlu apa pun untuk bunyi notifikasi |
| `pubspec.yaml` | `timezone` jadi dependensi langsung (**perlu izin**, AGENTS.md §8) |

`prayer_alarm_planner.dart` wajib murni Dart: memutuskan jam alarm, id notifikasi, dan pemetaan mode → kanal — bagian paling rawan salah dan paling murah dites.

---

## 6. Penjadwalan

### 6.1 Algoritma

1. Ambil jadwal 12 hari (`PrayerTimeRepository.getPrayerWeekSchedule()` diperluas `days`).
2. Untuk tiap hari × 5 waktu yang `activePrayers` berisi dan belum lewat → buat alarm.
3. Maksimum 60 alarm (12 × 5) — di bawah batas 64 notifikasi tertunda iOS.
4. Batalkan semua alarm dalam blok id fitur, lalu jadwalkan ulang (idempoten).
5. Id deterministik: `7000 + hariKe * 10 + indeksWaktu` → 7000–7119. Tidak bentrok dengan pengingat (1000+) maupun sistem (hashCode).

### 6.2 Kapan dijadwalkan ulang

| Pemicu | Alasan |
| --- | --- |
| App start | alarm bisa hilang setelah update app / pembersihan OS. `AdhanBloc` disediakan dengan `lazy: false` supaya penjadwalan berjalan sejak aplikasi hidup, bukan menunggu layar yang pertama membacanya |
| Pengaturan diubah | mode, waktu aktif, sakelar induk |
| `PrayerTimeBloc` memuat jadwal baru (pergantian hari, lokasi pindah) | jam alarm berubah |
| Setelah tiap waktu sholat lewat | jendela 12 hari tetap terisi |
| Zona waktu berubah (app resume) | `tz` lokal harus ikut; `flutter_timezone` sudah terpasang |
| Reboot | `ScheduledNotificationBootReceiver` (butuh manifest §5) |

Jangan menjadwalkan ulang pada tiap `PrayerTimeTickEvent` (15 detik) — cukup saat batas di atas.

### 6.3 Kanal Android

Bunyi kanal Android **tidak bisa diubah setelah dibuat**, jadi id kanal mengunci mode:

| Mode | Id kanal |
| --- | --- |
| `adhan` | `qurafy_prayer_adhan` |
| `vibrateOnly` | `qurafy_prayer_vibrate` |
| `silent` | `qurafy_prayer_silent` |

Ganti mode = pindah kanal, bukan mengubah kanal lama. Kanal lama dibiarkan (tidak bisa dihapus).

Bunyi Android = **adzan penuh** dari `res/raw` via `RawResourceAndroidNotificationSound`, `Importance.max` + `Category.alarm` agar berbunyi saat terkunci. Batas: bunyi berhenti saat panel ditarik / notifikasi lain masuk — sama seperti Muslim Pro.

iOS: bunyi per notifikasi (`DarwinNotificationDetails(sound: 'adhan_29s.wav')`), dibundel di target Runner, ≤30 dtk. Adzan penuh via ketuk notifikasi (§3.4).

### 6.4 Tepat waktu (Android)

- `exactAllowWhileIdle` = tepat, butuh `SCHEDULE_EXACT_ALARM` (Android 12+, tidak default sejak 14).
- `inexactAllowWhileIdle` = tanpa izin, tapi bisa telat 5–15 menit saat Doze — tidak layak untuk adzan.

Izin exact diminta **saat pengguna menyalakan fitur** di layar Suara adzan
(bukan saat aplikasi dibuka). Selama belum diberikan, alarm memakai `inexactAllowWhileIdle` dengan
jendela sampai **satu jam** — ini penyebab notifikasi terasa tidak muncul saat
perangkat tidur. Layar pengaturan menampilkan baris "Alarm tepat waktu" untuk
meminta ulang.

Catatan: `AndroidScheduleMode.alarmClock` **bukan** jalan keluar. Plugin tetap
memeriksa izin dan melempar `exact_alarms_not_permitted`. Jangan pakai
`USE_EXACT_ALARM` (kebijakan Play).

### 6.5 Isi notifikasi

Judul `Dzuhur 11:40` · Isi `Waktu Dzuhur telah masuk — Jakarta, ID`. Payload `{ prayer, fullAdhan }`. Aksi "Matikan pengingat sholat" (pola `ReminderNotificationPresenter`). Ketuk → Home.

`BaseNotificationPresenter` hanya `show`; penjadwalan dibuat di **data source sendiri** agar jalur push server tidak tersentuh.

### 6.6 Siapa yang mengirim notifikasi & siapa yang memutar audio

| Keadaan | Pengirim | Pemutar audio |
| --- | --- | --- |
| Foreground | App (Timer internal) | App (`just_audio`) |
| Background | **OS** (app menitipkan jadwal via `zonedSchedule`) | **OS** — sekali, ≤30 dtk iOS / sepanjang berkas Android |
| Di-kill | **OS** | **OS** |
| Setelah ditekan | App (sudah hidup) | App (`just_audio`) |

**Backend tidak terlibat sama sekali.** Waktu sholat dihitung lokal; `/api-contract.md` tidak punya endpoint waktu sholat; tidak butuh FCM/APNs/cron; jalan offline. Perubahan pengaturan/lokasi baru berlaku setelah app dibuka dan sync dijalankan. Bunyi yang diputar OS tidak bisa dijeda dari app — berhenti saat notifikasi ditutup.

---

## 7. UI

Layar baru `AdhanSettingsPage` (`/settings/adhan`), pola `NotificationSettingsPage` + `docs/design-system.md`:

1. Sakelar induk "Aktifkan suara waktu sholat".
2. Pemilih mode (tampil bila induk aktif): Adzan · Getar saja · Hening. Aksen `#16A34A` untuk pilihan aktif, tanpa warna baru.
3. Tombol putar contoh (preview 5 detik) untuk satu adzan default.
4. Sakelar 5 waktu.
5. Catatan izin bila notifikasi/alarm exact ditolak: baris "Buka pengaturan sistem" (`NotificationPermissionService.openSystemSettings()`).
6. Baris di `SettingsPage`: "Suara adzan" dengan `trailingText` mode aktif.

Copy sentence case, tanpa tanda seru, tanpa istilah sistem.

---

## 8. Interaksi dengan Fitur Lain

| Fitur | Dampak |
| --- | --- |
| Murottal (`ChapterAudioHandler`) | Adzan in-app menjeda murottal, dilanjutkan setelah adzan selesai |
| Musik app lain (Spotify dst.) | Di-*duck* via `audio_session`, dikembalikan normal setelah adzan |
| Audio ayat / word audio | Sama: jeda sebelum adzan |
| Focus Lock | Notifikasi adzan tetap muncul; tidak memicu kunci aplikasi |
| Jam tenang pengingat (server) | **Tidak berlaku** untuk adzan; bunyi tetap mengikuti DND sistem |
| Widget iOS | Tidak terpengaruh; widget hanya membaca snapshot jadwal |
| Lokasi ditolak (fallback Jakarta) | Alarm mengikuti jadwal fallback + label "Jakarta, ID" |

---

## 9. Kasus Tepi

1. **Zona waktu berubah** — jadwal dihitung ulang, alarm lama dibatalkan; id deterministik cegah duplikat.
2. **Lokasi pindah kota** — cache lokasi 10 menit; alarm ikut jadwal baru setelah reload.
3. **Izin notifikasi dicabut** — alarm terjadwal tapi tak tampil; layar pengaturan menampilkan peringatan.
4. **Izin exact dicabut** — `canScheduleExactNotifications` diperiksa; jatuh ke inexact.
5. **Jam perangkat diubah** — FLN mengikuti jam dinding; reschedule saat resume.
6. **App di-force-stop (Android)** — alarm dibatalkan OS sampai app dibuka lagi (batasan, butuh push server untuk mengakali).
7. **iOS mode senyap** — bunyi notifikasi tidak terdengar; audio in-app tetap terdengar.
8. **Android adzan terpotong** — bunyi berhenti saat panel ditarik / notifikasi lain (perilaku OS).
9. **Dua alarm jam sama** (Ashar + pengingat khatam) — bertumpuk, bukan masalah.
10. **Mode adzan tapi berkas belum ada** — jatuh ke `silent` + catatan, bukan crash.
11. **App dibuka tepat jam adzan** — jangan dobel bunyi: bila foreground, pakai audio in-app dan notifikasi foreground sudah senyap (iOS) / dibatalkan (Android).

---

## 10. Rencana Uji

**Unit (wajib):**

- `prayer_alarm_planner_test.dart`
  - 12 hari × 5 waktu = 60 alarm; terbit tidak pernah masuk.
  - Waktu lewat dibuang; sakelar per waktu mengecualikan alarm.
  - `enabled == false` → daftar kosong.
  - Id unik + stabil untuk input sama (reschedule = tidak duplikat).
  - Pemetaan mode → id kanal + nama berkas bunyi.

- `adhan_settings_model_test.dart` — round-trip JSON; nilai rusak → default (adhan, aktif).
- `adhan_settings_bloc_test.dart` — simpan → sinkron alarm; kegagalan izin → state berpesan + mode tetap tersimpan.

**Widget test:** layar pengaturan (sakelar induk → pemilih mode muncul/hilang, sakelar per waktu, catatan izin).

**Manual:** Android 11/13/14 (izin exact, Doze), iOS 16/18 — tiga keadaan: foreground, background/terkunci, di-kill (swipe); plus sakelar senyap, Focus/DND, jam diset 1 menit sebelum waktu.

Tidak perlu test integrasi server: fitur tidak memanggil API.

---

## 11. Fase & Estimasi

| Fase | Isi | Estimasi |
| --- | --- | --- |
| **1 (MVP)** | Model + penyimpanan lokal, planner + test, penjadwalan 12 hari, kanal Android + bunyi iOS, layar pengaturan, baris di Settings, izin exact, reschedule saat start/midnight | 2–2,5 hari |
| **2** | Adzan penuh in-app + ketuk-notifikasi iOS → putar + jeda murottal + duck musik + tombol hentikan, tombol preview | +0,5–1 hari |
| **3 (opsional)** | Full-screen intent Android (presentasi layar penuh saat adzan) | +1 hari, risiko review Play |

Tidak ada fase "foreground service + native": adzan penuh Android cukup lewat bunyi notifikasi.

---

## 12. Alternatif yang Ditolak

| Alternatif | Alasan |
| --- | --- |
| Push server tiap waktu sholat | Butuh jadwal per pengguna di server, tidak offline, tetap tak bisa bunyi panjang di iOS |
| Rantai notifikasi 30 dtk berurutan di iOS | Ada jeda antar-segmen + mengotori Notification Center |
| Foreground service + native audio (Android) | Tidak perlu: bunyi notifikasi `raw resource` sudah memutar adzan penuh |
| Streaming adzan dari internet | Tidak andal offline + masalah lisensi |
| Menyimpan pengaturan di `/api/v1/settings` | Menambah kontrak BE tanpa manfaat: aset & alarm per perangkat |
| Paket audio baru | `just_audio` + `audio_service` sudah ada |

---

## 13. Dependensi yang Perlu Izin (AGENTS.md §8)

- `timezone` (transitif → langsung) — wajib untuk `zonedSchedule`.
- Aset biner audio adzan — ±1,2 MB (adzan penuh Android) + ±250 KB (potongan iOS).

Tidak ada paket baru lain.

---

## 14. Status Implementasi

Sudah terpasang di repo:

- Domain: `AdhanSettings`, `PrayerAlarm`, `PrayerAlarmPlanner` (murni Dart),
  tiga use case, dua kontrak repository.
- Data: penyimpanan `SharedPreferences`, penjadwal `flutter_local_notifications`
  (3 kanal, fallback senyap bila berkas `raw` hilang), salinan bunyi iOS.
- Presentasi: `AdhanBloc`, layar `/settings/adhan`, banner "Hentikan adzan"
  di Home, baris "Suara adzan" di Pengaturan.
- Aset: rekaman Nasser al-Qatami, Public Domain Mark 1.0; foto Wikimedia Commons CC BY-SA 4.0 (`assets/audio/adhan/README.md`).
- Dependensi langsung baru: `timezone`, `audio_session` (keduanya sudah ada di
  pohon dependensi). Manifest Android: `SCHEDULE_EXACT_ALARM`,
  `RECEIVE_BOOT_COMPLETED`, dua receiver plugin.
- `res/raw/keep.xml` menahan bunyi Android dari resource shrinker.
- `AdhanBloc` memakai `lazy: false`; tanpa itu aplikasi yang dibuka lalu
  ditutup di layar login tidak menjadwalkan alarm sama sekali (saat fitur
  menyala).
- Default `enabled: false`; tidak ada alarm atau dialog izin sebelum pengguna
  menyalakannya.
