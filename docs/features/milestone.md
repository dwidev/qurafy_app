# Milestone

Status: **rencana, belum dikerjakan.** Dokumen ini menetapkan definisi, data, dan
tampilan milestone sebelum satu baris kode ditulis.

Terkait: `docs/qurafy-pro-expansion.md` §3.9 (peta 30 juz), `docs/api-contract.md`
§8 (analytics), `docs/notifications.md` (kategori `pencapaian`),
`docs/design-system.md`.

---

## 1. Ringkasan & keputusan

Milestone adalah penanda **juz yang sudah tuntas dibaca lewat Qurafy**, ditampilkan
seperti lemari trofi pribadi: 4 lencana terdekat di kartu profil, sisanya di layar
grid "Pencapaian".

| Keputusan | Nilai |
| --- | --- |
| Satuan | Juz tuntas (bukan halaman, bukan persentase) |
| Tangga | 1 · 5 · 10 · 15 · 20 · 25 juz, lalu **Khatam** |
| Trofi khatam berulang | ke-1 · ke-2 · ke-3 · ke-5 · ke-10 (muncul di layar) |
| Trofi kegiatan | 1 · 10 · 50 · 100 jadwal selesai (muncul di grid) |
| Sumber angka | Server (BE menghitung), aplikasi hanya menampilkan |
| Lokasi UI | Kartu profil (Pengaturan) → 4 lencana + baris "Lihat semua" → layar grid |
| Rute baru | `/milestones` (`milestonesPath`), satu file layar |
| Tier | Milestone **Free**; peta 30 juz penuh tetap **Pro** |
| Tahap pertama | UI + data dummy, tanpa BLoC/usecase/API |

Alasan memilih juz: ia satuan asli Al-Qur'an, jadi angkanya langsung bermakna
("5 juz" lebih berarti daripada "100 halaman"). Angka juz juga tidak perlu
dijelaskan ulang oleh teks.

---

## 2. Kondisi kode saat ini (fakta, bukan asumsi)

| Komponen | Lokasi | Status |
| --- | --- | --- |
| Kartu profil | `lib/features/settings/presentation/widgets/settings_widgets.dart` (`ProfileCard`) | Ada |
| Layar Pengaturan | `lib/features/settings/presentation/pages/settings_page.dart` | Ada; profil berada di dalam layar ini, tidak ada layar profil terpisah |
| Batas 30 juz (`startPage`) | `GET /quran/metadata` → `juzList[]`, di-cache lokal | Ada |
| Total bacaan seumur hidup | `GET /analytics?period=all` → `totalPagesRead`, `totalKhatamCompleted` | Ada, **Pro** |
| Notifikasi pencapaian | `category=pencapaian`, `kind=first_plan` / `khatam_completed` | Ada |
| Agregat juz tuntas | — | **Belum ada di API** |

Kesimpulan: tidak ada endpoint yang bisa menjawab "berapa juz yang sudah tuntas
seumur hidup". `totalPagesRead` **tidak boleh** dipakai sebagai pengganti — baca
ulang juz 1 lima kali akan terbaca "5 juz" padahal tidak pernah keluar dari juz 1,
dan pengguna bisa mendapat lencana Khatam tanpa khatam.

Karena itu tahap pertama sengaja UI-only dengan angka dummy.

---

## 3. Definisi "juz tuntas" (aturan hitung, untuk BE)

1. Satu juz dinyatakan tuntas bila **seluruh halaman** dalam rentangnya tercakup
   jadwal yang berstatus `completed`.
2. Rentang halaman juz diambil dari metadata: `[startPage(juz), startPage(juz+1) - 1]`.
   Juz 30 berakhir di halaman 604. Batas ini **tidak** 20 halaman rata — juz 1
   adalah halaman 1–21.
3. Halaman dihitung dari jadwal yang selesai, bukan dari sesi parsial. Sesi baca
   setengah juz tidak menambah apa pun sampai jadwalnya ditandai selesai.
