# Backend Spec — Milestone & Trofi

Status: **usulan, belum disepakati.** Dokumen ini adalah rujukan tunggal untuk
bagian backend: apa yang harus dihitung, endpoint yang dibutuhkan mobile, dan
keputusan yang masih terbuka.

Terkait: `docs/api-contract.md` §0 (envelope, header), §8 (analytics — **Pro**,
jangan dipakai untuk milestone), `docs/prd-mvp.md` (aturan khatam),
`docs/notifications.md` (kategori `pencapaian`), `BR-GROUP-12` (streak personal).

---

## 1. Ringkasan

Aplikasi menampilkan **43 lencana** dalam lima keluarga: Juz (7), Kegiatan (17),
Istiqamah/streak (7), Khatam (7), dan Koleksi Langka (5). Katalog, judul, tier,
bentuk, dan warna lencana **milik aplikasi**; backend hanya memasok angka progres
dan daftar kode koleksi langka yang sudah terbuka.

Kenapa endpoint terpisah: angka milestone adalah agregat **seumur hidup** dan
harus tersedia untuk pengguna **Free**, sedangkan `GET /api/v1/analytics`
dibatasi Pro (`ANALYTICS_PRO_REQUIRED`). Milestone **tidak boleh** menumpang
endpoint itu.

| Hal | Nilai |
| --- | --- |
| Endpoint | `GET /api/v1/milestones` |
| Auth | Bearer Token |
| Tier | **Free** (tanpa gating Pro) |
| Query | Tidak ada |
| Pagination | Tidak ada |
| Sumber kebenaran | Server; klien tidak menyimpan status trofi permanen |

---

## 2. Data yang wajib dikirim

| Field | Tipe | Wajib | Dipakai mobile untuk |
| --- | --- | --- | --- |
| `juzCompleted` | integer 0–30 | ya | Tangga Juz + skor lencana tertinggi |
| `schedulesCompleted` | integer ≥ 0 | ya | Tangga Kegiatan (1–1000 jadwal) |
| `khatamCount` | integer ≥ 0 | ya | Tangga Khatam (1–10) |
| `currentStreakDays` | integer ≥ 0 | ya | Tangga Istiqamah (10–100 hari) |
| `specialUnlocked[]` | array object | ya | Rak Koleksi Langka |
| `specialUnlocked[].code` | string | ya | Identitas lencana (tabel §4) |
| `specialUnlocked[].unlockedAt` | ISO-8601 UTC | tidak | Belum ditampilkan; untuk riwayat |

Tangga trofi (target 1/5/10/…, tier, bentuk) **tidak perlu** dikirim. Klien
sudah memilikinya dan menurunkan status tercapai dari angka di atas.

---

## 3. Definisi metrik

### 3.1 `juzCompleted` — juz tuntas

1. Satu juz tuntas bila **seluruh halaman** dalam rentangnya tercakup jadwal
   berstatus `completed`.
2. Rentang halaman diambil dari metadata Qur'an:
   `[startPage(juz), startPage(juz + 1) - 1]`. Juz 30 berakhir di halaman 604.
   Jangan memakai `halaman / 20` — juz 1 adalah halaman 1–21.
3. Hanya jadwal selesai yang dihitung. Sesi baca parsial tidak menambah apa pun
   sampai jadwalnya ditandai selesai.
4. Perhitungan **lintas plan dan lintas waktu**, dideduplikasi per nomor juz.
   Juz yang tuntas di dua plan tetap dihitung satu.
5. Plan yang dibatalkan atau diregenerasi **tidak** menghapus juz yang sudah
   tuntas (riwayat bacaan tidak boleh hilang).
6. Hari dalam masa jeda belum dihitung; setelah jadwalnya selesai, baru dihitung.
7. Khatam berulang tidak menambah juz unik. Itu sebabnya khatam dikirim sebagai
   `khatamCount` terpisah.

