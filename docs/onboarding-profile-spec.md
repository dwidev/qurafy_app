# Spec — Onboarding Profil: Target Harian, Gender (Jumat), Tracker Haid

**Status:** usulan, belum dikerjakan. Menunggu review.
**Diminta oleh:** CEO, 14 Des 2026 ("sebelum release").
**Rujukan:** `docs/prd-mvp.md`, `docs/api-contract.md` §settings, `docs/adhan.md`,
`docs/mode-jeda.md`, `docs/habit-reminder.md`, `docs/notifications.md`,
`docs/design-system.md`, `docs/flutter-clean-architecture.md`.

---

## 0. Yang harus diputuskan reviewer

| # | Keputusan | Usulan saya | Kenapa penting |
|---|---|---|---|
| D1 | Target harian memakai satuan apa | **Ayat/hari** (preset 3/5/10/20), disimpan satu angka | Halaman lebih sulit dipetakan ke mushaf yang berbeda-beda; menit paling sulit diverifikasi tanpa timer |
| D2 | Target harian mengalahkan khatam atau kalah | **Khatam menang saat rencana aktif**, target jadi cadangan | Supaya layar tidak menampilkan dua angka target yang berbeda |
| D3 | Gender wajib diisi? | **Boleh dilewati**, tanpa penalti | Memaksa isi data identitas menurunkan konversi onboarding dan terasa menginterogasi |
| D4 | Data haid disimpan di server? | **Tidak di fase pertama** — hanya di perangkat | Data kesehatan paling sensitif di aplikasi ini; sinkronisasi menambah kewajiban consent + deklarasi Data Safety |
| D5 | Saat haid, akses baca Quran | **Pemberitahuan lembut**, bukan blokir | Ini wilayah khilafiyah; aplikasi tidak layak memutuskan untuk user |

---

## 1. Latar

Onboarding hari ini hanya video perkenalan tiga slide
(`lib/features/onboarding/presentation/pages/onboarding_intro_page.dart`,
route `/onboarding/intro`). Setelah selesai, aplikasi tidak tahu apa pun tentang
penggunanya: tidak tahu targetnya, tidak tahu laki-laki atau perempuan.

Tiga hal yang ingin didapat dari satu langkah tambahan:

1. **Target harian.** Hari ini target hanya ada di dalam rencana khatam. User
   yang belum membuat rencana khatam tidak punya angka target sama sekali.
2. **Gender.** Membuka penanganan salat Jumat untuk pria (Dzuhur diganti Jumat).
3. **Tracker haid.** Untuk perempuan: menandai hari haid, sehingga pengingat
   salat berhenti dan rencana khatam tidak dianggap tertinggal.

Ketiganya tidak sama besar. Gender ±1 hari, target ±2 hari, tracker haid
berminggu-minggu. Karena itu dokumen ini membagi pekerjaan ke tiga fase, dan
**fase 3 tidak ikut rilis pertama kecuali diputuskan lain.**

---

## 2. Batas lingkup

| Fase | Isi | Ikut rilis? |
|---|---|---|
| 1 | Langkah onboarding: gender + target harian; kolom backend + endpoint | Ya |
| 2 | Penanganan Jumat untuk pria (label, adzan, pengingat) | Ya |
| 3 | Tracker haid: log siklus, jeda pengingat, catatan baca Quran | Rilis berikut, di balik feature flag |

Di luar lingkup, sengaja:

- Nifas dan istihadhah (fase 3 hanya haid; nifas menyusul).
- Prediksi kesuburan, saran medis, pengingat "telat haid".
- Sinkronisasi data haid ke server (diputuskan ulang setelah fase 3 jalan).
- Kewajiban salat Jumat (musafir/sakit) — aplikasi tidak tahu kondisinya.

---

## 3. Fase 1 — Langkah onboarding

### 3.1 Posisi di alur

