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
| Juz | 7 (1,5,10,15,20,25,30) | `TrophyShape.juz` (`juzLevel` 1–7): pembatas mushaf → kartus → rub-el-hizb → shamsa → mushaf terbuka 30 juz | Selesai di Fase 1; tiap level unik, `juz_30` ("Khatam 30 juz") terpisah tegas dari `khatam_1` |
| Activity | 17 (1–1000) | `TrophyShape.activity` (`activityLevel` 1–17): kartu jadwal → folio berjilid → kitab jadwal emas → kitab jadwal tilawah terbuka 1000 | Selesai di Fase 3A; ke-17 level unik tanpa meminjam default tier maupun `tripleCrown` |
| Streak | 7 (10–100) | default per tier (`shield`, `octagon`, `rosette`, `star`) & `tripleCrown` (100) | Menyusul di Fase 3B; masih ada kembar di 20/30, 40/50, dan `streak_100` |
| Khatam | 10 (1–10) | `khatamCrown` emas, jumlah mahkota = N | Selesai di PR #170 (menunggu merge) |
| Special | 7 | `pioneerMedallion`, `ketupatKhatam`, `dawnHorizon`, `nightLantern`, `ketupat`, `supporterGem`, `sovereign` (dipoles halus) | Selesai di Fase 2 untuk 4 redesain (`supporterGem` menggantikan `supporterRibbon` sesuai koreksi CEO) + ketupat + polish halus Anggota Pro/`sovereign` (bentuk tetap koin fluted bezel + laurel + crown) |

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

## Fase 1 — Juz 1–30 (prioritas tertinggi) — SELESAI

- [x] Identitas khas keluarga Juz (`TrophyShape.juz` + `juzLevel` 1–7) dengan
  siluet dan ornamen bertahap dari pembatas mushaf (`juz_1`, `juz_5`), plak
  lengkung + mushaf mini (`juz_10`), kartus 4-kelopak (`juz_15`), rub-el-hizb
  (`juz_20`), hingga shamsa 12-kelopak ber-laurel (`juz_25`) — tidak lagi
  memakai bentuk bawaan tier (`shield`/`octagon`/`rosette`/`star`/`crown`).
- [x] **`juz_30` redesain khusus** "Al-Qur'an lengkap 30 juz": medali zamrud
  berbingkai rub-el-hizb emas 24K + motif mushaf terbuka + bintang puncak
  (tanpa mahkota) + plak angka `30`, terpisah tegas dari `khatam_1`.
- [x] Teks UI diperjelas: label `'30 juz'` dan title `'Khatam 30 juz'`
  (key l10n baru `milestoneTitleJuzKhatam` id/en: `"Khatam 30 juz"` /
  `"30-juz Khatam"`), code server `juz_1`..`juz_30` tetap.
- [x] `juzLevel` diteruskan di seluruh permukaan (`MilestoneTrophyTile`,
  `MilestonePreviewCard`, `TrophyRevealDialog`/`TrophyRevealBadge` + radiance
  mythic/legendary, `TodayScheduleHeroCard`, `OnboardingIntroPage`).
- [x] Inventaris dan guardrail test diperbarui (`badge_guardrail_test.dart`,
  `milestone_trophy_test.dart`, `trophy_badge_test.dart`).

## Fase 2 — Special trophies — SELESAI

- [x] **Perintis Qurafy** (`pioneer_qurafy`): bentuk custom `pioneerMedallion`
  berupa medali kompas-barok perunggu-emas berujung pita zamrud, bintang
  perintis puncak, dan sumur kameo porselen yang membingkai `assets/logo.png`
  secara elegan (tidak lagi logo polos di atas `shamsa` generik).
- [x] **Penjaga Fajar** (`dawn_guard`): bentuk custom `dawnHorizon` berupa
  jendela cakrawala berbingkai emas-mawar dengan matahari terbit bersinar
  lembut, bulan sabit tipis fajar, dan bantalan awan hangat.
- [x] **Penjaga Malam** (`night_guard`): bentuk custom `nightLantern` berupa
  lentera malam membulat bergantung dengan cahaya lilin hangat, bulan sabit,
  dan bintang pada palet malam tenang yang tetap jelas saat terkunci.
- [x] **Pendukung Qurafy** (`supporter_qurafy`): bentuk custom `supporterGem`
  (menggantikan `supporterRibbon` yang dihapus sesuai koreksi CEO) — kembali ke
  konsep permata emas + ikon `LucideIcons.heartHandshake` yang dipoles bergaya
  emerald-cut berfaset 8 sisi dengan bingkai bezel bercakar, meja tengah kontras,
  dan kilau bintang adaptif. Halaman `Dukung Qurafy` (`SupportQurafyPage`) kini
  memakai `TrophyBadge` bersama sehingga tampil identik di seluruh permukaan.