4. Perhitungan **lintas plan dan lintas waktu**, dideduplikasi per nomor juz. Juz
   yang tuntas di dua plan berbeda tetap dihitung satu.
5. Plan yang dibatalkan/diregenerasi tidak menghapus juz yang sudah tuntas — riwayat
   bacaan tidak boleh hilang (PRD §4).
6. Hari dalam status jeda belum dihitung; setelah jadwalnya selesai, baru dihitung.
7. Khatam berulang **tidak menambah juz unik**. Karena itu jumlah khatam dikirim
   sebagai angka terpisah (`khatamCount`), bukan digabung ke tangga juz.

Konsekuensi yang harus diterima dan tidak boleh disembunyikan: pengguna yang
membaca 18 dari 20 halaman sebuah juz belum mendapat lencana juz itu. Lencana
menandai tuntas, bukan "hampir".

---

## 4. Tangga milestone

| # | Label | Syarat | Alasan |
| --- | --- | --- | --- |
| 1 | `1` | 1 juz tuntas | Kemenangan pertama; titik paling menentukan untuk bertahan |
| 2 | `5` | 5 juz tuntas | Ritme wajar untuk plan 30 hari |
| 3 | `10` | 10 juz tuntas | Sepertiga Al-Qur'an |
| 4 | `15` | 15 juz tuntas | Separuh jalan |
| 5 | `20` | 20 juz tuntas | Dua pertiga |
| 6 | `25` | 25 juz tuntas | Mendekati akhir |
| 7 | `Khatam` | 30 juz tuntas | Seluruh Al-Qur'an |

Trofi khatam berulang — sumbu berbeda (pengulangan), hanya muncul di layar grid,
tidak pernah dicampur ke deret 4 lencana di profil:

| Label | Syarat |
| --- | --- |
| `Khatam ke-1` | `khatamCount >= 1` |
| `Khatam ke-2` | `khatamCount >= 2` |
| `Khatam ke-3` | `khatamCount >= 3` |
| `Khatam ke-5` | `khatamCount >= 5` |
| `Khatam ke-10` | `khatamCount >= 10` |

Trofi kegiatan — bukan jumlah juz, tapi jumlah jadwal yang sudah dituntaskan
bersama Qurafy. Sumbu ketiga, memakai `schedulesCompleted`:

| Label | Syarat |
| --- | --- |
| `1 jadwal` | `schedulesCompleted >= 1` |
| `10 jadwal` | `schedulesCompleted >= 10` |
| `50 jadwal` | `schedulesCompleted >= 50` |
| `100 jadwal` | `schedulesCompleted >= 100` |

Total trofi = 7 juz + 4 kegiatan + 5 khatam = **16**. `Khatam` (30 juz) menandai
seluruh Al-Qur'an tuntas; `Khatam ke-1` menandai khatam pertama yang dicatat
server sebagai khatam selesai. Keduanya bisa muncul bersamaan dan itu memang
disengaja. Layar menampilkan ketiganya; profil hanya juz, karena dua sumbu lain
jarang bergerak dan akan menggeser tujuan berikutnya di kartu profil.

---

## 5. Yang tidak dibangun

- **Papan peringkat, perbandingan dengan pengguna lain, angka yang memeringkat** —
  dilarang `BR-NOTIF-11`.
- **Penghitung "berapa yang terlewat"** — dilarang `BR-NOTIF-3`.
- **Layar trofi di dalam alur Pemberitahuan, atau papan peringkat** — ditolak
  `docs/notifications.md` §5.6. Lemari trofi pribadi di profil (keputusan produk)
  tetap tidak memuat angka peringkat, perbandingan, atau urutan pengguna lain.
- **Lencana berbasis durasi, jumlah ayat, atau jumlah sesi** ("24 jam", "1.000 ayat",
  "100 sesi"). Tidak diminta, tidak bermakna sekilas, dan menambah state permanen
  yang harus dijaga selamanya.
