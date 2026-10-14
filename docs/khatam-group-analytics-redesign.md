# Redesign Analitik Grup — Catatan Desain & Kebutuhan API

Dokumen ini mencatat (1) susunan baru halaman **Analitik grup**, (2) data apa
yang sudah cukup dari endpoint sekarang, dan (3) data apa yang **sebaiknya
ditambahkan API** supaya halaman makin informatif. Endpoint sekarang:

```
GET /api/v1/khatam/groups/{groupId}/analytics   (§3.20.14)
```

---

## 1. Susunan baru halaman

Dari **kesimpulan → rincian**, bukan tumpukan tabel:

| #   | Seksi                       | Isi                                                                                                    | Sumber data                                |
| --- | --------------------------- | ------------------------------------------------------------------------------------------------------ | ------------------------------------------ |
| 1   | **Ringkasan** (panel gelap) | Kalimat kesimpulan + 3 KPI bercakupan jelas + 3 fakta irama                                            | turunan klien                              |
| 2   | **Kemajuan grup**           | Grafik batang kumulatif + garis irama harian                                                           | `progress[]`, `memberDetails[].readings[]` |
| 3   | **Sebaran porsi**           | Bilah bertumpuk + kalimat makna                                                                        | `slots`                                    |
| 4   | **Aktivitas mingguan**      | Kartu menit baca **grup** per hari (Senin–Minggu), versi grup dari kartu personal + total mingguan     | `weeklyActivity[].groupDurationMinutes`    |
| 5   | **Waktu tilawah grup**      | Sebaran jam **sesi baca grup** menurut waktu sholat (Subuh…Malam) + "waktu utama"                      | `prayerDistribution`                       |
| 6   | **Konsistensi grup**        | Kalender satu bulan: hari aktif (ada bacaan) vs hari sepi                                              | `progress[]`, `dailyCompletion[]`          |
| 7   | **Anggota**                 | **Satu kartu per orang**: porsi + bacaan (bisa dibuka)                                                 | `contributions[]` + `memberDetails[]`      |

### Perubahan kunci vs sebelumnya

- **KPI tidak ambigu.** "3,9rb ayat tuntas dibaca" → label cakupan eksplisit
  ("ayat **dibaca bersama**"), dan kalimat utama menyebut subjek ("Grup naik …").
  Ini menjawab kebingungan "angka 866 vs 3,9rb" — 3,9rb adalah **jumlah seluruh
  anggota**, bukan satu orang.