```
splash
  └─ (belum pernah) /onboarding/intro   ← video 3 slide, sudah ada
        └─ /onboarding/profile          ← BARU, 2 layar
              └─ permission overlay     ← sudah ada (notifikasi)
                    └─ home
```

Aturan:

- Muncul **sekali**, setelah intro, sebelum izin notifikasi.
- Bisa dilewati seluruhnya (`Lewati` di kanan atas, sama di kedua layar).
- Flag tersimpan lokal (pola `OnboardingIntroCubit` +
  `QurafyPreferenceStore`), bukan backend: kalau user install ulang dan login,
  langkah ini tidak muncul lagi karena data profil sudah ada di server.

### 3.2 Layar 1 — Gender

Judul: **"Biar Qurafy pas dengan ibadahmu"**
Isi: "Kami pakai ini untuk menyesuaikan panduan salat Jumat. Bisa diubah kapan
saja di Pengaturan."

Pilihan (kartu, bukan radio kecil):

| Opsi | Nilai tersimpan |
|---|---|
| Laki-laki | `male` |
| Perempuan | `female` |
| Lebih suka tidak menjawab | `null` |

`null` = perilaku aplikasi sama seperti hari ini (tidak ada penanganan Jumat).
Tidak ada opsi "lainnya": yang dibutuhkan hanya relevansi Jumat dan haid, dan
opsi ketiga itu menjawab keduanya dengan jujur.

### 3.3 Layar 2 — Target harian

Judul: **"Mau baca berapa setiap hari?"**
Isi: "Target kecil yang konsisten lebih baik daripada besar yang putus. Bisa
diubah kapan saja."

Pilihan: `3 ayat`, `5 ayat`, `10 ayat`, `20 ayat`. Default disorot: **5 ayat**.
Tombol utama: **"Mulai"** → simpan → lanjut izin notifikasi.

Kenapa ayat, bukan halaman: satu halaman mushaf tidak sama antar-mushaf dan
tidak sama dengan mode baca per ayat yang jadi default aplikasi
(`reader_mode` default `verse`). Ayat adalah satuan yang sudah dipakai
`user_daily_reading_stats.total_verses_read`.

### 3.4 Penyimpanan & keadaan gagal

1. Pilihan disimpan **lokal dulu**, layar langsung lanjut. Jangan menahan user
   di layar karena jaringan.
2. `PATCH /api/v1/settings` dikirim di belakang. Kalau gagal, disimpan sebagai
   antrean dan dicoba lagi saat aplikasi dibuka berikutnya.
3. Kalau user melewati layar, tidak ada request sama sekali.

### 3.5 Teks

Semua teks baru masuk `app_id.arb` dan `app_en.arb`. Nama kunci mengikuti pola
yang ada (`onboardingProfileGenderTitle`, `onboardingProfileTargetHint`, dst.).
Tidak ada teks Arab.

---

## 4. Fase 1 — Model data & API

### 4.1 Migrasi `0066_add_profile_fields.sql`

```sql
-- +goose Up
ALTER TABLE user_settings
    ADD COLUMN IF NOT EXISTS gender TEXT NULL
        CHECK (gender IN ('male', 'female')),
    ADD COLUMN IF NOT EXISTS daily_target_verses SMALLINT NULL
        CHECK (daily_target_verses BETWEEN 1 AND 6236);

-- +goose Down
ALTER TABLE user_settings
    DROP COLUMN IF EXISTS gender,
    DROP COLUMN IF EXISTS daily_target_verses;
```

`NULL` adalah nilai yang sah dan berarti "belum dijawab", bukan default diam-diam
ke `male`.

### 4.2 Endpoint

`GET /api/v1/settings` dan `PATCH /api/v1/settings` (sudah ada, di
`internal/settings/handler/handler.go`) ditambah dua field:

