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
| D1 | Target harian memakai satuan apa | **Menit/hari** (preset 10/20/30/45), disimpan satu angka | Garis putus-putus di Analitik ada di sumbu **durasi**; satuan lain butuh konversi dan akan tampil sebagai angka karangan |
| D2 | Target harian mengalahkan khatam atau kalah | **Khatam menang saat rencana aktif**, target jadi cadangan | Supaya layar tidak menampilkan dua angka target yang berbeda |
| D3 | Gender wajib diisi? | **Boleh dilewati**, tanpa penalti | Memaksa isi data identitas menurunkan konversi onboarding dan terasa menginterogasi |
| D4 | Data haid disimpan di server? | **Tidak.** Server hanya menerima rentang tanggal yang dikecualikan, tanpa label haid (§7.6) | Data kesehatan paling sensitif di aplikasi ini; server cukup tahu "hari libur", tidak perlu tahu siklusnya |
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

Judul: **"Mau baca berapa menit setiap hari?"**
Isi: "Garis target di Analitik dan pengingat harian mengikuti angka ini. Bisa
diubah kapan saja."

Pilihan: `10 menit`, `20 menit`, `30 menit`, `45 menit`, plus **"Atur sendiri"**
(rentang 5–240 menit). Default disorot: **20 menit** — angka yang hari ini sudah
dipakai sebagai konstanta, jadi perilaku awal tidak berubah.
Tombol utama: **"Mulai"** → simpan → lanjut izin notifikasi.

Kenapa menit, bukan ayat atau halaman:

1. Garis target di halaman Analitik
   (`lib/features/analytics/presentation/widgets/reading_bar_chart.dart`,
   parameter `targetMinutes`) digambar pada sumbu **durasi**. Target harus satu
   satuan dengan sumbunya; satuan lain hanya bisa ditempatkan lewat konversi
   kecepatan baca yang cuma tebakan.
2. Kontrak backend sudah mendefinisikannya begitu:
   `docs/analytics/analytics-v2.md` §4.A.3 (`durationMinutes >= dailyTargetMinutes`).
3. Angka ini sudah dikonsumsi tiga tempat: grafik mingguan, kartu rincian harian,
   dan hitungan "hari capai target". Nol tempat memakai ayat.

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
    ADD COLUMN IF NOT EXISTS daily_target_minutes SMALLINT NULL
        CHECK (daily_target_minutes BETWEEN 5 AND 240);

-- +goose Down
ALTER TABLE user_settings
    DROP COLUMN IF EXISTS gender,
    DROP COLUMN IF EXISTS daily_target_minutes;
