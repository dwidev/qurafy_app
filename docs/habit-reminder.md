# Habit Reminder — Alarm Lokal Harian

**Status:** Desain disetujui. Tahap 1 (UI + penyimpanan lokal sementara) sudah
diimplementasikan; penjadwalan notifikasi dan sinkronisasi ke backend belum aktif.
**Sumber kontrak:** `docs/api-contract.md` §12 (Habit Tracker).
**Arsitektur acuan:** `AGENTS.md` §2, `docs/flutter-clean-architecture.md`, `docs/design-system.md`.
**Pola rujukan penjadwalan lokal:** `features/prayer_time/data/datasources/prayer_alarm_local_data_source.dart`.

---

## 1. Keputusan yang sudah pasti

| Topik | Keputusan |
| --- | --- |
| Sifat pengingat | **Harian berulang** pada satu jam tetap (wall-clock perangkat). |
| Penyimpanan | **Backend + lokal.** Backend menyimpan konfigurasi; perangkat menjadwalkan alarm. |
| Suara | **Suara notifikasi sistem**, channel importance tinggi. Bukan adzan, bukan full-screen alarm. |
| Pengaturan | Saat **membuat habit** dan saat **mengubah lewat form edit** item habit. |
| Habit sudah selesai | **Lewati hari itu.** Alarm hari ini dibatalkan, alarm dimulai lagi besok. |
| Habit sholat | **Dikecualikan.** Checklist sholat sudah punya alarm adzan sendiri. |
| Habit turunan tilawah | **Dikecualikan** dari perubahan reminder (read-only, sama seperti field lain). |

---

## 2. Perilaku produk

1. Di form **Habit Baru**, ada kartu **Pengingat** berisi sakelar dan pemilih jam.
   - Sakelar mati: tidak ada alarm.
   - Sakelar hidup: jam wajib dipilih (default `05:00`).
   - Memilih jam memakai `QfInlineTimePicker` yang sudah ada. Tidak ada komponen visual baru.
2. Habit yang sudah dibuat bisa diubah lewat **form edit**: ketuk isi baris habit,
   bukan tombol centang/stepper. Form edit memakai halaman yang sama dengan form
   buat, tanpa kartu template. `category` dan `mode` ditampilkan read-only karena
   `PATCH /habits/:id` menolaknya; field lain bisa diubah.
3. Seksi **Jadwal & penempatan** di form hanya berisi pilihan cepat konteks
   (`Setelah Subuh`, `Pagi`, dst.) dan bersifat opsional. Pemilih jam kustom di
   seksi itu dihapus; satu-satunya jam yang mengatur notifikasi ada di kartu
   **Pengingat**.
4. Baris habit menampilkan jam pengingat di baris metadata, mis. `05:00 · 12 hari`.
   Ikon lonceng kecil hanya muncul bila pengingat aktif.
5. Saat habit ditandai selesai hari ini, alarm hari itu dibatalkan dan alarm
   dijadwalkan ulang mulai besok.
6. Jika habit dibatalkan selesai **sebelum** jam pengingat hari ini, alarm hari ini
   dipasang lagi. Jika jamnya sudah lewat, alarm dimulai besok.
7. Mengetuk notifikasi membuka `/habits`.
8. Tidak ada gating Free/Pro. Fitur ini gratis seperti seluruh Habit Tracker.

---

## 3. Aturan domain

1. **Waktu alarm adalah wall-clock `HH:mm`, bukan timestamp.**
   Backend tidak menyimpan zona waktu alarm. Perangkat memakai zona lokal saat
   menjadwalkan (`tz.local`). Perjalanan lintas zona waktu membuat alarm berbunyi
   pada jam lokal yang sama.
2. **`scheduleLabel` bukan sumber jam.** Label seperti `Setelah Subuh` atau `Pagi`
   tidak boleh di-parse menjadi waktu. Hanya field `reminderTime` yang dipakai.
3. **Satu habit = satu alarm.** Tidak ada beberapa alarm, snooze, atau pengulangan
   per hari.
4. **Alarm hanya untuk habit non-sholat.** Item dari `prayers[]` tidak pernah
   dijadwalkan oleh fitur ini.
