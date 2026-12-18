# Inventaris Badge Milestone

Status per 18 Des 2026 (final pasca Fase 4), sinkron dengan `kAllTrophies` (48 trofi) di
`lib/features/milestone/domain/entities/milestone_trophy.dart`.

Dokumen ini mencatat kondisi final seluruh 5 keluarga trofi (Juz, Activity, Khatam, Streak, Special), bentuk efektif yang dipakai, kepemilikan bentuk per keluarga, verifikasi hierarki warna & call site, serta catatan QA final Fase 4. **Aturan: `TrophyShape` tidak boleh dipinjam antar keluarga.** Bentuk generik bawaan tier (`shield`, `octagon`, `rosette`, `star`) hanya dipakai oleh keluarga Streak (dengan polesan halus aktif saat `streakLevel != null`, sementara pemanggilan generik tanpa `streakLevel` tetap utuh untuk fallback/test); seluruh shape warisan (`crown`, `tripleCrown`, `dome`, `mihrab`, `lantern`, `shamsa`, `gem`, `gate`, `celestial`, `crescent`) tidak lagi dipakai trofi katalog maupun permukaan UI mana pun (pengecualian tunggal `sovereign` yang dipoles halus khusus untuk `first_pro_member`).

## Ringkasan keluarga

| Keluarga | Konstanta | Jumlah | Bentuk efektif saat ini |
|---|---|---|---|
| Juz | `kJuzTrophies` | 7 | `juz` semua (1–30), `juzLevel` = 1–7 (pembatas mushaf -> kartus -> rub-el-hizb -> shamsa -> mushaf terbuka 30) |
| Activity | `kActivityTrophies` | 17 | `activity` semua (1–1000), `activityLevel` = 1–17 (kartu jadwal -> folio berjilid -> kitab jadwal emas -> kitab jadwal tilawah terbuka 1000) |
| Khatam | `kKhatamTrophies` | 10 | `khatamCrown` semua (1-10), `crownCount` = N |
| Streak | `kStreakTrophies` | 7 | `shield` (10), `octagon` (20/30 terpisah ornamen), `rosette` (40/50 terpisah ornamen), `star` (75), `streakRadiant` (100); seluruhnya `streakLevel` = 1–7 terpoles halus |
| Special | `kSpecialTrophies` | 7 | `pioneerMedallion`, `ketupatKhatam`, `dawnHorizon`, `nightLantern`, `ketupat`, `supporterGem`, `sovereign` (seluruhnya unik) |
| **Total** | `kAllTrophies` | **48** | |

Default tier -> bentuk: `common` -> `shield`, `rare` -> `octagon`,
`epic` -> `rosette`, `mythic` -> `star`, `legendary` -> `crown`.
Pada katalog aktif, `khatamCrown` khusus keluarga Khatam, `juz` khusus keluarga
Juz, `activity` khusus keluarga Activity, dan keluarga Streak memiliki eksklusif
`shield`, `octagon`, `rosette`, `star` (terpoles halus melalui `streakLevel` 1–6)
serta `streakRadiant` (`streakLevel: 7`) tanpa memakai `tripleCrown`.

## Tabel semua trofi