Konsekuensi yang disengaja: pengguna yang membaca 18 dari 20 halaman sebuah juz
**belum** mendapat lencana juz itu. Lencana menandai tuntas, bukan "hampir".

### 3.2 `schedulesCompleted`

- Jumlah jadwal `completed` seumur hidup, lintas plan, tidak pernah berkurang
  saat plan dibatalkan/diregenerasi.
- **Belum diputuskan:** apakah jadwal dari Khatam Bareng (scope grup) ikut
  dihitung. Usulan produk: **hanya jadwal personal**, agar lencana mencerminkan
  disiplin pribadi dan sejalan dengan `BR-GROUP-12`. Lihat §10.

### 3.3 `khatamCount`

- Jumlah khatam 30 juz yang sudah diselesaikan server (termasuk pengulangan).
- Sumber angka bisa memakai catatan khatam yang sudah ada pada tracker, bukan
  menghitung ulang 604 halaman.

### 3.4 `currentStreakDays`

- Jumlah hari berturut-turut dengan target harian **personal** terpenuhi.
- Bacaan grup tidak menyentuh streak (`BR-GROUP-12`).
- Hari di dalam jeda plan tidak memutus streak dan tidak dihitung sebagai hari
  baca sampai jadwalnya selesai.
- Batas hari mengikuti `X-Timezone` (default `Asia/Jakarta`), sama seperti
  analytics.
- Nilai yang dikirim adalah streak **saat ini**, bukan rekor. Rekor tidak
  ditampilkan di milestone.

---

## 4. Koleksi langka (`specialUnlocked`)

Kode bersifat **permanen**: setelah terbuka, klien menampilkannya sebagai
`Tercapai` selamanya. Kode tidak boleh diubah/dihapus setelah dirilis.
Daftar kode ini juga tercatat di katalog aplikasi; bila ada perubahan, backend
dan katalog mobile harus diperbarui bersamaan.

| Kode | Judul di app | Syarat buka |
| --- | --- | --- |
| `pioneer_2026` | Perintis 2026 | Akun dibuat pada tahun peluncuran 2026 |
| `ramadan_khatam_2027` | Khatam Ramadan 2027 | Khatam 30 juz di dalam Ramadan 1448 H |
| `dawn_guard` | Penjaga Fajar | Menyelesaikan jadwal tilawah pada waktu fajar |
| `night_guard` | Penjaga Malam | Menyelesaikan tilawah pada sepertiga malam terakhir |
| `ramadan_presence_2027` | Ramadan 2027 | Aktivitas tercatat apa pun selama Ramadan 1448 H / 2027 |

### 4.1 Kode lencana

Semua **43 lencana** punya kode stabil yang disimpan di katalog mobile
(`MilestoneTrophy.code`). BE memakai kode ini bila nanti mengirim daftar badge
yang sudah didapat; target tangga dan visual tetap milik aplikasi.

| Keluarga | Pola kode | Contoh |
| --- | --- | --- |
| Juz | `juz_<target>` | `juz_1`, `juz_30` (Khatam) |
| Kegiatan | `activity_<target>` | `activity_1`, `activity_1000` |
| Khatam | `khatam_<target>` | `khatam_1`, `khatam_10` |
| Istiqamah | `streak_<target>` | `streak_10`, `streak_100` |
| Koleksi langka | kode tetap di tabel §4 | `pioneer_2026`, `dawn_guard` |

Aturan: kode tidak boleh berubah setelah dirilis; menambah lencana baru berarti
menambah kode baru, bukan mengganti yang lama.

Catatan aturan:

- Jendela waktu (fajar, sepertiga malam, Ramadan) ditentukan **server**; klien
  tidak menghitungnya. Ramadan 1448 H diperkirakan 8 Feb – 9 Mar 2027, mengikuti
  kalender yang dipakai server.
- `ramadan_khatam_2027` dan `ramadan_presence_2027` berada di Ramadan yang sama
  tetapi berbeda sumbu: yang pertama butuh khatam penuh 30 juz, yang kedua cukup
  satu aktivitas. Keduanya bisa terbuka bersamaan.
