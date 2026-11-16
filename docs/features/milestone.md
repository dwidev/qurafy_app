# Milestone & Trofi

Status: **UI selesai dengan data dummy; koneksi server belum.** Dokumen ini
mencatat bentuk yang sudah ada di aplikasi. Untuk aturan hitung dan kontrak
endpoint lihat dokumen terpisah: `docs/backend-milestone-spec.md`.

Terkait: `docs/prd-mvp.md`, `docs/design-system.md`,
`docs/backend-milestone-spec.md`, `docs/notifications.md`
(kategori `pencapaian`).

---

## 1. Ringkasan

Milestone adalah lemari trofi pribadi. Empat lencana terdekat tampil di kartu
Pengaturan; seluruh koleksi (43 lencana) ada di layar Pencapaian. Setiap lencana
yang sudah tercapai bisa dibuka dalam overlay gelap, lalu disimpan atau
dibagikan sebagai gambar kartu pencapaian 9:16 dengan latar yang bisa diatur.

| Keputusan | Nilai |
| --- | --- |
| Sumber angka | Server (BE menghitung), aplikasi hanya menampilkan |
| Satuan progres | Juz tuntas · jadwal selesai · khatam · hari streak |
| Koleksi langka | Lima lencana berbasis momen/tahun (`isSpecial`) |
| Katalog trofi | Hardcoded di aplikasi (`milestone_trophy.dart`) — identitas visual milik klien |
| Tier | Milestone **Free**; analytics tetap Pro dan tidak dipakai |
| Data akun | Dummy (`milestone_demo.dart`) sampai endpoint tersedia |

Alasan juz jadi satuan utama: ia satuan asli Al-Qur'an, jadi angkanya langsung
bermakna ("5 juz" lebih berarti daripada "100 halaman") dan tidak perlu
dijelaskan ulang.

---

## 2. Fakta kode saat ini

| Bagian | Lokasi | Status |
| --- | --- | --- |
| Entity + katalog 43 trofi | `lib/features/milestone/domain/entities/milestone_trophy.dart` | Ada |
| Penggambar lencana vektor | `lib/features/milestone/presentation/widgets/trophy_badge.dart` | Ada |
| Tile lencana | `.../presentation/widgets/milestone_trophy_tile.dart` | Ada |
| Kartu profil (4 lencana) | `.../presentation/widgets/milestone_preview_card.dart` | Ada |
| Layar Pencapaian | `.../presentation/pages/milestone_page.dart` | Ada |
| Layar Kegiatan (tangga penuh) | `.../presentation/pages/milestone_activity_page.dart` | Ada |
| Overlay reveal + kartu bagikan | `.../presentation/widgets/trophy_reveal_dialog.dart` dan `trophy_share_card.dart` | Ada |
| Latar kartu bagikan | `.../presentation/widgets/trophy_card_backdrop.dart` | Ada |
| Angka dummy | `.../presentation/milestone_demo.dart` | Ada, satu sumber |
| Rute | `AppRouter.milestonesPath = '/milestones'`, `milestoneActivitiesPath = '/milestones/activities'` | Ada |
| Entri di Pengaturan | `settings_page.dart` → `QfMilestonePreviewCard` (typedef) | Ada |
| Warna tier lencana | `lib/core/design_system/trophy_palette.dart` | Ada |
| Fetch BE | — | **Belum ada** (belum ada cubit/usecase/repository) |

Tidak ada state loading/error karena belum ada jaringan. Semua angka berasal
dari konstanta dummy yang sama untuk kartu profil dan layar grid.

---

## 3. Katalog trofi (43)

Katalog tinggal di aplikasi. BE **tidak** mengirim daftar trofi, judul, tier,
atau bentuk — cukup angka progres dan kode koleksi langka (lihat
`docs/backend-milestone-spec.md`). Semua 43 lencana punya `code` stabil
(`MilestoneTrophy.code`) untuk daftar badge dari BE di tahap berikutnya.