5. **Status selesai tetap milik server.** Keputusan “lewati hari ini” memakai
   `doneToday` dari response API, bukan hitungan lokal. Kalau API gagal, alarm
   tidak diubah.
6. **Perubahan reminder disimpan ke server dulu**, baru dijadwalkan lokal. Kalau
   PATCH gagal, jadwal lokal tidak berubah.
7. **Hapus/arsip/logout wajib membatalkan alarm.** Tidak boleh ada notifikasi
   yatim yang menyebut habit yang sudah tidak ada.

---

## 4. Perubahan Backend

> Semua perubahan bersifat **aditif**. Aplikasi versi lama mengabaikan field baru
> dan tidak boleh menghapus nilainya saat PATCH.

### 4.1 Skema database

```sql
ALTER TABLE habits
    ADD COLUMN reminder_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN reminder_time    TIME NULL;

ALTER TABLE habits
    ADD CONSTRAINT habits_reminder_time_valid
    CHECK (reminder_time IS NULL OR reminder_time >= TIME '00:00');

ALTER TABLE habits
    ADD CONSTRAINT habits_reminder_enabled_needs_time
    CHECK (NOT reminder_enabled OR reminder_time IS NOT NULL);
```

Catatan:

- `reminder_time` disimpan sebagai `TIME` tanpa zona waktu.
- `reminder_enabled = false` boleh tetap menyimpan `reminder_time` agar pengguna
  tidak kehilangan jam saat mematikan lalu menyalakan lagi.
- `reminder_enabled = true` tanpa `reminder_time` ditolak database dan API.

### 4.2 Field baru pada objek `Habit`

Tambahkan ke domain `Habit` di §12:

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `reminderEnabled` | bool | `true` bila alarm harian aktif. Default `false`. |
| `reminderTime` | string \| null | Jam lokal `HH:mm` (24 jam). `null` bila belum pernah diatur. Tetap terisi walau `reminderEnabled=false`. |

Field ini **selalu ada** di setiap response habit: `GET §12.1`, `POST §12.2`,
`PATCH §12.3`, dan `GET §12.5` tidak berubah bentuk. `entries[]` tidak terpengaruh.

Contoh elemen `habits[]`:

```json
{
  "id": "6d1a9c2e-1111-4a2b-8c3d-000000000001",
  "title": "Tilawah Al-Qur'an",
  "iconKey": "bookOpen",
  "category": "quran",
  "mode": "increment",
  "scheduleLabel": "Setelah Subuh",
  "target": 5,
  "targetUnit": "halaman",
  "isPinned": true,
  "source": "manual",
  "status": "active",
  "streak": 12,
  "doneToday": false,
  "reminderEnabled": true,
  "reminderTime": "05:00",
  "entries": []
}
```

### 4.3 `POST /api/v1/habits`

Tambahkan dua field opsional ke request body:

```json
{
  "requestId": "f3b2c1a0-1111-2222-3333-444455556666",
  "title": "Tadabbur 1 ayat",
  "iconKey": "book",
  "category": "quran",
  "mode": "done",
  "scheduleLabel": "Setelah Maghrib",
  "target": null,
  "targetUnit": "",
  "isPinned": false,
  "source": "manual",
  "reminderEnabled": true,
  "reminderTime": "05:00"
}
```

Validasi:

- `reminderEnabled` opsional, default `false`.
- `reminderTime` opsional, default `null`.
- Format `reminderTime` wajib `HH:mm` 24 jam, `00:00`–`23:59`.
- `reminderEnabled = true` mewajibkan `reminderTime` terisi. Pelanggaran →
  `400 INVALID_REQUEST`.
- `source = "derived_tilawah"` tidak boleh mengirim `reminderEnabled = true`.
  Pelanggaran → `422 HABIT_DERIVED_READ_ONLY`.
- Field baru tidak memengaruhi pengecekan duplikat judul.

### 4.4 `PATCH /api/v1/habits/:id`

Tambahkan dua field opsional. Semantik **partial update**:

| Body | Efek |
| --- | --- |
| field tidak dikirim | Tidak berubah. |
| `reminderEnabled: false` | Alarm dimatikan; `reminderTime` dipertahankan. |
| `reminderEnabled: true` dengan `reminderTime` terkirim | Alarm dinyalakan dengan jam itu. |
| `reminderEnabled: true` tanpa `reminderTime`, tapi server sudah punya jam | Alarm dinyalakan dengan jam lama. |
| `reminderEnabled: true` tanpa jam lama | `400 INVALID_REQUEST`. |
| `reminderTime: "HH:mm"` saja | Jam diubah; status enabled tidak berubah. |
| `reminderTime: null` | Jam dihapus **dan** `reminderEnabled` otomatis `false`. |

Implementasi Go wajib membedakan **field tidak ada** dan **field bernilai null**.
Gunakan pointer + pengecekan keberadaan key (mis. `map[string]json.RawMessage`
atau `*string` dengan flag presence), bukan zero value. Partial update tidak boleh
menimpa `reminder_enabled`/`reminder_time` saat field tidak dikirim.

Contoh body:

```json
{
  "reminderEnabled": true,
  "reminderTime": "04:30"
}
```

Aturan tambahan:

- `source = "derived_tilawah"`: setiap percobaan mengubah salah satu field
  reminder → `422 HABIT_DERIVED_READ_ONLY`.
- Mengarsipkan habit tidak menghapus konfigurasi reminder di server. Aplikasi
  wajib membatalkan alarm lokal saat menerima status `archived`.
- PATCH `isPinned`/`status` dari aplikasi lama tidak boleh menyentuh field reminder.

### 4.5 Error tambahan

| HTTP | Code | Kapan |
| --- | --- | --- |
| `400` | `INVALID_REQUEST` | Format jam salah, atau `reminderEnabled=true` tanpa jam yang tersedia. |
| `422` | `HABIT_DERIVED_READ_ONLY` | Habit `derived_tilawah` mencoba mengubah reminder. |

Tidak ada kode error baru. Tidak ada endpoint baru. Tidak ada perubahan pada
`GET /api/v1/habits/:id/entries`.

### 4.6 Yang **tidak** dilakukan backend

- Backend **tidak** mengirim push notifikasi untuk reminder ini. Alarm dijadwalkan
  lokal oleh perangkat, sehingga tetap berbunyi tanpa jaringan.
- Backend **tidak** menyimpan status “sudah dibatalkan hari ini”. Itu state lokal
  yang dihitung ulang setiap sinkronisasi dari `doneToday`.
- Backend **tidak** menyimpan zona waktu alarm. Zona waktu mengikuti perangkat.
- Backend **tidak** menambahkan kolom untuk hari-dalam-minggu, snooze, atau
  beberapa alarm per habit.

---

## 5. Implementasi Flutter

### 5.1 Domain

- `features/habit_tracker/domain/entities/habit.dart`
  - Tambah `HabitReminderTime? reminderTime` dan `bool reminderEnabled`.
  - `HabitReminderTime` adalah value object `hour`/`minute` dengan `parse`,
    `format`, dan validasi rentang. Jangan simpan sebagai `DateTime` karena tidak
    ada tanggal.
  - Perbarui `copyWith` dan `props`.
- `features/habit_tracker/domain/repositories/habit_reminder_scheduler.dart`
  - Interface: `schedule(Habit habit, {required DateTime now})`,
    `cancel(String habitId)`, `sync(List<Habit> habits, {required DateTime now})`,
    `cancelAll()`.
- `features/habit_tracker/domain/usecases/set_habit_reminder_use_case.dart`
  - PATCH ke repository → bila sukses, panggil scheduler → kembalikan `Habit`.
- `features/habit_tracker/domain/usecases/sync_habit_reminders_use_case.dart`
  - Dipanggil setelah daftar habit berhasil dimuat.
- Logika “jam berikutnya” dan “lewati hari ini” adalah fungsi murni di domain dan
  **wajib punya unit test**.

### 5.2 Data

- `habit_model.dart`: parse `reminderEnabled`/`reminderTime` apa adanya sesuai
  kontrak. `reminderTime` tidak valid → `null` + `reminderEnabled=false`, bukan
  menebak format lain.