- [x] **Anggota Pro** (`first_pro_member`): **dipoles halus** sesuai arahan CEO dengan **mempertahankan siluet & identitas inti** `sovereign` (koin emas 24K ber-bezel fluted + cincin relief bertingkat + untaian laurel + ikon `LucideIcons.crown` di tengah, tier `legendary`, label `'Pro'`, judul `'Anggota Pro'` tetap). Peningkatan mencakup ukiran alur bezel 20-gelombang, gradasi/bevel emas, sumur medali kontras untuk mahkota tengah, daun laurel berpasangan + kait bawah, kilau bintang adaptif light/dark, serta kondisi locked light/dark yang lebih rapi di 48–64 px. Rel badge di `OnboardingIntroPage` kini juga memakai `TrophyBadge` (`first_pro_member`), radiance legendary tetap dipertahankan.
- [x] **Khatam Ramadan** & **Ramadan** (`ketupatKhatam` / `ketupat`):
  dipertahankan utuh apa adanya.
- [x] Radiance di `TrophyRevealDialog` / `TrophyRevealBadge` disesuaikan tier
  (epic fajar/malam, mythic perintis, legendary pendukung/pro) dan konsisten
  di reveal, share card, hero card, serta onboarding intro.
- [x] Inventaris dan guardrail test diperbarui (`docs/milestone-badge-inventory.md`,
  `badge_guardrail_test.dart`, `milestone_trophy_test.dart`,
  `trophy_badge_test.dart`).

## Fase 3 — Activity & Streak

### Fase 3A — Activity (17 badge jadwal) — SELESAI

- [x] Identitas khas keluarga Activity (`TrophyShape.activity` + `activityLevel`
  1–17) bertema lembar hingga kitab jadwal tilawah yang tumbuh ornamennya per
  tahap: 1/10/25/50/75 (awal — kartu jadwal, cincin pengikat 1–3, lipatan sudut,
  tumpukan lembar, tab indeks, sudut serong + segel centang), 100/150/200
  (menengah — folio berkubah, plak berlekuk, jilid spiral 4 cincin), 250/300
  (atas — folio bahu berlekuk & kitab sudut kuping berbingkai emas + pita),
  400–900 (puncak — plak zamrud laurel, folio emas, kitab bahu bertingkat jam
  tilawah, pita kembar, sayap halaman, sinar latar). Tidak ada lagi yang memakai
  bentuk bawaan tier maupun meminjam bentuk keluarga lain.
- [x] **`activity_1000` redesain puncak khas Activity** (bukan `tripleCrown`/
  mahkota): bingkai kitab jadwal agung emas 24K beralas zamrud gelap + kitab
  jadwal tilawah terbuka (3 baris centang zamrud & emblem jam tilawah) + segel
  centang-bintang puncak + pita kembar + plak angka `1000` kontras, terbaca di
  48–64 px pada mode terang/gelap dan achieved/locked. Code server
  `activity_1`..`activity_1000`, label, judul, dan deskripsi tetap.
- [x] `activityLevel` diteruskan di seluruh call site `TrophyBadge`
  (`MilestoneTrophyTile`, `MilestonePreviewCard`, `TrophyRevealDialog`/
  `TrophyRevealBadge`, `TodayScheduleHeroCard`, `OnboardingIntroPage`,
  `SupportQurafyPage`).
- [x] Inventaris dan guardrail/unit/widget test diperbarui
  (`docs/milestone-badge-inventory.md`, `badge_guardrail_test.dart`,
  `milestone_trophy_test.dart`, `trophy_badge_test.dart`).

### Fase 3B — Streak (7 badge istiqamah) — MENYUSUL

**Masalah:** 7 badge streak masih memakai bentuk bawaan tier (`shield`, `octagon`
kembar di 20/30, `rosette` kembar di 40/50, `star` di 75) dan `streak_100`
masih meminjam `tripleCrown` warisan Khatam.

**Rancangan streak:**
- Bentuk khas api/bintang istiqamah yang menyala bertambah sesuai level
  (`streak_10`..`streak_100`); pastikan tiap level unik dan `streak_100` tidak
  memakai `tripleCrown`/mahkota keluarga Khatam.

**Acceptance:** tidak ada badge streak yang identik bentuknya dengan keluarga
lain atau kembar antar level; semua level terbaca di 48 px; guardrail + analyze
+ test milestone lulus.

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