| Code | Keluarga | Target | Tier | TrophyShape (deklarasi) | Bentuk efektif | Label | Title |
|---|---|---|---|---|---|---|---|
| `juz_1` | Juz | 1 | common | `juz` (`juzLevel: 1`) | `juz` (level 1, pembatas mushaf) | `1` | 1 juz |
| `juz_5` | Juz | 5 | common | `juz` (`juzLevel: 2`) | `juz` (level 2, pembatas berlekuk + rumbai) | `5` | 5 juz |
| `juz_10` | Juz | 10 | rare | `juz` (`juzLevel: 3`) | `juz` (level 3, plak lengkung + mushaf mini) | `10` | 10 juz |
| `juz_15` | Juz | 15 | rare | `juz` (`juzLevel: 4`) | `juz` (level 4, kartus 4-kelopak + pita) | `15` | 15 juz |
| `juz_20` | Juz | 20 | epic | `juz` (`juzLevel: 5`) | `juz` (level 5, rub-el-hizb + pita tengah) | `20` | 20 juz |
| `juz_25` | Juz | 25 | mythic | `juz` (`juzLevel: 6`) | `juz` (level 6, shamsa 12-kelopak + laurel) | `25` | 25 juz |
| `juz_30` | Juz | 30 | legendary | `juz` (`juzLevel: 7`) | `juz` (level 7, rub-el-hizb zamrud-emas + mushaf terbuka + plak 30) | `30 juz` | Khatam 30 juz |
| `activity_1` | Activity | 1 | common | `activity` (`activityLevel: 1`) | `activity` (level 1, kartu jadwal 1 cincin + centang sudut) | `1` | 1 jadwal |
| `activity_10` | Activity | 10 | common | `activity` (`activityLevel: 2`) | `activity` (level 2, kartu jadwal 2 cincin + lipatan sudut + 3 titik) | `10` | 10 jadwal |
| `activity_25` | Activity | 25 | common | `activity` (`activityLevel: 3`) | `activity` (level 3, kartu jadwal tumpuk 2 lembar + centang kepala) | `25` | 25 jadwal |
| `activity_50` | Activity | 50 | common | `activity` (`activityLevel: 4`) | `activity` (level 4, kartu jadwal 3 cincin + tab indeks kanan + pil centang) | `50` | 50 jadwal |
| `activity_75` | Activity | 75 | common | `activity` (`activityLevel: 5`) | `activity` (level 5, papan jadwal sudut serong + 2 tab + tumpuk 3 lembar + segel centang) | `75` | 75 jadwal |
| `activity_100` | Activity | 100 | rare | `activity` (`activityLevel: 6`) | `activity` (level 6, folio jadwal berkubah + titik kalender + segel centang sudut bawah) | `100` | 100 jadwal |
| `activity_150` | Activity | 150 | rare | `activity` (`activityLevel: 7`) | `activity` (level 7, plak jadwal berlekuk + tab kembar + segel centang & bintang apit) | `150` | 150 jadwal |
| `activity_200` | Activity | 200 | rare | `activity` (`activityLevel: 8`) | `activity` (level 8, buku jadwal 4 cincin spiral + lembar bawah + segel centang bawah) | `200` | 200 jadwal |
| `activity_250` | Activity | 250 | epic | `activity` (`activityLevel: 9`) | `activity` (level 9, folio berlekuk bahu + pita kiri + segel centang emas) | `250` | 250 jadwal |
| `activity_300` | Activity | 300 | epic | `activity` (`activityLevel: 10`) | `activity` (level 10, kitab jadwal kuping sudut + pita kembar + siku emas + bintang apit) | `300` | 300 jadwal |
| `activity_400` | Activity | 400 | mythic | `activity` (`activityLevel: 11`) | `activity` (level 11, plak jadwal zamrud + ketupat centang puncak + laurel mint) | `400` | 400 jadwal |
| `activity_500` | Activity | 500 | legendary | `activity` (`activityLevel: 12`) | `activity` (level 12, folio jadwal emas 24K + 2 cincin + segel centang zamrud bawah) | `500` | 500 jadwal |
| `activity_600` | Activity | 600 | legendary | `activity` (`activityLevel: 13`) | `activity` (level 13, kitab jadwal bahu bertingkat emas + tab zamrud + emblem jam tilawah) | `600` | 600 jadwal |
| `activity_700` | Activity | 700 | legendary | `activity` (`activityLevel: 14`) | `activity` (level 14, kitab jadwal emas 3 cincin + pita kembar zamrud + 3 mutiara bawah) | `700` | 700 jadwal |
| `activity_800` | Activity | 800 | legendary | `activity` (`activityLevel: 15`) | `activity` (level 15, folio emas bersayap halaman + bintang puncak + laurel bawah) | `800` | 800 jadwal |
| `activity_900` | Activity | 900 | legendary | `activity` (`activityLevel: 16`) | `activity` (level 16, kitab jadwal emas 4 cincin + sinar latar 12 + jam tilawah & laurel) | `900` | 900 jadwal |
| `activity_1000` | Activity | 1000 | legendary | `activity` (`activityLevel: 17`) | `activity` (level 17, kitab jadwal tilawah agung terbuka + centang & jam + plak 1000) | `1000` | 1000 jadwal |
| `khatam_1` | Khatam | 1 | legendary | `khatamCrown` | `khatamCrown` | `Ke-1` | Khatam ke-1 |
| `khatam_2` | Khatam | 2 | legendary | `khatamCrown` | `khatamCrown` | `Ke-2` | Khatam ke-2 |
| `khatam_3` | Khatam | 3 | legendary | `khatamCrown` | `khatamCrown` | `Ke-3` | Khatam ke-3 |
| `khatam_4` | Khatam | 4 | legendary | `khatamCrown` | `khatamCrown` | `Ke-4` | Khatam ke-4 |
| `khatam_5` | Khatam | 5 | legendary | `khatamCrown` | `khatamCrown` | `Ke-5` | Khatam ke-5 |
| `khatam_6` | Khatam | 6 | legendary | `khatamCrown` | `khatamCrown` | `Ke-6` | Khatam ke-6 |
| `khatam_7` | Khatam | 7 | legendary | `khatamCrown` | `khatamCrown` | `Ke-7` | Khatam ke-7 |
| `khatam_8` | Khatam | 8 | legendary | `khatamCrown` | `khatamCrown` | `Ke-8` | Khatam ke-8 |
| `khatam_9` | Khatam | 9 | legendary | `khatamCrown` | `khatamCrown` | `Ke-9` | Khatam ke-9 |
| `khatam_10` | Khatam | 10 | legendary | `khatamCrown` | `khatamCrown` | `Ke-10` | Khatam ke-10 |
| `streak_10` | Streak | 10 | common | `shield` (`streakLevel: 1`) | `shield` (level 1, perisai slate poles halus + belah ketupat puncak + chevron bawah) | `10` | 10 hari streak |
| `streak_20` | Streak | 20 | rare | `octagon` (`streakLevel: 2`) | `octagon` (level 2, oktagon petrol berfaset + bingkai tunggal + puncak belah ketupat) | `20` | 20 hari streak |
| `streak_30` | Streak | 30 | rare | `octagon` (`streakLevel: 3`) | `octagon` (level 3, oktagon petrol bingkai ganda + 8 paku sudut + puncak 3 titik + chevron + kilau ganda) | `30` | 30 hari streak |
| `streak_40` | Streak | 40 | epic | `rosette` (`streakLevel: 4`) | `rosette` (level 4, roset anggur-emas 8 kelopak halus + sumur medali + bintang puncak tunggal) | `40` | 40 hari streak |
| `streak_50` | Streak | 50 | epic | `rosette` (`streakLevel: 5`) | `rosette` (level 5, roset anggur-emas + 8 mutiara kelopak + cincin ganda + 3 bintang puncak + laurel bawah tipis) | `50` | 50 hari streak |
| `streak_75` | Streak | 75 | mythic | `star` (`streakLevel: 6`) | `star` (level 6, bintang 8-sudut zamrud berfaset + sumur medali + 8 titik lembah + kilau mint) | `75` | 75 hari streak |
| `streak_100` | Streak | 100 | legendary | `streakRadiant` (`streakLevel: 7`) | `streakRadiant` (level 7, bintang istiqamah 12-sinar emas 24K + lidah api puncak + sumur medali + laurel bertingkat) | `100` | 100 hari streak |
| `pioneer_qurafy` | Special | 2026 | mythic | `pioneerMedallion` | `pioneerMedallion` (bingkai perunggu-emas + kameo logo Qurafy) | `2026` | Perintis Qurafy |
| `ramadan_khatam_2027` | Special | 2027 | legendary | `ketupatKhatam` | `ketupatKhatam` | `1448 H` | Khatam Ramadan 1448 H |
| `dawn_guard` | Special | 1 | epic | `dawnHorizon` | `dawnHorizon` (cakrawala matahari terbit + sabit tipis + awan fajar) | `Fajar` | Penjaga Fajar |
| `night_guard` | Special | 1 | epic | `nightLantern` | `nightLantern` (lentera malam + bulan sabit + bintang) | `Malam` | Penjaga Malam |
| `ramadan_presence_2027` | Special | 2027 | rare | `ketupat` | `ketupat` | `1448 H` | Ramadan 1448 H |
| `supporter_qurafy` | Special | 1 | legendary | `supporterGem` | `supporterGem` (permata emas emerald-cut berfaset + bezel bercakar + ikon `heartHandshake` di tengah) | `Pendukung` | Pendukung Qurafy |
| `first_pro_member` | Special | 1 | legendary | `sovereign` | `sovereign` (dipoles halus: koin emas fluted bezel 20-alur + cincin relief bertingkat + untaian laurel berpasangan + mahkota tengah `crown`, siluet & identitas inti tetap) | `Pro` | Anggota Pro |

