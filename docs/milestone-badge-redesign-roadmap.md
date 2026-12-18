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
| Streak | 7 (10–100) | `shield`, `octagon`, `rosette`, `star` terpoles halus + puncak `streakRadiant` (`streakLevel` 1–7) | Selesai di Fase 3B; poles halus ala `sovereign`, kembar 20/30 & 40/50 dipecah halus, `streak_100` ganti `tripleCrown` jadi bintang istiqamah 12-sinar + api + laurel |
| Khatam | 10 (1–10) | `khatamCrown` emas, jumlah mahkota = N | Selesai di PR #170; rel onboarding ikut diselaraskan di Fase 4 |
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
- [x] **Anggota Pro** (`first_pro_member`): **dipoles halus** sesuai arahan CEO dengan **mempertahankan siluet & identitas inti** `sovereign` (koin emas 24K ber-bezel fluted + cincin relief bertingkat + untaian laurel + ikon `LucideIcons.crown` di tengah, tier `legendary`, label `'Pro'`, judul `'Anggota Pro'` tetap). Peningkatan mencakup ukiran alur bezel 20-gelombang, gradasi/bevel emas, sumur medali kontras untuk mahkota tengah, daun laurel berpasangan + kait bawah, kilau bintang adaptif light/dark, skala detail adaptif untuk ukuran kecil (16–30 px), serta kondisi locked light/dark yang lebih rapi di 48–64 px. Seluruh permukaan Qurafy Pro kini diselaraskan memakai `sovereign` bersama melalui `TrophyBadge` dan `QfProMedalBadge` (painter koin lama `_QfProMedalPainter` dihapus): banner medali Pro `SubscriptionPlansPage` (54 px), rel *start journey* `OnboardingIntroPage` (`first_pro_member`), paywall analitik `AnalyticsPaywallOverlay` (30 px), dan lencana profil Pengaturan (`ProfileCard`, 16 px); radiance legendary tetap dipertahankan.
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

### Fase 3B — Streak (7 badge istiqamah) — SELESAI

- [x] Polesan ringan ala `sovereign` Pro pada seluruh 7 lencana Streak
  (`streakLevel` 1–7) dengan tetap mempertahankan siluet ringan dasar untuk
  `streak_10`–`streak_75` (`shield`, `octagon`, `rosette`, `star`): gradasi
  berpahat, bevel rim metalik, garis relief dalam, kilau adaptif terang/gelap,
  serta kondisi terkunci monokrom yang tetap tajam di 48–64 px. Pemanggilan
  bentuk generik (`shield`/`octagon`/`rosette`/`star`) tanpa `streakLevel` tetap
  berjalan normal seperti semula.
- [x] Pemecahan kembar secara halus tanpa mengganti konsep dasar:
  - `streak_20` (`streakLevel: 2`) vs `streak_30` (`streakLevel: 3`) pada
    `octagon` rare dibedakan lewat bingkai dalam ganda ber-8 paku sudut, puncak
    tiga titik bintang, chevron bawah, dan kilau ganda pada `streak_30`.
  - `streak_40` (`streakLevel: 4`) vs `streak_50` (`streakLevel: 5`) pada
    `rosette` epic dibedakan lewat 8 mutiara emas pada kelopak, cincin ganda,
    tiga bintang puncak, serta untaian laurel bawah tipis pada `streak_50`.
- [x] **`streak_100` redesain puncak khas Istiqamah (`TrophyShape.streakRadiant`)**
  menggantikan `tripleCrown` warisan Khatam: bintang istiqamah 12-sinar emas 24K
  berfaset, lidah api istiqamah di puncak, sumur medali emas kontras untuk angka
  `100`, untaian laurel emas bertingkat, dan 3 kilau adaptif; tetap `tier:
  legendary`, `code: 'streak_100'`, label `'100'`, judul `'100 hari streak'`,
  dengan radiance legendary di `TrophyRevealDialog`.
- [x] `streakLevel` diteruskan di seluruh call site `TrophyBadge`
  (`MilestoneTrophyTile`, `MilestonePreviewCard`, `TrophyRevealDialog`/
  `TrophyRevealBadge`, `TodayScheduleHeroCard`, `OnboardingIntroPage`,
  `SupportQurafyPage`).
- [x] Inventaris dan guardrail/unit/widget test diperbarui
  (`docs/milestone-badge-inventory.md`, `badge_guardrail_test.dart`,
  `milestone_trophy_test.dart`, `trophy_badge_test.dart`).

## Fase 4 — Hierarki warna, reveal, share card, QA — SELESAI