| Keluarga | Jumlah | Progres | Field BE |
| --- | --- | --- | --- |
| Juz | 7 | `juzCompleted` | `juzCompleted` |
| Kegiatan | 17 | `schedulesCompleted` | `schedulesCompleted` |
| Istiqamah (streak) | 7 | `currentStreakDays` | `currentStreakDays` |
| Khatam | 7 | `khatamCount` | `khatamCount` |
| Koleksi langka | 5 | kode dari BE | `specialUnlocked[].code` |

### 3.1 Juz (`kJuzTrophies`)

| Target | Judul | Tier | Bentuk |
| --- | --- | --- | --- |
| 1 | `1 juz` | common | shield (bawaan) |
| 5 | `5 juz` | common | shield |
| 10 | `10 juz` | rare | octagon |
| 15 | `15 juz` | rare | octagon |
| 20 | `20 juz` | epic | rosette |
| 25 | `25 juz` | mythic | star |
| 30 | `Khatam` | legendary | crown |

Kode: `juz_<target>` (mis. `juz_30`).

### 3.2 Kegiatan (`kActivityTrophies`)

Target: `1, 10, 25, 50, 75, 100, 150, 200, 250, 300, 400, 500, 600, 700, 800,
900, 1000` jadwal selesai. Kode: `activity_<target>` (mis. `activity_1000`).

- `common`: 1–75
- `rare`: 100–200
- `epic`: 250–300
- `mythic`: 400 (star)
- `legendary`: 500 (crown), 600 (dome), 700 (mihrab), 800 (lantern),
  900 (shamsa), 1000 (tripleCrown)

### 3.3 Istiqamah (`kStreakTrophies`)

Target: `10, 20, 30, 40, 50, 75, 100` hari streak. Tier: 10 common, 20–30 rare,
40–50 epic, 75 mythic (star), 100 legendary (tripleCrown). Tiap trofi punya
`code` stabil: `streak_10`, `streak_20`, `streak_30`, `streak_40`, `streak_50`,
`streak_75`, `streak_100` — disiapkan untuk daftar badge dari BE.

### 3.4 Khatam (`kKhatamTrophies`)

Target: `1, 2, 3, 5, 7, 8, 10` khatam. Tier: 1 common, 2–3 rare, 5 epic,
7 mythic (star), 8 legendary (crown), 10 legendary (tripleCrown). Kode:
`khatam_<target>` (mis. `khatam_10`).

### 3.5 Koleksi langka (`kSpecialTrophies`)

| Kode BE (usulan) | Judul | Syarat | Tier & bentuk |
| --- | --- | --- | --- |
| `pioneer_2026` | `Perintis 2026` | Akun dibuat pada tahun peluncuran 2026 | mythic · shamsa + logo |
| `ramadan_khatam_2027` | `Khatam Ramadan 2027` | Khatam 30 juz di dalam Ramadan 1448 H | legendary · dome |
| `dawn_guard` | `Penjaga Fajar` | Menyelesaikan jadwal tilawah waktu fajar | epic · lantern |
| `night_guard` | `Penjaga Malam` | Menyelesaikan tilawah di sepertiga malam | epic · mihrab |
| `ramadan_presence_2027` | `Ramadan 2027` | **Aktivitas apa pun** di Qurafy selama Ramadan 1448 H / 2027 | rare · ketupat (emas) |

Koleksi langka tidak memakai tangga target; statusnya murni dari daftar kode
yang dikirim BE. Judul, deskripsi, tier, dan bentuk tetap milik aplikasi.
Definisi syarat tiap kode ada di `docs/backend-milestone-spec.md` §4.

---

## 4. Bahasa visual lencana

`TrophyBadge` menggambar path vektor di `CustomPaint` (tanpa `flutter_svg`),
rasio 52:60, ukuran: **48px** di kartu profil (50px untuk lencana tertinggi) dan
**64px** di semua rak layar Pencapaian. Overlay reveal memakai **168px**.

Lima tingkat, masing-masing beda siluet **dan** warna:

| Tier | Warna (badan) | Tepi | Bentuk bawaan |
| --- | --- | --- | --- |
| `common` | slate `#55657D → #2B3542` | putih 75% | shield |
| `rare` | petrol `#1E4E79 → #0A2337` | putih 60% | octagon |
| `epic` | wine `#6B1F3A → #2A0A16` | emas `#D3B072` | rosette |
| `mythic` | hijau `#064E3B → #022C22` | mint `#6EE7B7` | star |
| `legendary` | emas `#FCD34D → #92400E` | emas terang `#FFFBEB` | crown |

Bentuk khusus yang mengesampingkan bawaan tier: shield, octagon, rosette, crown,
star, crescent, dome, mihrab, lantern, shamsa, gate, gem, celestial, tripleCrown,
dan **ketupat**.

Efek timbul: bayangan luar (elevasi 2,8), gradien badan 135°, bayangan dalam di
tepi atas, bezel bergradasi, gloss atas, bayangan bawah, garis gema di dalam
(skala 0,84), dan label/ikon dengan bayangan tipis. Tier legendary menambah halo
emas radial dan sapuan kilau diagonal.

### 4.1 Ketupat (Ramadan 2027)

Satu-satunya lencana yang selalu memakai gradien emas mahkota tanpa mengubah
tier-nya (`rare`). Bentuknya badan ketupat gemuk + dua daun di atas + ekor di
bawah, dengan **facet 3D** (empat sisi dari tengah badan) dan **anyaman**:
celah anyaman krem terang, strap emas, garis jahitan tipis. Label `2027` memakai
tinta coklat gelap `#4A2A05` agar kontras di atas emas; tidak memakai ikon.
Alasan bentuk khusus: koleksi langka harus beda siluet, bukan hanya beda warna.

Tercapai = warna tier/emas + label terang; belum tercapai = `surface` →
`edgeSoft`, tepi `muted` 40%, label `muted` (bukan `faint`, kontrasnya gagal).

---

## 5. Permukaan UI

### 5.1 Kartu profil — 4 lencana

`QfMilestonePreviewCard` di `settings_page.dart`, tepat setelah `ProfileCard`.
Isi:

1. Judul `Pencapaian` 16px w600 + subtitle tetap
   `Tilawah yang tenang, jejaknya tersimpan.` (tidak menampilkan lencana
   tertinggi lagi).
2. Tautan `Lihat semua` (accent) → `/milestones`.
3. Empat slot di atas satu garis track. Badge 48px (lencana skor tertinggi
   50px), judul trofi 11px, label kategori (`Khatam`, `Jadwal`, `Streak`,
   `Spesial`, `Juz`, `Tuntas`, `Target`). Slot skor tertinggi **tanpa label**
   (penekanan hanya lewat ukuran 50px + cincin accent). Garis track diwarnai
   `accent` sampai slot terakhir yang tercapai, sisanya `edgeSoft`.

Empat slot dipilih di klien:

1. Lencana tertinggi = skor `tierWeight + target`
   (`legendary 50000, mythic 40000, epic 30000, rare 20000, common 10000`).
2. Diisi lencana terbaik per kategori (khatam, jadwal, streak, spesial, juz).
3. Sisa slot diisi target terdekat yang belum tercapai (`isNext` = yang pertama).
4. Bila belum ada lencana sama sekali: `1 jadwal`, `10 hari streak`, `1 juz`,
   `Perintis 2026` (semua belum tercapai, slot pertama ditandai `Target`).

### 5.2 Layar Pencapaian

Rute `/milestones`, urutan rak:

1. **Kegiatan** — 64px, 3 per baris, jendela **6 trofi** digeser mengikuti
   progres, minimal mulai target 50. Trailing `n dari 17` + chevron →
   `/milestones/activities` (tangga penuh 17 trofi, 3 per baris).
2. **Istiqamah** — 7 trofi, semua tampil.
3. **Juz** — 7 trofi, semua tampil.
4. **Khatam** — 7 trofi, semua tampil.
5. **Koleksi Langka** — 5 trofi, 2 per baris (badge lebih besar per slot).