```

`NULL` adalah nilai yang sah dan berarti "belum dijawab", bukan default diam-diam
ke `male`.

### 4.2 Endpoint

`GET /api/v1/settings` dan `PATCH /api/v1/settings` (sudah ada, di
`internal/settings/handler/handler.go`) ditambah dua field:

| Field | Tipe | PATCH | Catatan |
|---|---|---|---|
| `gender` | `"male"` \| `"female"` \| `null` | boleh `null` untuk menghapus | Berlaku pola `mushafTheme` (pointer), tapi **beda**: `null` sah, bukan ditolak |
| `dailyTargetMinutes` | integer \| `null` | boleh `null` untuk menghapus | Rentang 5–240 |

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

## 5. Fase 1 — Target harian dan garis di Analitik

### 5.1 Kondisi sekarang

`DailyTargetMinutes: 20` adalah **konstanta** di
`internal/analytics/usecase/analytics.go:535`. Bukan dari khatam, bukan dari
user. Artinya garis putus-putus yang terlihat sekarang menggambar angka yang
sama untuk semua orang, selamanya.

Target ini **tidak bertabrakan dengan khatam**: khatam menghitung halaman,
garis Analitik menghitung menit. Dua angka ini hidup di satuan berbeda dan
memang dipakai di layar berbeda, jadi tidak perlu aturan prioritas.

### 5.2 Perubahan

1. Konstanta diganti nilai user: `dailyTargetMinutes` diambil dari
   `user_settings.daily_target_minutes`; kalau `NULL`, pakai 20 (perilaku hari
   ini). Semua konsumen ikut otomatis: `weekly.dailyTargetMinutes`, grafik
   mingguan, kartu rincian harian, dan hitungan "hari capai target".
2. Halaman Pengaturan mendapat satu baris **Target harian** dengan pemilih menit
   yang sama dengan onboarding, supaya bisa diubah tanpa membuat ulang akun.
3. Target yang tampil di beranda ("hari ini") memakai angka yang sama.

### 5.3 Satu ketidaksesuaian yang ikut diperbaiki

Kontrak bilang: `isTargetMet` benar bila
`durationMinutes >= dailyTargetMinutes` **atau** ada sesi tilawah yang
diselesaikan hari itu (`docs/analytics/analytics-v2.md` §4.A.3).

Yang diimplementasikan hanya bagian kedua: `user_daily_reading_stats.is_target_met`
diisi dari jadwal khatam yang selesai
(`migrations/0011_user_reading_analytics.sql`). Jadi hari ini grafiknya
menggambar garis 20 menit, tetapi "hari capai target" menghitung jadwal khatam —
dua hal berbeda dalam satu kartu.

**Perbaikan di fase 1, dibatasi di satu tempat:** di
`computeWeeklyOverview` (`internal/analytics/usecase/analytics.go`), `IsTargetMet`
tiap batang dihitung dari `personalSeconds >= targetMinutes*60` **atau**
`seg.personal.IsTargetMet`. Perhitungannya di memori, keduanya sudah tersedia di
fungsi itu; kolom `user_daily_reading_stats.is_target_met` dan turunannya
(Streak, kalender Journey, rekap mingguan) **tidak diubah**.

Konsekuensi yang harus diterima: kalender Journey bisa menandai sebuah hari
"tuntas menurut khatam" sementara Analitik menandainya "belum capai target
menit". Itu memang dua pertanyaan berbeda; menyatukannya berarti mengubah
riwayat yang sudah tersimpan dan itu pekerjaan tersendiri, bukan bagian fase 1.

### 5.4 Alur dari layar ke garis

```
[Onboarding / Pengaturan] user memilih 45 menit
        │ PATCH /api/v1/settings { "dailyTargetMinutes": 45 }
        ▼
user_settings.daily_target_minutes = 45
        │ buang cache analytics milik user ini  ← wajib, lihat di bawah
        ▼
GET /api/v1/analytics
        ├─ baca target user (satu query, sekali per request)
        ├─ bars[i].isTargetMet = menit personal ≥ target  ATAU  jadwal khatam selesai
        └─ weekly.dailyTargetMinutes = target
        ▼
App: reading_bar_chart(targetMinutes) → garis putus-putus
     deret "hari capai target" · kartu rincian harian · beranda
