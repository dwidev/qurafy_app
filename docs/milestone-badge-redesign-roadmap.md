# Roadmap Redesign Badge Milestone (Pencapaian)

Status per 18 Des 2026. Dokumen ini merencanakan redesign badge milestone
selain yang sudah selesai: koleksi Ramadan ketupat (PR #169) dan Khatam 1–10
emas bermahkota (PR #170, stack di atas #169). Perubahan grid Koleksi Langka
jadi 3 kolom ada di PR #171. Fase 0 (inventaris + guardrail non-golden) sudah
dikerjakan di PR terpisah yang di-stack di atas #171; lihat
`docs/milestone-badge-inventory.md`.

## Prinsip desain

- Bahasa visual "lucu + elegant": bentuk custom yang mudah dikenali di 48–64 px,
  detail kecil (kilau, anyaman, ornamen) yang tidak hilang saat diperkecil.
- Tiap keluarga badge punya identitas bentuk sendiri; tier mengatur warna,
  kilau, dan intensitas — bukan satu-satunya pembeda bentuk.
- Emas disimpan sebagai sinyal pencapaian puncak; hindari dua badge berbeda
  yang terlihat hampir identik (mis. `juz_30` vs `khatam_1`,
  `activity_1000` vs `khatam_10`).
- Konsisten di semua permukaan: kartu Pencapaian Pengaturan, halaman Pencapaian
  (grid), milestone activity page, dialog reveal, share card, onboarding intro.
- Aman untuk locked/achieved, light/dark, ukuran 48/64/168 px, layar 320 dp,
  text scale 1.3.
- Code server (`code` pada `MilestoneTrophy`) tidak berubah tanpa koordinasi
  backend; redesign murni visual/label/deskripsi UI.

## Kondisi sekarang

| Keluarga | Jumlah | Bentuk sekarang | Catatan |
|---|---|---|---|
| Juz | 7 (1,5,10,15,20,25,30) | default per tier; 25 bintang, 30 mahkota | Banyak bentuk kembar (1 & 5 perisai; 10 & 15 oktagon); `juz_30` "Khatam" bentrok visual dengan `khatam_1` |
| Activity | 17 (1–1000) | 1–75 perisai common; 100 oktagon; 150/200 oktagon; 250/300 rosette; 400 bintang; 500 mahkota; 600 dome; 700 mihrab; 800 lantern; 900 shamsa; 1000 tripleCrown | Bentuk legendary campur; `activity_1000` meminjam tripleCrown milik keluarga Khatam |
| Streak | 5 (10–100) | default per tier (perlu dicek detail) | Berpotensi kembar di beberapa level |
| Khatam | 10 (1–10) | `khatamCrown` emas, jumlah mahkota = N | Selesai di PR #170 (menunggu merge) |
| Special | 7 | ketupat & ketupatKhatam (Ramadan), lantern/mihrab/gem generik, Perintis pakai `assets/logo.png` | Perlu penyatuan bahasa visual; Perintis paling tidak konsisten |

## Fase 0 — Fondasi & guardrail (1 PR kecil, sebelum redesign massal) — SELESAI

- [x] Guardrail render semua 48 badge di 48 px, light/dark, achieved/locked,
  tanpa exception/overflow (`test/features/milestone/badge_guardrail_test.dart`)
  plus cek code unik dan jumlah keluarga. Golden PNG matrix sengaja tidak
  di-commit pada Fase 0 agar CI ringan; QA visual manual oleh CEO.
- [x] Inventaris `TrophyShape` dan mapping tier→bentuk di
  `docs/milestone-badge-inventory.md`, termasuk daftar overlap dan aturan
  shape tidak dipinjam antar keluarga.
- [x] Dummy preview di worktree utama tidak ikut commit (Fase 0 dikerjakan di
  worktree terpisah).

## Fase 1 — Juz 1–30 (prioritas tertinggi)

**Masalah:** tangga juz paling sering dilihat pengguna (progres utama), tetapi
bentuknya paling generik; `juz_30` bentrok dengan `khatam_1`.

**Rancangan:**
- Identitas keluarga "juz": bingkai/ornamen bertambah seiring level (mis.
  bintang kecil, lengkungan, medali), atau seri bentuk bertahap yang jelas
  bedanya dari perisai activity/streak.
- Tentukan perlakuan level: 1/5 (awal), 10/15 (tengah), 20/25 (atas), 30
  (puncak).
- **`juz_30` redesain khusus** "Al-Qur'an lengkap 30 juz" (motif mushaf/kitab
  atau bintang 30) — jangan lagi mahkota emas yang sama dengan `khatam_1`.
- Label/teks: `juz_30` tetap "Khatam" atau pertimbangkan "30 juz / Khatam
  pertama" agar tidak rancu dengan "Khatam ke-1"; perubahan teks mengikuti
  l10n dan dicek ke pengguna.

**Acceptance:** 7 badge juz unik, terbaca 48 px, `juz_30` ≠ `khatam_1` secara
visual, golden test + analyze + test milestone lulus.

**Estimasi:** 1 task agy + 1 PR.

## Fase 2 — Special trophies

**Masalah:** Perintis memakai logo aset; Fajar/Malam/Pendukung memakai ikon
Lucide generik di bentuk yang sama dengan keluarga lain; ingin terasa
"koleksi langka" yang istimewa.

**Rancangan:**
- **Perintis Qurafy** (`pioneer_qurafy`): bingkai custom (bukan logo polos)
  dengan aksen emas/perunggu, tetap memuat identitas logo Qurafy.
- **Penjaga Fajar** (`dawn_guard`): cakrawala + matahari terbit + bulan sabit,
  warna fajar hangat.
- **Penjaga Malam** (`night_guard`): lentera + bintang, palette malam tenang.
- **Pendukung Qurafy** (`supporter_qurafy`): pita/hati/medali custom, nuansa
  apresiasi hangat.
- **Khatam Ramadan** & **Ramadan**: sudah selesai (ketupat); pertahankan.
- **First Pro Member** (`first_pro_member`): cek jika muncul di UI; samakan
  bahasa visual jika perlu.
- Pastikan urutan grid 3 kolom Koleksi Langka rapi untuk caption panjang.

**Acceptance:** semua badge special punya siluet custom yang berbeda dari
keluarga juz/activity/streak/khatam; golden test; tidak ada aset logo polos
tanpa bingkai.

**Estimasi:** 1–2 task agy + 1 PR.

## Fase 3 — Activity & Streak

**Masalah:** 17 badge activity banyak yang kembar; puncak legendary meminjam
bentuk keluarga lain; streak kemungkinan sama.

**Rancangan activity:**
- Kelompokkan tangga: 1/10/25/50/75 (awal), 100/150/200 (menengah), 250/300
  (atas), 400–1000 (legendary).
- Buat bentuk khas "jadwal/tilawah" yang bertambah ornamennya; hindari
  `tripleCrown` di `activity_1000` — ganti ikon puncak khusus activity.
- Evaluasi apakah 17 item perlu tetap semua di grid atau ada yang digabung
  (perubahan katalog target/code hanya jika disepakati; code server tetap).

**Rancangan streak:**
- Bentuk khas api/bintang yang menyala bertambah sesuai level; pastikan 10–100
  tidak sekadar beda angka.

**Acceptance:** tidak ada badge activity/streak yang identik bentuknya dengan
keluarga lain; semua level terbaca di 48 px; golden test + analyze + test
milestone lulus.

**Estimasi:** 1–2 task agy + 1 PR (bisa dipecah activity dan streak).

## Fase 4 — Hierarki warna, reveal, share card, QA

- Review hierarki warna: emas khusus Khatam/puncak, legendary lain punya aksen
  pembeda (mis. emas + zamrud/langit) bila perlu.
- Pastikan `trophy_reveal_dialog`, share card, onboarding intro, dan hero
  menampilkan varian baru dengan benar (radiance per tier/shape).
- QA visual di device (light/dark, locked/achieved, 320 dp, 1.3× text).
- Perbarui dokumentasi `design-inventory.md`/spec milestone bila ada.

## Backlog / belum diputuskan

- Apakah badge legendary non-Khatam tetap emas atau diberi aksen berbeda.
- Apakah `activity_1000` dipertahankan sebagai target atau diganti ambang lain.
- Apakah perlu animasi kilau/parallax saat reveal (di luar scope awal).
- Apakah katalog juz ditambah (mis. 2, 3, 4 juz) atau tetap 7 titik.

## Urutan eksekusi & ketergantungan

1. Merge PR #169 (ketupat Ramadan), lalu PR #170 (Khatam emas), lalu PR grid
   3 kolom Koleksi Langka.
2. Fase 0 golden guardrail.
3. Fase 1 Juz (prioritas produk utama).
4. Fase 2 Special.
5. Fase 3 Activity/Streak.
6. Fase 4 polish & QA.

Setiap fase satu PR ke `release/v1.0.0`, tanpa merge/tag oleh Wajh; desain
dikerjakan agy (Antigravity CLI, model Gemini Neon) dan direview visual oleh
CEO sebelum lanjut fase berikutnya.
