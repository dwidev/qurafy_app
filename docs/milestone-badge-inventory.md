# Inventaris Badge Milestone

Status per 18 Des 2026, sinkron dengan `kAllTrophies` (48 trofi) di
`lib/features/milestone/domain/entities/milestone_trophy.dart`.

Dokumen ini mencatat semua trofi, bentuk efektif yang dipakai, kepemilikan
bentuk per keluarga, dan overlap yang diketahui (diperbarui pasca koreksi Fase 2:
redesign 5 lencana Special non-ketupat). **Aturan: `TrophyShape` tidak boleh
dipinjam antar keluarga.** Bentuk generik bawaan tier (`shield`, `octagon`,
`rosette`, `star`, `crown`) hanya warisan sementara sampai keluarga bersangkutan
punya bentuk khas di fase redesign.

## Ringkasan keluarga

| Keluarga | Konstanta | Jumlah | Bentuk efektif saat ini |
|---|---|---|---|
| Juz | `kJuzTrophies` | 7 | `juz` semua (1–30), `juzLevel` = 1–7 (pembatas mushaf -> kartus -> rub-el-hizb -> shamsa -> mushaf terbuka 30) |
| Activity | `kActivityTrophies` | 17 | default tier (`shield`, `octagon`, `rosette`), `star` (400), `crown` (500), `dome` (600), `mihrab` (700), `lantern` (800), `shamsa` (900), `tripleCrown` (1000) |
| Khatam | `kKhatamTrophies` | 10 | `khatamCrown` semua (1-10), `crownCount` = N |
| Streak | `kStreakTrophies` | 7 | default tier (`shield`, `octagon`, `rosette`), `star` (75), `tripleCrown` (100) |
| Special | `kSpecialTrophies` | 7 | `pioneerMedallion`, `ketupatKhatam`, `dawnHorizon`, `nightLantern`, `ketupat`, `supporterGem`, `sovereign` (seluruhnya unik) |
| **Total** | `kAllTrophies` | **48** | |