| Field | Tipe | PATCH | Catatan |
|---|---|---|---|
| `gender` | `"male"` \| `"female"` \| `null` | boleh `null` untuk menghapus | Berlaku pola `mushafTheme` (pointer), tapi **beda**: `null` sah, bukan ditolak |
| `dailyTargetVerses` | integer \| `null` | boleh `null` untuk menghapus | Rentang 1–6236 |

Validasi: nilai di luar rentang atau enum → `400 invalid request`. `GET` pada
user lama mengembalikan `null` untuk keduanya (tidak ada backfill).

### 4.3 Dampak ke app

- `UserSettings` + `UserSettingsModel` + `SettingsRepository` + settings page
  (dua baris baru di bagian profil/ibadah).
- `lib/onboarding/presentation/pages/onboarding_profile_page.dart` (baru) +
  cubit.
- Route baru di `lib/core/router/app_router.dart`.
- Entri di `docs/api-contract.md` §settings.

---

## 5. Fase 1 — Target harian vs khatam

Ini bagian yang paling mudah salah, jadi aturannya ditulis eksplisit.

| Keadaan | Angka yang ditampilkan sebagai target hari ini | Sumber |
|---|---|---|
| Ada rencana khatam aktif | porsi harian rencana | `plan_schedules` (sudah ada) |
| Rencana dijeda (mode jeda) | tetap porsi rencana, ditandai jeda | `plan_pauses` |
| Tidak ada rencana aktif | `daily_target_verses` | `user_settings` |
| Belum pernah mengisi apa pun | tidak menampilkan target | — |

Konsekuensi teknis yang harus disadari reviewer:
`user_daily_reading_stats.is_target_met` hari ini dihitung **hanya** dari jadwal
khatam yang selesai (`migrations/0011_user_reading_analytics.sql`). Kalau target
mandiri ikut menentukan "target tercapai", query itu ikut berubah, dan itu
menyentuh streak, kalender, serta rekap mingguan.

**Usulan saya: jangan diubah di fase 1.** Target mandiri dipakai untuk kartu
"hari ini" di beranda dan teks pengingat harian. `is_target_met` tetap milik
khatam sampai ada keputusan sadar untuk menyatukannya. Ini menghindari
perubahan pada streak yang sudah dipakai fitur lain.

---

## 6. Fase 2 — Jumat

### 6.1 Aturan

Berlaku **hanya** bila `gender = male` **dan** hari Jumat **dan** user tidak
mematikan opsi di Pengaturan.

| Aspek | Perilaku |
|---|---|
| Label di jadwal salat | Slot Dzuhur berubah jadi **"Jumat"**, jam tetap jam Dzuhur setempat |
| Adzan | Satu adzan pada jam itu (bukan dua) |
| Catatan | Baris kecil: "Jumat — adzan lalu khutbah" |
| Pengingat | Satu pengingat, teks memakai "Jumat", bukan "Dzuhur" |
| Pengingat sebelum/sesudah | Tidak ada tambahan |
| Wanita, `null`, atau fitur dimatikan | Tidak ada perubahan apa pun |

Yang **tidak** diklaim aplikasi: bahwa Jumat wajib bagi user ini. Musafir, sakit,
atau uzur lain tidak diketahui aplikasi. Karena itu ini label dan pengingat,
bukan penegakan.

### 6.2 Implementasi

- `PrayerSchedule` (`prayer_time/domain/entities/prayer_schedule.dart`)
  mendapat nama tampilan untuk Dzuhur yang sadar gender + hari.
- `PrayerAlarmPlanner` (`prayer_time/domain/services/prayer_alarm_planner.dart`,
  jendela 12 hari × 5 waktu, id 7000–7199) menerima daftar **hari yang
  dikecualikan** dan status Jumat saat menyusun alarm.
- Rencana alarm disusun ulang saat gender diubah atau opsi Jumat dimatikan.
  Karena jendela hanya 12 hari, perubahan langsung berlaku tanpa menunggu.
- Pengingat dari backend (`docs/notifications.md`) tidak berubah di fase 2.