Aturan tampilan:

- `QfSectionLabel` dengan trailing `n dari m` (12px `muted`).
- Lencana 64px + judul 11px + keterangan 10px. Keterangan: `Tercapai`, atau
  `<sisa> <unit> lagi` (jadwal/hari/juz/khatam), atau teks khusus koleksi
  (`Akun rilis 2026`, `Khatam di Ramadan`, `Tilawah saat Subuh`,
  `Sepertiga malam`, `Aktif di Ramadan`, `Terkunci`).
- Trofi berikutnya (`isNext`) memakai judul w600 dan keterangan `accentDeep`.
- Semua trofi selalu tampil, termasuk yang terkunci — layar ini peta jalan.
- Tidak ada kartu, bayangan, atau panel gelap; pemisah antarseksi 24px.

### 5.3 Tile lencana

`MilestoneTrophyTile`: `InkWell` radius `radiusXl`, padding vertikal `space1`.
Trofi terkunci **tidak** punya `onTap` dan tidak punya splash. Semua tile punya
label semantik `<judul>, <keterangan>`; `button: achieved`.

### 5.4 Overlay reveal

Ketukan lencana tercapai membuka `showGeneralDialog`:

- Barrier hitam 78%, `BackdropFilter` blur 8px, tanpa kartu putih, tema dipaksa
  `QurafyTheme.dark`.
- Animasi: lencana 168px membesar + berputar satu putaran sumbu Y (~1,1 dtk),
  sapuan kilau putih dari kiri ke kanan, lalu berhenti. Tier legendary/mythic
  star mendapat radiant backdrop yang berputar lembut (14 dtk loop) saat idle.
  `MediaQuery.disableAnimations` mematikan rotasi/loop.
- Kartu pencapaian 333px dalam overlay: tinggi morph 386 → 592px, latar putih,
  border tipis, sudut 22px saat belum ada background.
- Isi kartu: header `PENCAPAIAN · 1448 H · 2026 M`, lencana, judul, caption
  (`Tercapai`/`Lencana Tertinggi`), deskripsi naratif, footer watermark
  (logo + `Qurafy` + `qurafy.app`).
- Aksi awal: `Tutup` dan `Bagikan` (membuka kartu penuh). Setelah kartu terbuka:
  baris tombol bulat **Edit · Simpan · Bagikan · Salin Teks**.
- Kembali: mengecilkan kartu dan **melepas background** yang dipilih.
- Simpan: `ShareCardImageService.capture` → galeri, nama file
  `qurafy-trofi-<slug-judul>`. Bagikan: share sheet gambar + teks
  `<judul>\n<caption>\n<deskripsi>\n\nQurafy · qurafy.app`. Salin Teks: teks
  yang sama ke clipboard. Toast kecil untuk sukses/gagal.

### 5.5 Edit background kartu bagikan (gratis)

Tombol **Edit** membuka mode edit (bukan fitur Pro; dibatalkan sengaja supaya
momen selebrasi tidak dipagari):

- Toast petunjuk: `Geser kanan atau kiri untuk mengganti background`.
- Latar berupa `PageView` di dalam kartu: **10 foto** dulu
  (`kaaba, haram, madinah, payung, masjid, desert, gunung, forest, sea, malam`),
  lalu **16 gradasi**. Swipe hanya aktif saat mode edit; di luar edit
  `NeverScrollableScrollPhysics`.
- Opacity slider kontekstual: `Opasitas foto · <nama>` atau
  `Kekuatan gradasi · <nama>`, rentang **25%–90%**, default **70%**.
- Dasar kartu **hitam** saat background aktif (opacity rendah memudar ke hitam,
  bukan putih); gradasi terang (kapas/krem/dll.) tetap memakai dasar putih dan
  tinta gelap. Border kartu dihilangkan saat background aktif.
- Foto diberi tirai hitam 25% agar teks putih terbaca. Gradasi gelap mengalir
  dari atas (vertikal, gelap di atas); gradasi terang tetap diagonal.