- **Streak sebagai milestone.** Streak mudah rusak dan mendorong rasa bersalah;
  dokumen produk berulang kali menolaknya.
- **Menyimpan status milestone di perangkat.** Server adalah sumber kebenaran.

---

## 6. Kontrak data (usulan untuk BE)

Milestone **tidak** boleh menumpang `GET /analytics` karena endpoint itu dibatasi
Pro (`ANALYTICS_PRO_REQUIRED`), sedangkan milestone Free. Usulan endpoint terpisah:

### 6.1 Get Milestones

- **Endpoint:** `GET /api/v1/milestones`
- **Auth:** Bearer Token
- **Query/header:** tidak ada. Ini agregat seumur hidup, jadi tanggal dan zona
  waktu tidak mengubah hasil.

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "juzCompleted": 8,
    "completedJuz": [1, 2, 3, 4, 5, 6, 7, 8],
    "schedulesCompleted": 42,
    "khatamCount": 1
  }
}
```

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `juzCompleted` | integer 0–30 | Jumlah juz tuntas. Cukup untuk tangga lencana. |
| `completedJuz` | array integer | Nomor juz yang tuntas, urut naik. Dipakai peta 30 juz (Pro). |
| `khatamCount` | integer ≥ 0 | Jumlah khatam selesai, termasuk pengulangan. |

Catatan:

- `nextMilestone` dan daftar `achieved[]` sengaja **tidak** diminta. Keduanya bisa
  diturunkan dari `juzCompleted`; menambahkannya hanya menambah dua sumber
  kebenaran.
- Teks perayaan tetap milik server lewat notifikasi `pencapaian` yang sudah ada
  (`BR-NOTIF-3`). Aplikasi tidak menyusun ulang kalimatnya.
- Bila BE belum bisa menyediakan `completedJuz` pada rilis pertama, `juzCompleted`
  saja sudah cukup; peta 30 juz menyusul.

---

## 7. Tampilan

Bentuknya lemari trofi pribadi: **4 lencana** di kartu profil, lalu **16 trofi**
di layar "Pencapaian". Tidak ada halaman detail per trofi, tidak ada animasi.

### 7.1 Kartu profil — 4 lencana + "Lihat semua"

Di `settings_page.dart`, tepat setelah `ProfileCard`, sebelum "Aktivitas & Simpanan":

```
Pencapaian                                   8 juz    <- QfSectionLabel + trailing
┌──────────────────────────────────────────────────┐
│      ◉          ○          ○          ○          │
│      5         10         15         20          │
├──────────────────────────────────────────────────┤
│  Lihat semua pencapaian                     ›    │
└──────────────────────────────────────────────────┘
```

Isi kartu, atas ke bawah:

1. **Deret 4 lencana**, padding `space3` horizontal, `space4` atas-bawah. Tiap
   lencana mengambil lebar sama (`Expanded`), isi: perisai 64px + label 12px
   di tengah.
2. **Divider** 1px `edgeSoft`, selebar kartu (bukan ber-padding).
3. **Baris "Lihat semua pencapaian"**: teks `body` 14 w500 `ink` di kiri,
   `LucideIcons.chevronRight` 18 `faint` di kanan, padding `space4` × `space3`.
   Baris ini `InkWell` selebar kartu — bentuk yang sama dengan baris Pro di
   `ProfileCard`, jadi profil punya satu bahasa untuk "baris yang membuka sesuatu".

**Jendela 4 lencana tidak selalu 1·5·10·15.** Yang tampil adalah lencana di sekitar
progres sekarang, supaya selalu ada satu yang menyala dan tiga tujuan berikutnya:

```
lastAchieved = indeks lencana juz terakhir yang tercapai   // -1 bila belum ada
start        = clamp(lastAchieved, 0, 3)                    // 7 lencana - 4 = 3
tampil       = lencanaJuz[start .. start + 3]
```

Contoh: 8 juz → `5 10 15 20`; 0 juz → `1 5 10 15`; 30 juz → `15 20 25 Khatam`.
Trofi khatam berulang **tidak** masuk deret ini.

Trailing label seksi memakai `"<n> juz"` dari angka yang sama dengan lencana.

### 7.2 Bentuk lencana

Satu bentuk untuk semua trofi (`QfTrophyBadge`): **perisai berujung runcing ala
mihrab**, lebar 64px di profil dan 72/64/56px di layar Pencapaian, rasio 52:60.
Yang berbeda
antartrofi hanya **angka di tengah** dan **warna tingkat** — bukan ikon.

**Angka, bukan ikon.** Isi perisai adalah angka pencapaian (`1`, `5`, `10`, …,
`30`, `2`, `3`, `5`, `10`) dari `MilestoneTrophy.target`, diset Inter w600 pada
40% lebar perisai. Tiga alasan:

1. Angka adalah satu-satunya pembeda yang tidak menambah kosakata visual baru,
   sehingga lima belas trofi tetap terbaca sebagai satu koleksi.
2. Ikon garis dari pustaka umum (Lucide dan sejenisnya) membuat semua lencana
   terasa berasal dari templat yang sama; itu justru slop yang ingin dihindari.
3. Angka Arab-Indic sempat dicoba dan gagal terbaca pada 56px bagi pembaca
   Indonesia. Angka Latin menang karena jelas.

**Tingkat menentukan bentuk dan warna** ([TrophyTier]). Trofi yang lebih langka
tidak hanya berubah warna, siluetnya juga berubah:

| Tingkat | Trofi | Bentuk | Warna |
| --- | --- | --- | --- |
| `common` | 1 · 5 · 10 · 15 juz, 1 · 10 jadwal | perisai mihrab | slate `#55657D` → `#2B3542` |
| `rare` | 20 · 25 juz, 50 jadwal, khatam ke-2 | segi delapan sama sisi | petrol `#1E4E79` → `#0A2337` |
| `epic` | Khatam (30 juz), 100 jadwal, khatam ke-3/5/10 | medali berkelopak (rosette 8) | wine `#6B1F3A` → `#2A0A16`, tepi emas `#D3B072` |