- [x] **Audit seluruh call site & penerusan parameter**: diverifikasi lintas
  `MilestonePage` / `MilestoneActivityPage` / `MilestoneTrophyTile`,
  `MilestonePreviewCard`, `TrophyRevealDialog` / `TrophyRevealBadge`,
  `TrophyShareCard`, `TodayScheduleHeroCard`, `OnboardingIntroPage`,
  `SupportQurafyPage`, `SubscriptionPlansPage`, `AnalyticsPaywallOverlay`,
  `ProfileCard`, dan `QfProMedalBadge`.
  - Diperbaiki: dua lencana `TrophyShape.crown` warisan di rel
    `OnboardingIntroPage` diganti ke `khatam_1` dan `khatam_3` (`khatamCrown`),
    dan `customLabel` diselaraskan ke `trophy.customLabel`.
  - Diperbaiki: `QfProMedalBadge` kini meneruskan seluruh parameter opsional
    `TrophyBadge` dari `first_pro_member` (`customLabel`, `imageAsset`,
    `crownCount`, `juzLevel`, `activityLevel`, `streakLevel`).
  - Diperbaiki: kotak medali putar `_SpinningGoldMedal` di `SupportQurafyPage`
    diselaraskan ke rasio tepat `52:60` (`48 * 60 / 52`).
- [x] **Audit visual/teknis 48/64/168 px, 320 dp + textScale 1.3, reveal &
  share card**:
  - Diperbaiki: 7 overflow layout pada `TrophyRevealDialog` (baris aksi awal
    `Tutup | Bagikan` + lebar kartu adaptif <= `333 dp`) dan `TrophyShareCard`
    (header `PENCAPAIAN · 1448 H`, watermark footer, tombol kembali top bar,
    dan baris 4 tombol aksi bawah) saat layar `320 dp` + `textScale 1.3`.
  - Diperbaiki: titik ke-4 sinar horizontal pada `_RadiantBackdropPainter._drawSparkle`
    dan `_TrophyBadgePainter._drawSparkle` yang sebelumnya miring/tidak simetris,
    skala posisi sparkle terhadap radius radiant, serta penghentian
    `_ambientController` saat berpindah ke trofi non-radiant di carousel.
  - Terverifikasi: plak `Ke-N` (Khatam), plak `30` / judul `Khatam 30 juz`
    (`juz_30`), plak `1000` (`activity_1000`), dan ikon Pro (`sovereign`)
    menggunakan `FittedBox` dalam kotak presisi dengan kontras tinggi di mode
    terang/gelap dan achieved/locked.
- [x] **Audit hierarki warna, shape warisan, dan teks UI/l10n**:
  - Hierarki warna legendary sudah terpisah tegas tanpa perlu perubahan konsep:
    Khatam 1–10 memakai emas murni + mahkota + plak perunggu gelap; `juz_30`
    memakai cakram & plak zamrud + mushaf terbuka; `activity_500`–`1000`
    memakai kitab jadwal beraksen zamrud + plak zamrud `1000`; `streak_100`
    memakai bintang 12-sinar + lidah api; Special memakai ketupat, permata
    8-sisi `heartHandshake`, dan koin fluted `crown`.
  - Terverifikasi nol sisa teks `'2027'` di seluruh l10n (`id`/`en`) dan UI
    label/title/description (hanya kode server `ramadan_*_2027` yang dipertahankan).
  - Terverifikasi nol shape warisan (`crown`, `tripleCrown`, `dome`, `mihrab`,
    `lantern`, `shamsa`, `gem`, `gate`, `celestial`, `crescent`) dipakai di
    `kAllTrophies` maupun rel onboarding (pengecualian tunggal `sovereign`
    khusus `first_pro_member`).
- [x] **Guardrail test & dokumentasi diperbarui**:
  - Ditambahkan guardrail di `badge_guardrail_test.dart` (larangan shape
    warisan katalog, nol teks `2027` di semua label/title/description/l10n
    `id` & `en`, penerusan penuh parameter call site + `MilestonePreviewCard`
    320 dp / 1.3×), `milestone_page_test.dart` (reveal + share card 320 dp /
    1.3×), `onboarding_intro_page_test.dart` (tanpa `TrophyShape.crown`,
    memuat `khatam_1` & `khatam_3`), dan `qf_pro_badge_test.dart`.
  - `docs/milestone-badge-inventory.md` dan `docs/milestone-badge-redesign-roadmap.md`
    diselaraskan dengan kondisi final.
- **Sisa catatan QA manual untuk CEO (di device/emulator)**:
  - Cek visual berdampingan pada layar Pencapaian (light & dark, achieved &
    locked) untuk memastikan bobot kilau emas `khatam_1..10` vs `juz_30`,
    `activity_500..1000`, `streak_100`, `supporter_qurafy`, dan `first_pro_member`
    sudah sesuai selera akhir produk.
  - Cek visual animasi reveal + transisi kartu bagikan (mode edit latar foto &
    gradasi) pada perangkat berlayar sempit (`320–360 dp`) dengan skala teks
    sistem besar (`1.3×`).
  - Cek visual rel onboarding slide *start journey* (ketuk `khatam_1`,
    `khatam_3`, `first_pro_member`, dan `streak_*`) serta medali Pro pada
    `ProfileCard` (16 px), `AnalyticsPaywallOverlay` (30 px), dan
    `SubscriptionPlansPage` (54 px).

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