- Teks, header, dan watermark otomatis putih saat background aktif (gelap di
  gradasi terang).
- Indikator titik (26 titik, aktif hijau `accent`) diletakkan di dalam kartu,
  di tengah ruang antara watermark dan tepi bawah.
- Tombol `Selesai` menutup mode edit; pilihan background tetap menempel sampai
  tombol Kembali ditekan.
- Latar di dalam `RepaintBoundary`, jadi Simpan/Bagikan ikut membawa background.

Sumber data latar memakai enum share card (`ShareCardBackdrop`,
`ShareCardGradient`) agar tidak ada aset/palet baru.

---

## 6. Aksesibilitas & gerak

- Label semantik per tile: `<judul>, <keterangan>`; hanya trofi tercapai yang
  ditandai `button`.
- Status tidak hanya dibedakan warna: selalu ada kata `Tercapai` / `n lagi`.
- Ukuran teks kecil minimal `muted`; `faint` hanya untuk chevron dekoratif.
- Reveal menghormati `MediaQuery.disableAnimations`.
- Indikator titik background belum punya label semantik; navigasi utamanya tetap
  swipe (belum ada alternatif tombol).

---

## 7. Ketergantungan backend

Milestone **Free** dan membutuhkan agregat seumur hidup yang tidak tersedia di
endpoint analytics (Pro). Kontrak lengkap, definisi hitung, kode koleksi langka,
dan acceptance checklist ada di `docs/backend-milestone-spec.md`.

Ringkasnya, mobile hanya butuh `GET /api/v1/milestones` dengan:

| Field | Dipakai untuk |
| --- | --- |
| `juzCompleted`, `completedJuz` | Rak Juz, skor lencana tertinggi, peta 30 juz Pro |
| `schedulesCompleted` | Rak Kegiatan + halaman Kegiatan |
| `khatamCount` | Rak Khatam |
| `currentStreakDays` | Rak Istiqamah |
| `specialUnlocked[].code` | Rak Koleksi Langka |

Sampai endpoint tersedia, aplikasi memakai angka dummy di `milestone_demo.dart`.

## 8. Integrasi state (tahap berikutnya)

1. `MilestoneProgress` entity + repository + `GetMilestones` usecase + cubit di
   `lib/features/milestone/`.
2. `settings_page.dart` dan `milestone_page.dart` membaca satu state yang sama
   (jangan fetch dua kali); parameter widget tetap presentational.
3. Hapus `milestone_demo.dart` setelah state tersambung.
4. Tidak ada BLoC/usecase yang dipanggil langsung dari widget selain lewat cubit.

---

## 9. Yang tidak dibangun

- Papan peringkat, perbandingan pengguna, angka yang memeringkat
  (`BR-NOTIF-11`).
- Penghitung "berapa yang terlewat" (`BR-NOTIF-3`).
- Lencana berbasis durasi/jumlah ayat/jumlah sesi.
- Streak sebagai pengganti milestone (dipakai sebagai satu sumbu, bukan hukuman).
- Menyimpan status trofi permanen di perangkat.
- Pro gating untuk Edit background kartu share (dibatalkan; lihat §5.5).

---

## 10. Risiko & pertanyaan terbuka

1. **Katalog 43 trofi hardcoded**: menambah lencana berarti rilis aplikasi dan
   memperbarui dokumen ini + test. Kode koleksi langka di `docs/backend-milestone-spec.md`
   harus tetap sinkron dengan judul di katalog.
2. **Indikator titik background** belum punya alternatif non-swipe untuk
   aksesibilitas.
3. **Dua lencana Khatam** (`Khatam` 30 juz dan `Khatam ke-1`) bisa muncul
   bersamaan; itu disengaja, jangan digabung. Demikian juga `Khatam Ramadan 2027`
   dan `Ramadan 2027` adalah lencana berbeda (khatam penuh vs sekadar aktif).
4. **Angka dummy harus dihapus** dari `milestone_demo.dart` begitu state server
   tersambung, agar tidak ada dua sumber kebenaran.