- `ramadan_presence_2027` tidak memerlukan target tertentu — cukup satu aktivitas
  tercatat (jadwal selesai, sesi baca, atau bacaan yang masuk tracker).
  **Keputusan terbuka:** apakah membuka aplikasi tanpa aktivitas tercatat
  dihitung. Usulan: **tidak**.
- `dawn_guard`/`night_guard` membutuhkan definisi jendela yang eksplisit di
  server (mis. fajar = waktu Subuh–Syuruq; sepertiga malam = 1/3 terakhir antara
  Isya dan Subuh). Gunakan definisi yang sama dengan fitur pengingat jika ada.
- Kode baru yang ditambahkan nanti aman: klien mengabaikan kode yang tidak
  dikenal.

---

## 5. Kontrak API

### 5.1 Request

- **Endpoint:** `GET /api/v1/milestones`
- **Auth:** `Authorization: Bearer <accessToken>`
- **Header:** `X-Basic-Auth`/`X-App-Key` sesuai §0; `X-Timezone: Asia/Jakarta`
  disarankan (menentukan batas hari streak dan jendela Ramadan).
- **Query:** tidak ada. Agregat seumur hidup; tanggal tidak mengubah hasil.
- **Pagination:** tidak ada.

### 5.2 Response `200 OK`

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "juzCompleted": 8,
    "schedulesCompleted": 42,
    "khatamCount": 1,
    "currentStreakDays": 12,
    "specialUnlocked": [
      {
        "code": "pioneer_2026",
        "unlockedAt": "2026-01-14T03:00:00Z"
      },
      {
        "code": "ramadan_presence_2027",
        "unlockedAt": "2027-02-20T18:05:00Z"
      }
    ]
  }
}
```

Aturan bentuk:

- `specialUnlocked` selalu array (boleh kosong). `unlockedAt` opsional.
- Tidak ada field `null` untuk angka; gunakan `0`.
- Envelope mengikuti §0 (`code`, `message`, `data`).

### 5.3 Pemetaan ke mobile

| Field | Layar | Bila kosong/0 |
| --- | --- | --- |
| `juzCompleted` | Rak Juz, kartu profil, skor lencana tertinggi | Semua lencana Juz terkunci |
| `schedulesCompleted` | Rak Kegiatan, halaman Kegiatan, subtitle profil | Semua lencana Kegiatan terkunci |
| `khatamCount` | Rak Khatam, slot `Khatam` di profil | Khatam terkunci |
| `currentStreakDays` | Rak Istiqamah, slot `Streak` di profil | Streak terkunci |
| `specialUnlocked[].code` | Rak Koleksi Langka, slot `Spesial` | Semua koleksi terkunci |

Klien memetakan kode ke katalog lokal. Kode tak dikenal **diabaikan**, bukan
error.

### 5.4 Error

| HTTP | Code | Kapan |
| --- | --- | --- |
| `401` | `UNAUTHORIZED` | Token tidak ada/kadaluarsa |
| `500` | `INTERNAL_ERROR` | Gagal agregasi di server |

Tidak ada error khusus Pro. Endpoint ini tidak boleh mengembalikan
`ANALYTICS_PRO_REQUIRED`.

---

## 6. Yang **tidak boleh** dikirim BE

- Daftar trofi, judul, deskripsi, tier, bentuk, warna, ikon, atau target tangga.
  Semua milik katalog aplikasi; menambah lencana = rilis aplikasi.
- `nextMilestone`, `achieved[]`, atau boolean per trofi — dapat diturunkan klien;
  mengirimnya menciptakan sumber kebenaran kedua.
- Teks perayaan lencana. Teks tetap milik notifikasi `pencapaian` yang sudah ada.
- Status "hampir tercapai" atau jumlah halaman menuju lencana berikutnya.

---

## 7. Rekomendasi implementasi

1. **Rollup, bukan hitung ulang.** Simpan hasil di tabel ringkasan
   (`user_milestones`: `user_id`, `juz_completed`, `schedules_completed`,
   `khatam_count`, `current_streak_days`, `updated_at`) yang di-update saat event
   selesai. Endpoint hanya membaca (satu row per user).
2. **Event hook.** Perbarui rollup saat: jadwal ditandai `completed`, plan
   dibuat/diregenerasi/dibatalkan, sesi baca tercatat, khatam selesai, dan saat
   pergantian hari (untuk streak).
4. **Koleksi langka** dievaluasi saat event terjadi lalu disimpan permanen di
   tabel `user_special_trophies` (`user_id`, `code`, `unlocked_at`).
   Jangan mengevaluasi ulang seluruh riwayat tiap request.
5. **Backfill** pengguna lama: hitung sekali dari riwayat jadwal/khatam yang ada
   saat rilis, karena lencana bersifat seumur hidup.
6. **Idempotensi.** Evaluasi kode koleksi harus aman dijalankan berulang (unik
   per `user_id + code`).
7. **Performa.** Target response < 150 ms P95; jangan lakukan agregasi 604 halaman
   per request.
8. **Cache klien.** Mobile boleh cache singkat (mis. 60 detik) dan refresh saat
   layar Pencapaian dibuka; server tetap sumber kebenaran.

---

## 8. Kontrak versi

- Nama field di dokumen ini adalah usulan. Setelah disepakati, salin kontrak ini
  ke `docs/api-contract.md` sebagai seksi tetap (mis. §13 Milestones) dan
  jadikan dokumen itu rujukan final.
- Kode `specialUnlocked` tidak boleh berubah setelah rilis. Menambah kode baru
  boleh; menghapus/mengganti nama tidak.

---

## 9. Acceptance checklist (untuk BE)

- [ ] Juz 1 dihitung tuntas pada halaman 1–21, bukan 1–20.
- [ ] Juz 30 berakhir di halaman 604.
- [ ] Membaca juz yang sama di dua plan berbeda tetap dihitung satu juz.
- [ ] Plan dibatalkan/diregenerasi tidak menurunkan `juzCompleted` atau
      `schedulesCompleted`.
- [ ] Sesi parsial tidak menambah juz.
- [ ] Hari jeda tidak memutus `currentStreakDays` dan tidak dihitung sebagai hari
      baca.
- [ ] Bacaan grup tidak menambah `currentStreakDays` (`BR-GROUP-12`).
- [ ] Pergantian hari mengikuti `X-Timezone`, bukan UTC.
- [ ] `specialUnlocked` idempoten: memanggil ulang event tidak membuat duplikat.
- [ ] Kode tak dikenal di response tidak membuat klien gagal (diverifikasi di
      sisi mobile).
- [ ] Response 401/500 sesuai §5.4; tidak pernah `ANALYTICS_PRO_REQUIRED`.
- [ ] Backfill pengguna lama selesai sebelum rilis klien.

---

## 10. Keputusan terbuka

1. **Khatam Bareng:** apakah jadwal grup dihitung ke `schedulesCompleted`?
   Usulan: tidak (personal saja).
2. **Aktivitas Ramadan 2027:** definisi "aktivitas tercatat" — usulan: jadwal
   selesai/sesi baca, bukan sekadar membuka aplikasi.
3. **Jendela fajar & sepertiga malam:** perlu definisi eksplisit yang dipakai
   server; sebaiknya sama dengan fitur pengingat.
4. **Tahun Perintis:** apakah hanya akun yang dibuat pada 2026 kalender, atau
   termasuk masa uji tertutup.
5. **Backfill:** apakah lencana Perintis 2026 diberikan mundur untuk akun yang
   sudah terdaftar sebelum fitur lencana dirilis.
6. **Kontrak berbasis daftar badge:** arah berikutnya, BE mengirim daftar badge
   yang sudah didapat (memakai kode stabil seperti `streak_10`) alih-alih hanya
   angka progres. Kontrak itu belum disepakati dan belum menggantikan §5.