## Kepemilikan bentuk

| Bentuk | Pemilik sah | Pemakaian saat ini | Catatan |
|---|---|---|---|
| `juz` | **Juz saja** (Fase 1) | `juz_1` - `juz_30` | Siluet dan ornamen mushaf/rub-el-hizb bertingkat sesuai `juzLevel` 1–7; puncak `juz_30` zamrud-emas dengan mushaf terbuka + plak `30` (bukan mahkota) |
| `activity` | **Activity saja** (Fase 3A) | `activity_1` - `activity_1000` | Siluet dan ornamen lembar/kitab jadwal tilawah bertingkat sesuai `activityLevel` 1–17; puncak `activity_1000` kitab jadwal terbuka (daftar centang + jam tilawah) + segel centang-bintang + plak `1000` (tanpa mahkota) |
| `shield` | **Streak saja** (Fase 3B) | `streak_10` | Siluet perisai slate poles halus ala `sovereign` saat `streakLevel: 1`; bentuk generik tanpa `streakLevel` tetap utuh |
| `octagon` | **Streak saja** (Fase 3B) | `streak_20`, `streak_30` | Oktagon petrol terpoles halus; `streak_20` (`streakLevel: 2`) bingkai tunggal vs `streak_30` (`streakLevel: 3`) bingkai ganda ber-paku sudut + puncak 3 titik + chevron + kilau ganda |
| `rosette` | **Streak saja** (Fase 3B) | `streak_40`, `streak_50` | Roset anggur-emas 8 kelopak terpoles halus; `streak_40` (`streakLevel: 4`) bintang tunggal vs `streak_50` (`streakLevel: 5`) 8 mutiara kelopak + cincin ganda + 3 bintang puncak + laurel bawah tipis |
| `star` | **Streak saja** (Fase 3B) | `streak_75` | Bintang 8-sudut zamrud berfaset halus + sumur medali kontras + titik lembah (`streakLevel: 6`) |
| `streakRadiant` | **Streak puncak saja** (Fase 3B) | `streak_100` | Bintang istiqamah 12-sinar emas 24K + lidah api puncak + sumur medali emas + untaian laurel bertingkat + kilau adaptif (`streakLevel: 7`, menggantikan `tripleCrown`) |
| `crown` | default `legendary` (warisan) | belum dipakai trofi katalog | Tidak lagi dipakai trofi katalog; jangan dipinjam antar keluarga |
| `tripleCrown` | warisan Khatam (tidak boleh dipinjam lagi) | belum dipakai trofi katalog | `TripleCrownBadge`; tidak lagi dipakai `activity_1000` maupun `streak_100` |
| `khatamCrown` | **Khatam saja** (PR #170) | `khatam_1` - `khatam_10` | Emas, mahkota/ornamen mengikuti `crownCount` |
| `ketupat` | **Special Ramadan saja** (PR #169) | `ramadan_presence_2027` | Ketupat ceria |
| `ketupatKhatam` | **Special Ramadan saja** (PR #169) | `ramadan_khatam_2027` | Ketupat emas + bulan-bintang |
| `pioneerMedallion` | **Special saja** (Fase 2) | `pioneer_qurafy` | Medali bingkai perunggu-emas + pita zamrud + sumur kameo logo Qurafy |
| `dawnHorizon` | **Special saja** (Fase 2) | `dawn_guard` | Jendela cakrawala matahari terbit + sabit tipis + awan fajar hangat |
| `nightLantern` | **Special saja** (Fase 2) | `night_guard` | Lentera malam membulat bernyala hangat + bulan sabit & bintang tenang |
| `supporterGem` | **Special saja** (Fase 2, koreksi CEO) | `supporter_qurafy` | Permata emerald-cut emas berfaset + bezel bercakar + kilau + ikon `heartHandshake`; menggantikan `supporterRibbon` yang dihapus, dipakai bersama di Pencapaian & halaman Dukung Qurafy lewat `TrophyBadge` |
| `sovereign` | **Special Pro saja** (Fase 2, dipoles halus) | `first_pro_member` | Koin emas 24K ber-bezel bergelombang halus (*fluted bezel*) + cincin relief bertingkat + untaian laurel berpasangan + kait bawah + mahkota tengah (`LucideIcons.crown`) + kilau adaptif light/dark; bentuk & identitas inti dipertahankan, dipoles halus di Fase 2 sesuai arahan CEO, dipakai konsisten di semua permukaan milestone termasuk `OnboardingIntroPage` lewat `TrophyBadge` |
| `dome`, `mihrab`, `lantern`, `shamsa` | cadangan | belum dipakai trofi katalog | Tidak lagi dipakai Activity (Fase 3A) maupun Special (Fase 2) |
| `gem`, `gate`, `celestial`, `crescent` | cadangan | belum dipakai trofi katalog | Jangan dipinjam tanpa rencana keluarga |

## Duplikasi & overlap yang diketahui

Saat ini **tidak ada lagi duplikasi atau overlap bentuk di antara seluruh 48 trofi katalog**. Seluruh 5 keluarga (Juz, Activity, Khatam, Streak, Special) memiliki identitas bentuk dan pembeda level masing-masing tanpa saling meminjam shape maupun `tripleCrown` warisan.

*(Tuntas di Fase 1: overlap `juz_30` vs `khatam_1`, `juz_30` vs `activity_500`,
dan kembar bentuk bawaan tier pada keluarga Juz sudah dihapus seluruhnya.
Tuntas di Fase 2 (4 redesain + polish halus Anggota Pro/`sovereign` dengan bentuk tetap koin fluted bezel + laurel + crown): overlap Activity vs Special pada `mihrab`/`lantern`/`shamsa`,
penggunaan `gem` generik pada `supporter_qurafy` (kini `supporterGem` khusus berfaset + ikon `heartHandshake`, dan `supporterRibbon` dihapus), serta logo polos tanpa bingkai
pada `pioneer_qurafy` sudah dihapus; seluruh 7 lencana Special kini memiliki
bentuk custom unik masing-masing.
Tuntas di Fase 3A: seluruh 17 lencana Activity kini memakai `TrophyShape.activity`
dengan `activityLevel` 1–17 yang unik masing-masing; overlap `activity_1000` vs
`khatam_10` dan `activity_1000` vs `streak_100`, kembar default tier
(`shield`/`octagon`/`rosette`/`star`/`crown`) pada keluarga Activity, serta
pemakaian `dome`/`mihrab`/`lantern`/`shamsa` pada Activity sudah dihapus.
Tuntas di Fase 3B: seluruh 7 lencana Streak kini memiliki `streakLevel` unik 1–7
dengan polesan halus ala `sovereign`; kembar visual `streak_20` vs `streak_30`
(`octagon`) dan `streak_40` vs `streak_50` (`rosette`) dipecah secara halus lewat
lapisan bingkai, paku/mutiara kelopak, bintang puncak, dan laurel bawah; serta
overlap `streak_100` vs `khatam_10` (`tripleCrown`) dihapus dengan shape puncak
khas `streakRadiant`.)*

## Guardrail otomatis

`test/features/milestone/badge_guardrail_test.dart`:

- semua `kAllTrophies` punya `code` unik dan bisa dicari lewat
  `milestoneTrophyByCode`;
- jumlah keluarga tetap: Juz 7, Activity 17, Khatam 10, Streak 7, Special 7,
  total 48; `kKhatamTrophies` berurutan target 1-10 dengan `crownCount` 1-10;
- seluruh 7 lencana Juz memakai `TrophyShape.juz` dengan `juzLevel` unik 1–7,
  tidak meminjam shape milik Khatam/Special/Activity/warisan default, serta
  `juz_30` terpisah secara visual dan teks dari `khatam_1`;
- seluruh 17 lencana Activity memakai `TrophyShape.activity` dengan
  `activityLevel` unik 1–17 untuk target 1–1000, tidak memakai bentuk bawaan
  tier (`shield`/`octagon`/`rosette`/`star`/`crown`), `dome`/`mihrab`/`lantern`/`shamsa`,
  maupun shape keluarga lain (`khatamCrown`, `juz`, `ketupat`, `ketupatKhatam`,
  `sovereign`, `supporterGem`, `pioneerMedallion`, `dawnHorizon`, `nightLantern`,
  `tripleCrown`), serta `activity_1000` bukan `tripleCrown`/`khatamCrown`/`juz`/`crown`;
- seluruh 7 lencana Special memakai 7 `TrophyShape` unik masing-masing
  (`pioneerMedallion`, `ketupatKhatam`, `dawnHorizon`, `nightLantern`,
  `ketupat`, `supporterGem`, `sovereign`); tidak meminjam bentuk keluarga
  Juz/Khatam/Activity/Streak atau warisan default, `pioneer_qurafy` tetap
  membawa `imageAsset` di dalam bingkai medali custom, `supporter_qurafy`
  tetap memakai `supporterGem` + `LucideIcons.heartHandshake` secara konsisten
  di seluruh permukaan (termasuk `SupportQurafyPage`), dan `first_pro_member`
  tetap mempertahankan `sovereign` (legendary) + `LucideIcons.crown` + label
  `'Pro'` + judul `'Anggota Pro'` dengan polesan halus;
- seluruh 7 lencana Streak memiliki `streakLevel` unik 1–7 (`shield`, `octagon`,
  `rosette`, `star` terpoles halus untuk `streak_10`–`streak_75`, dan puncak
  `streakRadiant` untuk `streak_100`), `streak_20` != `streak_30` dan
  `streak_40` != `streak_50` secara konfigurasi level, `streak_100` tidak lagi
  memakai `tripleCrown`/`khatamCrown`/`juz`/`ketupat`/`sovereign`/`activity`/dll,
  serta shape `shield`/`octagon`/`rosette`/`star`/`streakRadiant` tidak dipakai
  keluarga katalog lain selain Streak;
- seluruh 48 badge dirender pada ukuran 48 px, `achieved` true/false, tema
  light/dark, tanpa exception/overflow;
- tidak ada satu pun shape warisan (`crown`, `tripleCrown`, `dome`, `mihrab`,
  `lantern`, `shamsa`, `gem`, `gate`, `celestial`, `crescent`) dipakai pada
  `kAllTrophies`, dan `sovereign` hanya dimiliki `first_pro_member`;
- seluruh 48 trofi tidak mengandung teks `'2027'` pada `label`, `title`,
  `description`, maupun l10n (`id` & `en`);
- penerusan parameter penuh `TrophyBadge` (`shape`, `icon`, `customLabel`,
  `imageAsset`, `crownCount`, `juzLevel`, `activityLevel`, `streakLevel`)
  diverifikasi lintas call site (`MilestoneTrophyTile`, `MilestonePreviewCard`,
  `TrophyRevealBadge`, `QfProMedalBadge`, `OnboardingIntroPage`);
- tata letak `MilestonePage`, `MilestonePreviewCard`, `TrophyRevealDialog`, dan
  `TrophyShareCard` bebas overflow pada layar `320 dp` + `textScale 1.3`.

## Catatan QA final (Fase 4)

- **Call site & permukaan Pro**: seluruh permukaan badge (`MilestonePage` /
  `MilestoneActivityPage` / `MilestoneTrophyTile`, `MilestonePreviewCard`,
  `TrophyRevealDialog` / `TrophyRevealBadge`, `TrophyShareCard`,
  `TodayScheduleHeroCard`, `OnboardingIntroPage`, `SupportQurafyPage`,
  `SubscriptionPlansPage`, `AnalyticsPaywallOverlay`, `ProfileCard`,
  `QfProMedalBadge`) sudah meneruskan parameter lengkap; dua slot `TrophyShape.crown`
  warisan di `OnboardingIntroPage` diganti ke `khatam_1` & `khatam_3` (`khatamCrown`),
  `customLabel` pada rel onboarding diselaraskan ke `trophy.customLabel`,
  `QfProMedalBadge` meneruskan seluruh metadata trofi Pro, dan kotak putar
  `SupportQurafyPage` diselaraskan ke rasio tepat `52:60`.
- **Hierarki warna legendary**: `khatamCrown` (emas 24K murni + anyaman + mahkota
  1–10 + plak perunggu gelap `Ke-N`) terpisah jelas dari `juz_30` (cakram & plak
  zamrud + mushaf terbuka), `activity_500`–`activity_1000` (kitab jadwal emas
  beraksen zamrud + kitab terbuka & plak zamrud `1000`), `streak_100` (bintang
  12-sinar + lidah api puncak), `ramadan_khatam_2027` (ketupat emas),
  `supporter_qurafy` (permata emerald-cut 8 sisi + `heartHandshake`), dan
  `first_pro_member` (koin fluted bezel + laurel + `crown`). Tidak diperlukan
  redesain warna tambahan.
- **Polish visual & 320 dp / 1.3× text**: diperbaiki simetri sinar horizontal
  pada `_RadiantBackdropPainter._drawSparkle` dan `_TrophyBadgePainter._drawSparkle`,
  skala posisi sparkle radiant mengikuti radius kanvas, siklus `_ambientController`
  saat berpindah lencana carousel, serta overflow `TrophyRevealDialog` &
  `TrophyShareCard` pada layar `320 dp` + `textScale 1.3`.

Golden PNG matrix sengaja tidak di-commit agar CI tetap ringan; QA visual akhir
pada perangkat fisik/emulator (48/64/168 px, light/dark, achieved/locked) tetap
dilakukan manual oleh CEO.