- `habit_reminder_local_data_source.dart`: penyimpanan sementara per perangkat
  selama backend belum menyediakan field reminder. Ditandai `shortcut:` di kode.
  Ganti dengan `PATCH /api/v1/habits/:id` lalu hapus kelas ini.
- `update_habit_request_model.dart`: tambah `bool? reminderEnabled`,
  `String? reminderTime`, dan flag presence untuk membedakan “tidak dikirim” dan
  “null”.
- `habit_remote_data_source.dart`: method `setHabitReminder`.
- `habit_reminder_local_data_source.dart`: implementasi scheduler.
  - Gunakan `BaseNotificationPresenter.sharedPlugin`.
  - Channel Android: id `qurafy_habit_alarm`, nama `Pengingat habit`, importance
    `max`, priority `high`, `category: alarm`, `playSound: true`, `enableVibration: true`.
    Suara memakai default sistem (tanpa `RawResourceAndroidNotificationSound`).
  - iOS: `DarwinNotificationDetails(presentSound: true)` dengan suara default.
  - `zonedSchedule` + `matchDateTimeComponents: DateTimeComponents.time`.
  - Mode exact: `exactAllowWhileIdle` bila diizinkan; jika tidak,
    `inexactAllowWhileIdle`. Jangan menggandakan logika izin — ekstrak helper dari
    `PrayerAlarmLocalDataSource` agar satu sumber.
  - ID notifikasi: range `7200–8199`. Simpan pemetaan `habitId → id` di
    `SharedPreferences` agar stabil dan tidak bertabrakan dengan alarm sholat
    (`7000–7199`). Saat slot habis, lewati dan catat log.
  - `sync`: batalkan seluruh range, lalu jadwalkan ulang habit yang memenuhi
    syarat. Ini juga memperbaiki jadwal setelah reboot/reinstall/perubahan zona.
  - Payload: `{"type":"habit_reminder","habitId":"<id>"}`.
- `habit_repository_impl.dart`: teruskan PATCH dan siarkan `onHabitUpdated` agar
  Home dan layar lain ikut segar.

### 5.3 Presentation

- `habit_form_page.dart`: satu halaman untuk buat dan ubah.
  - `initial == null`: kartu template tampil, kategori/penanda bisa dipilih.
  - `initial != null`: template disembunyikan; kategori/penanda read-only; field
    lain (nama, target, jadwal, pin, pengingat) bisa diubah.
  - Tombol simpan edit mengirim `UpdateHabitEvent` → `PATCH /habits/:id`.
- `habit_check_tile.dart`: tampilkan jam + ikon lonceng di metadata bila aktif.
  Ketuk isi baris membuka form edit; tombol centang/stepper tetap aksi langsung.
- `habit_tracker_bloc.dart`:
  - Event `UpdateHabitEvent`.
  - Setelah `LoadHabitsEvent` sukses → `SyncHabitRemindersUseCase`.
  - Setelah `CreateHabitEvent`, `SetHabitEntryEvent`, `DeleteHabitEvent`,
    `SetHabitPinEvent` (arsip) → scheduler menyesuaikan.
- Root aplikasi:
  - Respons notifikasi `habit_reminder` → `context.go('/habits')`.
  - Tangani cold start lewat `getNotificationAppLaunchDetails` atau mekanisme
    payload peluncuran yang sudah dipakai alarm sholat.
  - Saat logout → `cancelAll()`.
- Izin notifikasi ditolak:
  - Jangan gagal menyimpan ke server.
  - Tampilkan satu baris bantuan + tombol “Buka pengaturan” memakai
    `NotificationPermissionService.openSystemSettings`.
  - Jangan menyalakan sakelar seolah alarm akan datang.

### 5.4 Urutan menjadwalkan

Untuk habit dengan `reminderEnabled=true` dan `reminderTime` terisi:

1. Hitung kemunculan berikutnya.
2. Jika habit **sudah selesai hari ini** dan jam hari ini belum lewat, mulai dari
   besok.
3. Jika habit **belum selesai** dan jam hari ini masih di depan, mulai hari ini.
4. Jika jam hari ini sudah lewat, mulai besok.
5. Jadwalkan satu notifikasi berulang harian dari titik itu.

Saat habit ditandai selesai:

1. Tunggu response API sukses.
2. Batalkan alarm habit itu.
3. Jadwalkan ulang mulai besok (atau hari ini bila entri dibatalkan dan jamnya
   belum lewat).

---

## 6. Edge case

| Kasus | Perilaku |
| --- | --- |
| Izin notifikasi ditolak | Konfigurasi tetap tersimpan; UI memberi jalan ke pengaturan sistem. |
| Izin exact alarm ditolak | Alarm tetap jalan dengan mode inexact. |
| Reboot perangkat | Receiver plugin menjadwalkan ulang; `sync` saat app dibuka menjadi jaring pengaman. |
| Ganti zona waktu | Alarm berbunyi pada jam lokal baru; `sync` saat app dibuka. |
| Habit dihapus | Alarm dibatalkan segera setelah API sukses. |
| Habit diarsipkan | Alarm dibatalkan; konfigurasi tetap di server. |
| Logout | Semua alarm habit dibatalkan. |
| Reinstall | Konfigurasi dipulihkan dari server saat login; alarm dijadwalkan ulang. |
| Dua perangkat | Keduanya menjadwalkan alarm sendiri dari konfigurasi server yang sama. |
| iOS silent switch / DND | Suara tidak berbunyi; ini batasan OS untuk notifikasi biasa, bukan bug. |
| Habit selesai saat app tertutup | Tidak relevan: status selesai hanya berubah lewat app. |
| `reminderTime` rusak dari server | Anggap tidak ada alarm; jangan crash. |
| Jam 23:59 | Dukungan penuh; jangan clamp ke 23:00. |
| Jumlah habit > 1000 | Slot ID habis; alarm habit baru dilewati dan dicatat. Muat ulang saat slot tersedia. |

---

## 7. Test

### Unit (wajib)

- Parse/format `HH:mm`, termasuk `00:00` dan `23:59`.
- Hitung jadwal berikutnya: hari ini belum lewat, hari ini sudah lewat, habit
  selesai hari ini, habit selesai lalu dibatalkan.
- Mapping ID stabil dan tidak menabrak range alarm sholat.
- Sync membatalkan alarm habit yang hilang/arsip dan menjadwalkan yang aktif.
- Request model membedakan field tidak dikirim vs `null`.

### Widget

- Sakelar pengingat mati menyembunyikan/menonaktifkan pemilih jam.
- Simpan form edit mengirim `UpdateHabitEvent` dengan field yang berubah.
- Form edit menampilkan nilai yang tersimpan dan mengirim perubahan.
- Baris habit menampilkan jam hanya saat pengingat aktif.

### Manual

- Android 13/14: izin notifikasi, izin exact alarm, reboot, mode hemat daya.
- iOS: izin notifikasi, silent switch, notifikasi saat app terminated.
- Perangkat dengan dua akun: logout tidak menyisakan alarm akun lama.
- Ubah zona waktu perangkat lalu buka app.

### Backend

- Migrasi aman untuk baris lama (`reminder_enabled=false`, `reminder_time=null`).
- POST/PATCH reminder valid dan tidak valid.
- PATCH parsial tidak menghapus reminder saat hanya mengirim `isPinned`.
- PATCH `reminderTime: null` mematikan enabled.
- `derived_tilawah` ditolak.
- Response GET/POST/PATCH selalu memuat kedua field.
- Kontrak lama (klien tanpa field baru) tetap kompatibel.

---

## 8. Urutan rilis

1. **Backend dulu:** migrasi + field response + validasi POST/PATCH. Deploy.
2. **Kontrak:** `docs/api-contract.md` §12 sudah diperbarui di commit yang sama.
3. **Flutter:** model/parser → repository/usecase → scheduler → BLoC → form edit.
4. **Uji manual** di Android dan iOS sebelum rilis.

Aplikasi lama tetap aman karena field baru aditif dan PATCH parsial.

---

## 9. Di luar cakupan

- Pengingat untuk checklist sholat (sudah ada adzan).
- Pengingat sekali di tanggal tertentu.
- Pilihan hari dalam seminggu.
- Snooze, multiple alarm, atau nada khusus Qurafy.
- Push notification dari server untuk reminder ini.
- Analitik “alarm dibuka” atau “alarm dilewati”.