- **Anggota digabung.** Dua seksi lama ("Bacaan per anggota" + "Ringkasan
  kontribusi") mengulang informasi anggota yang sama → jadi satu kartu/orang.
- **Analitik, bukan riwayat.** Seksi statistik hampa ("3 surah disentuh",
  "10 ayat") **tidak** diganti dengan daftar kronologis — itu urusan halaman
  Riwayat. Diganti **Aktivitas mingguan**: kartu menit baca **grup** per hari
  (sumber `weeklyActivity[].groupDurationMinutes`), diletakkan **di bawah
  "Sebaran porsi"**. Ini kartu yang **sama** dengan "AKTIVITAS MEMBACA MINGGU
  INI" di Analitik personal (widget dasar `ReadingBarChart`, mode grup-saja),
  ditambah **total menit mingguan** dan **garis target 20 menit/hari**.
  Berbeda dari grafik "Kemajuan" yang menampilkan **%** kumulatif, seksi ini
  menampilkan **menit/hari** → tak tumpang tindih. Seksi "Aktivitas mingguan"
  lama di panel kanan (batang pribadi vs grup) **dihapus** — sudah terwakili.
- **Hari sepi jujur terlihat.** Hari tanpa menit tetap digambar (batang dasar
  tipis netral), bukan dihilangkan — supaya "sepi" terlihat sebagai sepi, dan
  tak terbaca seperti gagal.
- **Tanpa data, pesan jujur.** Bila `weeklyActivity` kosong, kartu menampilkan
  kalimat "Belum ada catatan menit membaca." — bukan grafik kosong.
- **Kalimat makna** ditambahkan pada sebaran porsi ("75% tuntas — 1 porsi sedang
  berjalan, 0 lagi menunggu").

---

## 2. Data yang SUDAH cukup (dihitung klien)

Kontrak §3.20.14 menyatakan field berikut **turunan klien** (server tak kirim),
dan halaman sudah menghitungnya:

| Field turunan        | Rumus di klien                                  | Dipakai di          |
| -------------------- | ----------------------------------------------- | ------------------- |
| `latestPercent`      | `progress.last.percent`                         | Ringkasan           |
| `deltaPercent`       | `last.percent - first.percent`                  | Ringkasan           |
| `totalVersesRead`    | `Σ memberDetails[].versesRead`                  | Ringkasan           |
| `surahsTouched`      | unik dari `readings[].start/end.surah`          | (tak dipakai UI)    |
| `activeDayCount`     | `progress.where(percent > 0).length`            | Ringkasan           |
| `dailyCompletion`    | dari `readings[]` per tanggal                   | Garis grafik        |
| `activityMinutesWeeks` | `weeklyActivity` → menit grup per hari, dikelompokkan Senin–Minggu | Aktivitas mingguan |

> **Catatan:** `totalVersesRead` = jumlah lintas anggota memang benar menurut
> kontrak. Contoh nyata: 1123 + 933 + 1000 + 866 = **3922 ≈ “3,9rb”**, dan 866
> milik satu anggota (Selly). Jadi bukan bug hitung.

### Data dummy sementara (Aktivitas mingguan)

Seksi **Aktivitas mingguan** butuh menit membaca grup **per hari untuk rentang
penuh**, sedangkan `weeklyActivity` di API baru berisi minggu terkini. Selama
pengembangan UI, seed dummy dipakai:

- Berkas: `lib/features/khatam_group/data/models/dummy_weekly_activity_seed.dart`
  — 4 minggu menit palsu dengan variasi (ada hari 0 menit).
- Disambungkan di `GroupAnalyticsModel.fromJson`: hanya bila `weeklyActivity`
  kosong **dan** `kDebugMode` (build rilis tak pernah memakai data palsu).
- **Melepasnya:** hapus berkas seed, hapus cabang di `fromJson`, hapus tes
  `weeklyActivity kosong → seed dummy…`. Tak ada widget yang bergantung padanya.

---

## 3. Data yang SEBAIKNYA ditambahkan API (usulan)

Diurut dari yang paling berdampak. Tiap usulan menyebut **kenapa** dan
**bentuk yang diinginkan**.

### 3.1 `target` grup — target khatam (PRIORITAS)

**Kenapa:** sekarang semua progres dinyatakan sebagai "%" tanpa konteks. Tanpa
tahu target, "6%" tak bisa dibaca ("6% dari apa, sampai kapan?").

```jsonc
"target": {
  "totalPortions": 284,      // jumlah porsi yang direncanakan
  "deadline": "2026-12-31",  // boleh null bila tanpa tenggat
  "pace": "harian"           // "harian" | "mingguan" | null
}
```

Bila ada, halaman bisa menampilkan: **“6% — sekitar 47 hari lagi kalau ritmenya
tetap”** dan cincin/bar target yang bermakna.

### 3.2 Proposal dimulai & peran pengguna (PRIORITAS)

**Kenapa:** "Ayat dibaca bersama" (total grup) vs "kontribusimu". Sekarang angka
per-orang hanya muncul setelah kartu dibuka.

```jsonc
"viewer": {
  "memberId": "95cfb877-…",
  "isHost": true,
  "versesRead": 1123,        // milik pengguna sendiri
  "portionsDone": 5
}
```

Supaya KPI bisa menyajikan **dua angka sejajar**: "Grup 3,9rb ayat · Kamu 1,1rb".

### 3.3 Seri harian eksplisit (opsional, lebih cepat & konsisten)

**Kenapa:** `dailyCompletion` sekarang diturunkan dari `readings[]`, yang
**hanya memuat cuplikan** bacaan (bukan seluruh riwayat). Jadi garis harian bisa
bolong di grup lama.

```jsonc
"dailySeries": [
  { "date": "2026-10-10", "versesRead": 268, "portionsDone": 5 },
  …
]
```

### 3.4 Statistik agregat per anggota (opsional)

**Kenapa:** menghindari klien menjumlah lintas `memberDetails` sendiri, dan
memungkinkan angka per-anggota tanpa harus mempercayai `versesRead` mentah.

```jsonc
"memberDetails": [
  { "member": {…}, "versesRead": 1123, "portionsDone": 5, "daysActive": 4, … }
]
```

### 3.5 Ringkasan aktivitas (opsional)

**Kenapa:** `weeklyActivity` sering kosong; bila server mengirim ringkasan
mingguan, seksi terakhir tak perlu disembunyikan.

```jsonc
"weeklyActivity": [
  { "day": "Sen", "personalMinutes": 45, "groupMinutes": 20, "isToday": false },
  …
]
```

### 3.6 Sebaran jam sesi baca grup (PRIORITAS — "Waktu tilawah grup")

**Kenapa:** personal sudah punya "Distribusi waktu tilawah" (subuh…malam); grup
belum punya padanannya. Ini menjawab pertanyaan yang **bisa dipakai**: *"kapan
grup kami paling sering berkumpul membaca?"* — supaya jadwal porsi baru bisa
ditaruh di jam yang memang ramai.

```jsonc
"prayerDistribution": {
  "subuh": 14, "dhuha": 2, "dzuhur": 6, "ashar": 5,
  "maghrib": 8, "isya": 12, "night": 3
}
```

Angka = jumlah **sesi baca grup** yang **dimulai** pada tiap ember waktu sholat,
dihitung server dari `startedAt` sesi asli (§3.20.20).

> ⚠️ **Jangan** menurunkan ini dari `timeRange` papan giliran — itu cuma
> *perkiraan urutan* (server bagi rata 05:00–23:00), bukan waktu baca nyata
> (`§3.20.0 RelaySlot`). Menghitung dari `timeRange` akan menyajikan sebaran
> *jadwal* yang menyesatkan, bukan kebiasaan baca.

**Sementara API belum siap:** klien memakai seed dummy
(`dummyPrayerDistribution()`, hanya di `kDebugMode`) agar tampilan bisa dinilai.
Hapus seed begitu `prayerDistribution` dikirim server.

---

## 4. Aturan yang TIDAK boleh dilanggar (lihat §2 `docs/khatam-group-ui.md`)

- **Tanpa peringkat.** Tak ada urutan "siapa paling rajin", tak ada daftar
  penunggak. Kontribusi ditampilkan setara.
- **Consent menentukan angka.** Anggota tanpa consent (`hasConsent:false`) tidak
  membawa angka apa pun; `readings: []`. Pengecualian: host melihat semua.
- **`missed` netral.** Porsi terlewat tak pernah diwarnai merah/alarm.

Usulan API di atas **harus tetap patuh** pada aturan ini — jangan kirim field
yang memungkinkan pemeringkatan (mis. skor, ranking, rata-rata peringkat).