Pintu **"hari yang dikecualikan"** sengaja dipasang di fase 2, bukan nanti:
tracker haid membutuhkan pintu yang sama untuk mematikan pengingat salat.
Sekali rancang, dua fitur terpakai.

---

## 7. Fase 3 — Tracker haid

### 7.1 Sikap produk terhadap fiqih

Aplikasi **mencatat dan menyesuaikan pengingat**; ia tidak menetapkan hukum.

| Hal | Perilaku |
|---|---|
| Pengingat salat saat haid | Berhenti, otomatis selama haid dinyatakan aktif |
| Pengingat puasa (habit) | Berhenti untuk habit bertanda puasa |
| Rencana khatam | Otomatis dijeda memakai **mode jeda yang sudah ada** (`plan_pauses`), dengan alasan tersendiri |
| Akses baca Quran | Pemberitahuan lembut satu kali, bisa dimatikan di Pengaturan |
| Qada salat/puasa | **Tidak dihitung** aplikasi; hanya catatan tanggal |
| Nifas | Belum; fase berikutnya |

Pemberitahuan lembut, bukan blokir: mayoritas madhhab melarang menyentuh mushaf,
tetapi membaca dari aplikasi tidak sama dengan memegang mushaf, dan sebagian
ulama membolehkannya. Menarik garis itu adalah hak user, bukan hak aplikasi.

### 7.2 Model data (lokal, fase pertama)

Disimpan di perangkat, **tidak** dikirim ke server:

```
HaidCycle {
  startDate: date
  endDate: date?      // null = sedang berjalan
  note: string?       // opsional, tidak wajib
}
```

- Disimpan di `flutter_secure_storage`, bukan `QurafyPreferenceStore`
  (prefs biasa, terbaca di backup perangkat).
- Maksimum 24 siklus disimpan; lebih dari itu yang tertua dibuang.
- Tidak ikut backup/ekspor apa pun. Tidak muncul di layar mana pun selain
  halaman tracker.

### 7.3 Prediksi

- Butuh **minimal 2 siklus** lengkap; sebelum itu tampil "belum bisa diperkirakan".
- Rumus: rata-rata jarak antar-awal siklus, dibatasi 21–40 hari.
- Ditampilkan sebagai rentang (±2 hari), dengan label "perkiraan".
- Tidak ada klaim medis, tidak untuk KB.

### 7.4 UI

| Lokasi | Isi |
|---|---|
| Pengaturan → **Ibadah & privasi** → Tracker haid | Sakelar fitur + pengaturan pemberitahuan baca Quran |
| Halaman tracker | Kalender bulanan, tombol besar **"Haid dimulai"** / **"Haid selesai"**, riwayat singkat |
| Kartu di beranda (opsional, hanya saat aktif) | Satu baris tenang: "Sedang haid — pengingat salat dijeda · ketuk untuk detail" |
| Kunci akses | Opsional: PIN/biometrik sebelum halaman tracker terbuka |

Notifikasi, bila ada, **tanpa kata "haid"** secara default: "Pengingat Qurafy
dijeda sampai kamu menandai selesai". Teks eksplisit hanya bila user memilihnya.

### 7.5 Privasi

- Data haid **tidak** masuk server, log, analytics, atau Crashlytics.
- Tidak dikirim ke notifikasi push (backend tidak pernah tahu).
- Kalau nanti disinkronkan: butuh consent eksplisit, enkripsi kolom, dan
  pembaruan Data Safety Play Console. Itu pekerjaan tersendiri.

---

## 8. Dampak file

### App (`qurafy_app`)