Default tier -> bentuk: `common` -> `shield`, `rare` -> `octagon`,
`epic` -> `rosette`, `mythic` -> `star`, `legendary` -> `crown`.
`khatamCrown` khusus keluarga Khatam dan `juz` khusus keluarga Juz; keduanya
tidak memakai bentuk bawaan tier.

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
| `activity_1` | Activity | 1 | common | default tier | `shield` | `1` | 1 jadwal |
| `activity_10` | Activity | 10 | common | default tier | `shield` | `10` | 10 jadwal |
| `activity_25` | Activity | 25 | common | default tier | `shield` | `25` | 25 jadwal |
| `activity_50` | Activity | 50 | common | default tier | `shield` | `50` | 50 jadwal |
| `activity_75` | Activity | 75 | common | default tier | `shield` | `75` | 75 jadwal |
| `activity_100` | Activity | 100 | rare | default tier | `octagon` | `100` | 100 jadwal |
| `activity_150` | Activity | 150 | rare | default tier | `octagon` | `150` | 150 jadwal |
| `activity_200` | Activity | 200 | rare | default tier | `octagon` | `200` | 200 jadwal |
| `activity_250` | Activity | 250 | epic | default tier | `rosette` | `250` | 250 jadwal |
| `activity_300` | Activity | 300 | epic | default tier | `rosette` | `300` | 300 jadwal |
| `activity_400` | Activity | 400 | mythic | `star` | `star` | `400` | 400 jadwal |
| `activity_500` | Activity | 500 | legendary | `crown` | `crown` | `500` | 500 jadwal |
| `activity_600` | Activity | 600 | legendary | `dome` | `dome` | `600` | 600 jadwal |
| `activity_700` | Activity | 700 | legendary | `mihrab` | `mihrab` | `700` | 700 jadwal |
| `activity_800` | Activity | 800 | legendary | `lantern` | `lantern` | `800` | 800 jadwal |
| `activity_900` | Activity | 900 | legendary | `shamsa` | `shamsa` | `900` | 900 jadwal |
| `activity_1000` | Activity | 1000 | legendary | `tripleCrown` | `tripleCrown` | `1000` | 1000 jadwal |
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
| `streak_10` | Streak | 10 | common | default tier | `shield` | `10` | 10 hari streak |
| `streak_20` | Streak | 20 | rare | default tier | `octagon` | `20` | 20 hari streak |
| `streak_30` | Streak | 30 | rare | default tier | `octagon` | `30` | 30 hari streak |
| `streak_40` | Streak | 40 | epic | default tier | `rosette` | `40` | 40 hari streak |
| `streak_50` | Streak | 50 | epic | default tier | `rosette` | `50` | 50 hari streak |
| `streak_75` | Streak | 75 | mythic | `star` | `star` | `75` | 75 hari streak |
| `streak_100` | Streak | 100 | legendary | `tripleCrown` | `tripleCrown` | `100` | 100 hari streak |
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
| `shield` | default `common` (sementara) | `activity_1/10/25/50/75`, `streak_10` | Belum ada identitas keluarga; ganti di Fase 3 |
| `octagon` | default `rare` (sementara) | `activity_100/150/200`, `streak_20`, `streak_30` | Belum ada identitas keluarga |
| `rosette` | default `epic` (sementara) | `activity_250/300`, `streak_40`, `streak_50` | Belum ada identitas keluarga |
| `star` | default `mythic` (sementara) | `activity_400`, `streak_75` | Belum ada identitas keluarga |
| `crown` | default `legendary` (sementara) | `activity_500` | Warisan; ganti di Fase 3 |
| `tripleCrown` | warisan Khatam (tidak boleh dipinjam lagi) | `activity_1000`, `streak_100` | `TripleCrownBadge`; lihat overlap di bawah |
| `khatamCrown` | **Khatam saja** (PR #170) | `khatam_1` - `khatam_10` | Emas, mahkota/ornamen mengikuti `crownCount` |
| `ketupat` | **Special Ramadan saja** (PR #169) | `ramadan_presence_2027` | Ketupat ceria |
| `ketupatKhatam` | **Special Ramadan saja** (PR #169) | `ramadan_khatam_2027` | Ketupat emas + bulan-bintang |
| `pioneerMedallion` | **Special saja** (Fase 2) | `pioneer_qurafy` | Medali bingkai perunggu-emas + pita zamrud + sumur kameo logo Qurafy |
| `dawnHorizon` | **Special saja** (Fase 2) | `dawn_guard` | Jendela cakrawala matahari terbit + sabit tipis + awan fajar hangat |
| `nightLantern` | **Special saja** (Fase 2) | `night_guard` | Lentera malam membulat bernyala hangat + bulan sabit & bintang tenang |
| `supporterGem` | **Special saja** (Fase 2, koreksi CEO) | `supporter_qurafy` | Permata emerald-cut emas berfaset + bezel bercakar + kilau + ikon `heartHandshake`; menggantikan `supporterRibbon` yang dihapus, dipakai bersama di Pencapaian & halaman Dukung Qurafy lewat `TrophyBadge` |
| `sovereign` | **Special Pro saja** (Fase 2, dipoles halus & diselaraskan lintas permukaan) | `first_pro_member` | Koin emas 24K ber-bezel bergelombang halus (*fluted bezel*) + cincin relief bertingkat + untaian laurel berpasangan + kait bawah + mahkota tengah (`LucideIcons.crown`) + kilau adaptif light/dark (skala detail adaptif: penuh di >= 34 px, ringkas tajam di 16–30 px); dipakai bersama di Pencapaian dan seluruh permukaan Qurafy Pro: `SubscriptionPlansPage` (banner medali Pro 54 px), `OnboardingIntroPage` (start journey rail 116 px), `AnalyticsPaywallOverlay` (paywall analitik 30 px), dan Pengaturan (`ProfileCard` 16 px) melalui `TrophyBadge` / `QfProMedalBadge` tanpa painter koin duplikat |
| `dome` | belum dimiliki keluarga | `activity_600` | Kandidat bentuk khas Activity (Fase 3) |
| `mihrab` | belum dimiliki keluarga | `activity_700` | Hanya Activity; tidak lagi dipakai Special (Fase 3) |
| `lantern` | belum dimiliki keluarga | `activity_800` | Hanya Activity; tidak lagi dipakai Special (Fase 3) |
| `shamsa` | belum dimiliki keluarga | `activity_900` | Hanya Activity; tidak lagi dipakai Special (Fase 3) |
| `gem`, `gate`, `celestial`, `crescent` | cadangan | belum dipakai trofi katalog | Jangan dipinjam tanpa rencana keluarga |

## Duplikasi & overlap yang diketahui

1. **`activity_1000` vs `khatam_10`**: keduanya tiga mahkota emas
   (`tripleCrown` vs `khatamCrown`); `tripleCrown` adalah bentuk warisan
   Khatam yang masih dipinjam `activity_1000` dan `streak_100`.
2. **`activity_1000` vs `streak_100`**: identik — sama-sama `tripleCrown`
   legendary, hanya beda angka (1000 vs 100).
3. **Kembar default per tier di dalam/antar keluarga Activity & Streak**:
   - `shield` common: `activity_1/10/25/50/75`, `streak_10`.
   - `octagon` rare: `activity_100/150/200`, `streak_20`, `streak_30`.
   - `rosette` epic: `activity_250/300`, `streak_40`, `streak_50`.
   - `star` mythic: `activity_400`, `streak_75`.

*(Tuntas di Fase 1: overlap `juz_30` vs `khatam_1`, `juz_30` vs `activity_500`,
dan kembar bentuk bawaan tier pada keluarga Juz sudah dihapus seluruhnya.
Tuntas di Fase 2 (4 redesain + polish halus Anggota Pro/`sovereign` dengan bentuk tetap koin fluted bezel + laurel + crown): overlap Activity vs Special pada `mihrab`/`lantern`/`shamsa`,
penggunaan `gem` generik pada `supporter_qurafy` (kini `supporterGem` khusus berfaset + ikon `heartHandshake`, dan `supporterRibbon` dihapus), serta logo polos tanpa bingkai
pada `pioneer_qurafy` sudah dihapus; seluruh 7 lencana Special kini memiliki
bentuk custom unik masing-masing.)*

## Guardrail otomatis

`test/features/milestone/badge_guardrail_test.dart`:

- semua `kAllTrophies` punya `code` unik dan bisa dicari lewat
  `milestoneTrophyByCode`;
- jumlah keluarga tetap: Juz 7, Activity 17, Khatam 10, Streak 7, Special 7,
  total 48; `kKhatamTrophies` berurutan target 1-10 dengan `crownCount` 1-10;
- seluruh 7 lencana Juz memakai `TrophyShape.juz` dengan `juzLevel` unik 1–7,
  tidak meminjam shape milik Khatam/Special/warisan default, serta `juz_30`
  terpisah secara visual dan teks dari `khatam_1`;
- seluruh 7 lencana Special memakai 7 `TrophyShape` unik masing-masing
  (`pioneerMedallion`, `ketupatKhatam`, `dawnHorizon`, `nightLantern`,
  `ketupat`, `supporterGem`, `sovereign`); tidak meminjam bentuk keluarga
  Juz/Khatam/Activity/Streak atau warisan default, `pioneer_qurafy` tetap
  membawa `imageAsset` di dalam bingkai medali custom, `supporter_qurafy`
  tetap memakai `supporterGem` + `LucideIcons.heartHandshake` secara konsisten
  di seluruh permukaan (termasuk `SupportQurafyPage`), dan `first_pro_member`
  tetap mempertahankan `sovereign` (legendary) + `LucideIcons.crown` + label
  `'Pro'` + judul `'Anggota Pro'` dengan polesan halus serta dipakai bersama di
  seluruh permukaan Qurafy Pro (`SubscriptionPlansPage`, `OnboardingIntroPage`,
  `AnalyticsPaywallOverlay`, dan Pengaturan `ProfileCard`) lewat `TrophyBadge`
  dan `QfProMedalBadge`;
- seluruh 48 badge dirender pada ukuran 48 px, `achieved` true/false, tema
  light/dark, tanpa exception/overflow.

Golden PNG matrix tidak di-commit pada Fase 0 agar CI tetap ringan; QA visual
light/dark, achieved/locked, 48/64 px dilakukan manual oleh CEO.