Alasan bentuk ikut berubah: warna saja sulit dibedakan oleh sebagian mata dan
hilang di mode kontras tinggi; siluet berbeda tetap terbaca. Rosette dipilih
untuk puncak karena pola kelopak adalah geometri Islam yang lazim dan terasa
lebih khidmat daripada bintang.

Warna ini **bukan hijau** dan hidup di satu tempat saja:
`lib/core/design_system/trophy_palette.dart`. Alasannya: tiga tingkat hijau
tidak cukup berbeda pada lencana 56px, sedangkan hierarki kelangkaan harus
terbaca sekilas. Rampanya sengaja gelap supaya angka putih tetap kontras; emas
hanya muncul di tingkat tertinggi. Hijau tetap milik brand (panel mihrab, tombol,
aksen lain), jadi lencana tidak bersaing dengan identitas app.

**Efek timbul** dibangun berlapis, bukan gradien datar:

1. Bayangan lembut di bawah perisai (`drawShadow`, elevasi 2,8).
2. Badan perisai bergradasi sesuai tingkat, arah 135°.
3. Bayangan dalam di tepi atas (hitam 22% → transparan) — inilah yang membuat
   lencana terbaca punya ketebalan, bukan stiker.
4. Bezel: garis tepi bergradasi putih 75% di atas → 3% di bawah, lebar 1,6.
   Tingkat `epic` memakai tepi `accent` supaya tetap terasa Qurafy.
5. Kilau atas (putih 20% → transparan, berhenti di 34/56 supaya tidak ada garis
   potong) dan bayangan bawah (hitam 20%).
6. Garis gema perisai di dalam (skala 0,84, putih 30%) sebagai satu detail
   arsitektural.
7. Angka putih dengan bayangan tipis 0,8 unit agar ikut terlihat dicetak.