```

Tiga hal mekanis yang menentukan berhasil atau tidak:

1. **Cache.** Respons analitik disimpan per user dengan TTL 1 jam
   (`analyticsCachePrefix`), dan selama ini hanya domain khatam yang membuangnya
   (`internal/adapter/analytics.go` → `AnalyticsCacheInvalidator`). `PATCH
   /settings` harus memicu pembuangan yang sama. Tanpa itu, user mengubah target
   dan garis tidak bergerak sampai satu jam — terlihat seperti bug.
2. **Fallback `NULL` di usecase, bukan di query.** User lama tidak perlu
   backfill: kalau kolom kosong, target = 20. Kalau fallback ditulis di SQL,
   setiap query baru harus mengingatnya.
3. **Analitik adalah fitur Pro** (`ErrAnalyticsProRequired`). Artinya garis
   target hanya terlihat oleh pengguna Pro. Targetnya sendiri tetap tersimpan
   untuk semua orang dan tetap dipakai pengingat harian, tetapi pengguna Free
   tidak melihat hasilnya di mana pun sampai berlangganan. Kalau target harus
   terlihat oleh Free, permukaan termurah adalah satu baris di beranda
   ("18 dari 20 menit hari ini") — itu pekerjaan tambahan, bukan bagian dari
   penggantian konstanta.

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

- Data siklus (panjang siklus, lama haid, riwayat) **tidak** masuk server, log,
  analytics, atau Crashlytics.
- Yang dikirim ke server hanya **rentang tanggal yang dikecualikan** — tanpa
  alasan, tanpa label haid. Lihat §7.6.
- Tidak dikirim ke notifikasi push.
- Kalau nanti siklus disinkronkan: butuh consent eksplisit, enkripsi kolom, dan
  pembaruan Data Safety Play Console. Itu pekerjaan tersendiri.

### 7.6 Hari dikecualikan — mekanisme yang dipilih

**Keputusan pemilik produk, 14 Des 2026:** haid **tidak** memakai mode jeda.
Mekanismenya terpisah: hari dikecualikan, dan tanggal target ikut bergeser.

#### Kenapa bukan mode jeda

| | Mode jeda (`plan_pauses`) | Hari dikecualikan |
|---|---|---|
| Batas paket | Gratis 3 hari / 2 kali; Pro 30 hari / 6 kali (`BR-PAUSE-5`) | Tidak memakai batas paket |
| Sebab | User memilih berhenti | Keadaan yang datang sendiri |
| Efek ke target | Target bergeser | Target bergeser |
| Kesan | Fitur, ada kuotanya | Hak dasar, tidak boleh dikuotakan |

Haid 5–7 hari, datang tiap bulan. Kalau memakai jeda, perempuan pengguna Gratis
tidak bisa memakainya sama sekali — aturan yang dibuat untuk mencegah
penyalahgunaan jeda, bukan untuk menagih ibadah orang.

#### Bentuk data

```sql
-- +goose Up
CREATE TABLE IF NOT EXISTS plan_excluded_days (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID NOT NULL REFERENCES khatam_plans(id) ON DELETE CASCADE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT ck_plan_excluded_range CHECK (end_date >= start_date),
    CONSTRAINT ck_plan_excluded_length CHECK (end_date - start_date <= 13)
);

CREATE INDEX IF NOT EXISTS idx_plan_excluded_plan_id
    ON plan_excluded_days(plan_id, start_date);