| File | Perubahan |
|---|---|
| `lib/features/onboarding/presentation/pages/onboarding_profile_page.dart` | Baru: dua layar + skip |
| `lib/features/onboarding/presentation/cubit/onboarding_profile_cubit.dart` | Baru: simpan lokal + antre PATCH |
| `lib/core/router/app_router.dart` | Route `/onboarding/profile` |
| `lib/features/settings/**` | Dua field baru + bagian Pengaturan |
| `lib/features/prayer_time/domain/entities/prayer_schedule.dart` | Label Dzuhur/Jumat |
| `lib/features/prayer_time/domain/services/prayer_alarm_planner.dart` | Hari dikecualikan + Jumat |
| `lib/features/prayer_time/**` (data source alarm) | Susun ulang saat gender/opsi berubah |
| `lib/l10n/app_id.arb`, `app_en.arb` | Semua teks baru |
| `lib/features/haid/**` (fase 3) | Baru |

### Backend (`qurafy-services`)

| File | Perubahan |
|---|---|
| `migrations/0066_add_profile_fields.sql` | Baru |
| `internal/settings/entity/entity.go` | Dua field |
| `internal/settings/handler/handler.go` | Validasi + PATCH null |
| `internal/settings/repository/settings_repository.go`, `db/queries/*.sql` | Kolom baru |
| `docs/api-contract.md` | §settings |

---

## 9. Uji

| # | Kasus | Harapan |
|---|---|---|
| 1 | Install baru → intro → profil → pilih pria + 5 ayat | Tersimpan lokal, PATCH terkirim, beranda menampilkan 5 ayat |
| 2 | Sama, tetapi jaringan mati saat PATCH | Tetap lanjut; saat dibuka lagi, PATCH terkirim sekali (tidak dobel) |
| 3 | User melewati kedua layar | Tidak ada request; perilaku app sama seperti sekarang |
| 4 | Putar hari perangkat ke Jumat, user pria | Slot Dzuhur jadi "Jumat"; satu pengingat, teks "Jumat" |
| 5 | Sama, user perempuan atau `null` | Tidak ada perubahan |
| 6 | Ubah gender pria → perempuan saat pengingat aktif | Alarm disusun ulang; Jumat hilang ≤ beberapa detik |
| 7 | User lama (settings tanpa field baru) | `GET` mengembalikan `null`, app tidak crash |
| 8 | `PATCH` `gender: "x"` | `400`, nilai lama tidak berubah |
| 9 | Fase 3: tandai haid mulai | Pengingat salat berhenti; khatam dijeda; baca Quran menampilkan pemberitahuan lembut |
| 10 | Fase 3: tandai selesai | Pengingat salat kembali; jeda khatam diakhiri |
| 11 | Fase 3: hapus data haid dari perangkat | Tidak ada sisa di server, log, maupun analytics |

---

## 10. Urutan pengerjaan & rilis

1. Migrasi + endpoint (+ tes backend) — backend PR.
2. Onboarding dua layar + pengaturan (+ l10n) — app PR.
3. Jumat di planner — app PR.
4. **Build rilis** dengan fase 1 + 2.
5. Fase 3 (haid) di balik `FeatureFlags`, rilis setelah fase 1 stabil minimal
   satu minggu.

Alasan urutan ini: fase 1 dan 2 hanya menambah kolom dan perilaku tampilan.
Fase 3 mengubah perilaku pengingat yang sudah dipakai banyak user, jadi butuh
satu putaran rilis sebagai pembanding kalau ada keluhan.

---

## 11. Risiko yang harus diterima

| Risiko | Mitigasi |
|---|---|
| Target mandiri dan target khatam tampil berbeda | Aturan prioritas §5; beranda hanya menampilkan satu |
| Gender dipakai untuk hal lain tanpa keputusan | Field ini hanya dibaca planner Jumat + tracker haid |
| Label Jumat dianggap fatwa | Teks "adzan lalu khutbah" saja, tanpa klaim kewajiban |
| Data haid bocor lewat backup perangkat | `flutter_secure_storage`, tanpa ekspor |
| Fase 3 menunda rilis | Fase 3 dipisah, di balik feature flag |
| Khilafiyah soal baca Quran saat haid | Pemberitahuan lembut + bisa dimatikan |