Gradien hanya dipakai untuk badan perisai, bukan lapisan lain. Aset SVG tidak
dipakai karena `flutter_svg` tidak ada di tech stack; path vektor digambar di
`CustomPaint` dan tetap bisa diekspor.

- Tercapai: warna tingkat + angka putih.
- Belum tercapai: `surface` → `edgeSoft`, tepi `muted` 40%, angka `muted`.
  Bukan `faint` — kontras `faint` di atas putih hanya ~2,5:1 dan gagal untuk
  angka maupun teks 11px.

### 7.3 Layar "Pencapaian"

Rute `/milestones` (`AppRouter.milestonesPath`), file
`lib/features/milestone/presentation/pages/milestone_page.dart`. Tampilan akhir:
`docs/assets/milestone-page.png`.

Hierarki dibawa ukuran lencana, bukan kotak: juz paling besar (perjalanan utama),
kegiatan satu tingkat di bawahnya, khatam ulang paling kecil.

```
←  Pencapaian

Juz tuntas                     8
Jadwal selesai                42
Khatam                         1

Juz                            2 dari 7
[1] [5] [10]                      <- 72px, 3 per baris
[15] [20] [25]
[30]

Kegiatan                       2 dari 4
[1] [10] [50]                     <- 64px
[100]

Khatam ulang                   1 dari 5
[1] [2] [3]                       <- 56px
[5] [10]
```

Spesifikasi:

- `Scaffold` `paper`, `AppBar` seperti `bookmarks_page.dart`: panah kiri 20
  `ink`, judul "Pencapaian" 18 w500 `ink`, tanpa elevation.
- **Ringkasan berbentuk daftar nilai**: tiga baris, label 13px `muted` di kiri
  dan angka 16px w500 `ink` rata kanan. Pemisahnya hanya jarak 10px; tanpa
  garis, kotak, atau bar. Alasan: tiga angka ini satu kalimat fakta tentang
  perjalanan, dan daftar nilai membaca lebih tenang daripada tiga kolom angka
  yang saling berebut perhatian. Hierarki tetap ada karena angkanya lebih berat
  dari labelnya.
- **Tiga rak trofi** (`_TrophyShelf`): judul kecil dengan trailing `"<n> dari
  <m>"`, lalu `Wrap` 4 kolom dengan lebar item dihitung dari `LayoutBuilder`
  supaya tidak pernah overflow di 320px.
- Ukuran lencana: **72px** (juz), **64px** (kegiatan), **56px** (khatam ulang).
  Perbedaan ukuran adalah hierarki isi, bukan dekorasi.
- **Tiga lencana per baris** untuk semua rak, sesuai keputusan produk. Baris
  terakhir yang belum penuh dibiarkan rata kiri, tidak dipaksa center.
- Judul trofi 11px (`ink` tercapai, `muted` belum, w600 untuk yang berikutnya).
  Keterangan 10px: `"Tercapai"`, atau `"<n> juz lagi"` / `"<n> jadwal lagi"` /
  `"<n> khatam lagi"`; memakai `accentDeep` untuk yang tercapai dan yang
  berikutnya, `muted` untuk sisanya.
- Tanpa kartu per seksi, tanpa bayangan, tanpa panel gradasi. Pemisah antarseksi
  24px ruang.
- Semua trofi selalu tampil; layar ini peta jalan, bukan rak barang yang sudah
  didapat.
- Satu-satunya ikon adalah panah kembali di AppBar (navigasi, bukan hiasan).

### 7.4 Interaksi

- **Setiap lencana bisa diketuk** (profil maupun layar Pencapaian). Ketukan
  membuka overlay **gelap ber-blur** (hanya trofi yang sudah tercapai;
  trofi terkunci tidak bisa diketuk dan tidak punya splash), mengikuti `KhatamDayCompletedShareOverlay`:
  `barrierColor` hitam 78%, `BackdropFilter` blur 8px yang ikut animasi masuk,
  tanpa kartu putih. Lencana 168px di tengah, judul 24px, keterangan 13px.
  Tema dipaksa `QurafyTheme.dark` supaya token teks tetap putih.