```

Tidak ada kolom `reason`. Server tidak perlu tahu ini haid, dan tidak boleh.

#### Aturan

1. **Tidak dihitung tertinggal.** Hari di dalam rentang berstatus `excluded`,
   bukan `missed`.
2. **Target bergeser sejumlah hari yang dikecualikan**, dihitung ulang dari
   jadwal yang tersisa. Rumusnya sama dengan mode jeda (`shift_days`), supaya
   dua mekanisme ini tidak punya aritmetika berbeda.
3. **Rentetan dibekukan**, sama seperti `BR-PAUSE-7`. Sepekan haid tidak boleh
   memutus rentetan yang sudah setahun.
4. **Membaca tetap boleh** dan tetap mencatat progres; bacaan itu menggeser
   posisi lanjutan seperti `BR-PAUSE-8`.
5. **Boleh mundur maksimal 7 hari.** User sering baru menandai di hari kedua
   atau ketiga. Hari yang sudah terlewat berubah dari `missed` menjadi
   `excluded`, dan target ikut bergeser. Ini **berbeda** dari `BR-PAUSE-9`
   yang bilang jadwal lampau tidak berubah — bedanya disengaja, karena di sini
   hari itu memang tidak seharusnya ditagih.
6. **Tidak menumpuk.** Rentang baru tidak boleh beririsan dengan rentang lain
   pada rencana yang sama; kalau beririsan, gabungkan.
7. **Tidak berlaku surut untuk jadwal yang sudah selesai.** Hari yang sudah
   dibaca dan ditandai selesai tidak dibatalkan.

#### API

| Endpoint | Isi |
|---|---|
| `POST /api/v1/plans/{planId}/excluded-days` | `{ "startDate": "2026-12-12", "endDate": "2026-12-18" }` |
| `DELETE /api/v1/plans/{planId}/excluded-days/{id}` | Batalkan pengecualian |

`GET` rencana yang sudah ada (`overview`, `active`) menambah dua field:
`excludedDays` (jumlah hari) dan `excludedRanges[]` agar aplikasi bisa
menampilkannya tanpa menyimpan sendiri.

#### Kapan dikirim

| Kejadian | Aksi |
|---|---|
| User menekan "Haid mulai" di tracker | `POST` rentang mulai hari ini sampai prediksi selesai |
| Prediksi belum dikonfirmasi | **Tidak ada** request; hanya pengingat yang mati |
| User menekan "Haid selesai" lebih awal | `DELETE` lalu `POST` ulang rentang yang sebenarnya |
| Rencana khatam dibuat setelahnya | Pengecualian hanya berlaku untuk rentang ke depan |

Prediksi siklus **tidak pernah** menjadi dasar pergeseran target. Siklus tidak
teratur, dan menggeser tanggal khatam orang karena tebakan yang tidak terjadi
lebih buruk daripada meminta satu ketukan.

#### Batas yang tetap ada

- Satu rentang maksimal 14 hari (`ck_plan_excluded_length`). Ini penjaga salah
  ketuk, bukan pembatas ibadah.
- Total pergeseran per rencana tetap dibatasi 90 hari, sama dengan batas
  pergeseran mode jeda, supaya rencana tidak bisa digeser tanpa akhir karena
  salah tanda berulang.

#### Yang harus diubah di app

- `KhatamPlan` / `PlanOverview` menerima `excludedDays` dan `excludedRanges`.
- Kalender rencana menampilkan hari itu dengan nada netral bertanda "dikecualikan"
  — bukan hijau selesai, bukan merah terlewat.
- Kartu rencana menampilkan satu baris saat ada pengecualian aktif:
  "Dijeda otomatis 12–18 Des" — tanpa kata haid, karena beranda bisa terlihat
  orang lain.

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
| 1 | Install baru → intro → profil → pilih pria + 20 menit | Tersimpan lokal, PATCH terkirim, garis target Analitik di 20 menit |
| 2 | Sama, tetapi jaringan mati saat PATCH | Tetap lanjut; saat dibuka lagi, PATCH terkirim sekali (tidak dobel) |
| 3 | User melewati kedua layar | Tidak ada request; perilaku app sama seperti sekarang |
| 4 | Putar hari perangkat ke Jumat, user pria | Slot Dzuhur jadi "Jumat"; satu pengingat, teks "Jumat" |
| 5 | Sama, user perempuan atau `null` | Tidak ada perubahan |
| 6 | Ubah gender pria → perempuan saat pengingat aktif | Alarm disusun ulang; Jumat hilang ≤ beberapa detik |
| 7 | User lama (settings tanpa field baru) | `GET` mengembalikan `null`, app tidak crash |
| 8 | `PATCH` `gender: "x"` atau target 500 menit | `400`, nilai lama tidak berubah |
| 9 | Ubah target 20 → 45 menit di Pengaturan | Garis putus-putus pindah ke 45; "hari capai target" ikut memakai 45 |
| 10 | Fase 3: tandai haid mulai | Pengingat salat berhenti; hari-hari itu jadi `excluded` (bukan `missed`); target khatam bergeser; baca Quran menampilkan pemberitahuan lembut |
| 11 | Fase 3: tandai selesai lebih awal | Rentang dikecualikan dipendekkan; sisa hari kembali ditagih |
| 12 | Fase 3: tandai haid mundur 3 hari | Hari yang sudah terlewat berubah dari `missed` ke `excluded`, target bergeser |
| 13 | Fase 3: rentang bertumpuk | Ditolak atau digabung; tidak ada dua rentang beririsan |
| 14 | Fase 3: rentang > 14 hari | `400` — penjaga salah ketik |
| 15 | Fase 3: hapus data haid dari perangkat | Siklus hilang dari perangkat; rentang yang sudah terkirim tetap ada di server tanpa label |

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
| Target menit dan "tuntas" versi khatam bisa berbeda di hari yang sama | Dua pertanyaan berbeda; dijelaskan di §5.3, tidak disatukan di fase 1 |
| Angka target dianggap janji "20 menit = 1 juz" | Target hanya garis waktu, tidak pernah dikonversi ke halaman/juz |
| Gender dipakai untuk hal lain tanpa keputusan | Field ini hanya dibaca planner Jumat + tracker haid |
| Label Jumat dianggap fatwa | Teks "adzan lalu khutbah" saja, tanpa klaim kewajiban |
| Data haid bocor lewat backup perangkat | `flutter_secure_storage`, tanpa ekspor |
| Fase 3 menunda rilis | Fase 3 dipisah, di balik feature flag |
| Khilafiyah soal baca Quran saat haid | Pemberitahuan lembut + bisa dimatikan |