- Lencana membesar sambil berputar satu putaran penuh pada sumbu Y, lalu kilau
  putih menyapu **dari tepi kiri ke luar tepi kanan** dan meredup sampai habis.
  Di akhir animasi masker kilau dilepas, sehingga lencana kembali ke warna
  aslinya tanpa sisa sorotan. Total ~1,1 detik, tidak berulang.
- Tujuan gerak: menandai bahwa lencana bisa diperiksa lebih dekat, bukan hiasan.
  Tidak ada loop, tidak ada animasi saat idle.
- Aksi di dasar overlay berupa dua teks berpemisah tipis, sama seperti overlay
  khatam selesai: **"Tutup"** (muted) dan **"Bagikan"** (putih, dengan ikon
  `share2`). Bagikan memakai `share_plus` dengan teks
  `"Aku sudah mencapai <judul> di Qurafy."` — tanpa tautan atau angka tambahan.
- Trofi yang belum tercapai **tidak punya tombol bagikan**: tidak ada yang bisa
  dibagikan.
- Menutup: aksi "Tutup" atau tombol kembali Android. Barrier tidak bisa ditutup
  dengan ketukan di luar; pengguna memilih "Tutup" atau "Bagikan".
- Baris "Lihat semua pencapaian" di profil tetap `context.push` ke
  `AppRouter.milestonesPath`; kembali lewat panah kiri.
- Konten dibungkus `Material`, sehingga tidak ada garis bawah kuning bawaan
  Flutter pada teks.

### 7.5 Keadaan layar

| Keadaan | Profil | Grid |
| --- | --- | --- |
| Memuat | Skeleton 4 perisai 56 + garis label (`QfSkeleton`), tinggi kartu tetap | Skeleton 3×2 tile |
| Galat | Kartu tetap muncul, isi diganti satu baris "Belum bisa dimuat" + teks tombol "Coba lagi" | Layar galat: ikon, pesan, tombol "Coba lagi" |
| Kosong (0 juz) | Lencana `1 5 10 15`, semua belum tercapai | Semua tile belum tercapai; tidak ada teks khusus |

Dummy tahap pertama: `juzCompleted = 8`, `schedulesCompleted = 42`,
`khatamCount = 1` → profil menampilkan `5 10 15 20` (5 menyala); grid menampilkan
Khatam (30 juz) belum tercapai, 50 jadwal "8 jadwal lagi", dan Khatam ke-2
"1 khatam lagi".

### 7.6 Aksesibilitas

- Setiap lencana/tile punya label semantik: `"5 juz, tercapai"`,
  `"10 juz, 2 juz lagi"`, `"Khatam ke-2, 1 khatam lagi"`.
- Baris "Lihat semua pencapaian" adalah satu tombol dengan target ketuk selebar
  kartu (≥48px tinggi) dan label semantik yang sama dengan teksnya.
- Semua teks kecil memakai `muted` minimal; `faint` hanya untuk ikon dekoratif
  chevron, bukan untuk informasi.
- Animasi reveal menghormati `MediaQuery.disableAnimations`: bila gerak
  dimatikan sistem, lencana langsung tampil besar tanpa putaran dan kilau.
- Status tidak hanya dibedakan warna: selalu ada kata "Tercapai" / "n lagi".

---

## 8. Tier

| Bagian | Free | Pro |
| --- | --- | --- |
| Lemari trofi (4 lencana di profil + 16 trofi) | ✓ | ✓ |
| Peta 30 juz + jejak seumur hidup | — | ✓ (`qurafy-pro-expansion.md` §3.9) |

Milestone sengaja tidak dipagari: fungsinya memotivasi, dan memagari motivasi
membuat pengguna Free tidak punya alasan kembali. Kedalaman visual (peta) yang
dijual, bukan pencapaiannya.

---

## 9. Tahapan implementasi

### Tahap 1 — UI dengan data dummy (selesai)

- [x] `lib/core/widgets/qf_trophy_badge.dart` — perisai trofi vektor, dua keadaan
      (tercapai/belum), lebar 56px.
- [x] `lib/core/widgets/cards/qf_milestone_preview_card.dart` — deret 4 lencana,
      divider, baris "Lihat semua pencapaian" (`onSeeAll`).
      Ditempatkan di `core/` karena profil ada di feature `settings` sedangkan
      layar grid ada di feature `milestone`; aturan repo melarang import widget
      antar-feature.
- [x] `lib/features/milestone/presentation/pages/milestone_page.dart` — grid dua
      seksi ("Juz", "Khatam berulang") + tile.
- [x] `lib/features/milestone/presentation/milestone_demo.dart` — angka dummy
      `8` juz dan `1` khatam, satu sumber untuk kedua permukaan.
- [x] Daftarkan `AppRouter.milestonesPath = '/milestones'` + `GoRoute`
      (`core/router/app_router.dart`).
- [x] Sisipkan `QfMilestonePreviewCard` di `settings_page.dart` dengan angka dummy
      dan `onSeeAll` → `context.push`.
- [x] `lib/core/widgets/milestone_catalog.dart` — 16 trofi: target, label, dan
      judul grid. Semua memakai medali yang sama.
- [ ] Cek manual di perangkat: gradient, ikon per trofi, grid 15 tile, dan
      pergeseran jendela profil. Belum ada test widget untuk tahap ini.

Gate: tidak ada Bloc, usecase, repository, atau API yang tersentuh; angka dummy
hanya hidup di satu tempat (pemanggil), bukan di dalam widget.

### Tahap 2 — Sambung server (menunggu BE)

- [ ] Feature `lib/features/milestone/`: entity `MilestoneProgress`
      (`juzCompleted`, `completedJuz`, `khatamCount`), repository, usecase, cubit.
- [ ] `GET /api/v1/milestones` + mapping error sesuai `docs/api-contract.md`.
- [ ] Ganti angka dummy di kedua permukaan; satu sumber state, jangan fetch dua kali.
- [ ] Widget tetap presentational; angka berasal dari state di pemanggil, bukan
      pemanggilan usecase di UI.

### Tahap 3 — Perayaan (opsional, terpisah)

Notifikasi `pencapaian` saat lencana baru terbuka, teks dari server. Bukan bagian
dari tahap 2.

---

## 10. Risiko & pertanyaan terbuka

1. **Batas halaman → juz** harus dihitung dari metadata, bukan `page / 20`. Unit
   test wajib ada untuk fungsi ini (juz 1 = 1–21, juz 30 berakhir 604).
2. **Jadwal yang tuntas tapi juz-nya belum** tidak memberi lencana apa pun. Ini
   sengaja; kalau produk ingin umpan balik lebih rapat, tambahkan progres "juz
   berjalan" — tapi itu fitur berbeda, bukan lencana.
3. **`completedJuz` untuk peta Pro** membutuhkan kepastian dari BE apakah
   agregasinya bisa dihitung per-request atau perlu tabel rollup harian.
4. **Nama field final** (`juzCompleted`, `completedJuz`, `khatamCount`) baru usulan;
   harus disepakati BE sebelum tahap 2 dimulai.
5. **Daftar 16 trofi masih tertutup di aplikasi.** Menambah trofi baru nanti berarti
   mengubah grid, jendela 4 lencana, dan kontrak data sekaligus. Sampai ada
   keputusan produk, jangan menambah trofi di luar dua sumbu di §4.
6. **Jendela 4 lencana bergeser saat progres naik.** Itu disengaja (fokus ke tujuan
   berikutnya), tapi artinya lencana "1 juz" hilang dari profil setelah pengguna
   lewat jauh — tetap terlihat di grid. Jangan menambahkan animasi pergeseran pada
   rilis pertama.
