# Inventaris Badge Milestone

Status per 18 Des 2026, sinkron dengan `kAllTrophies` (48 trofi) di
`lib/features/milestone/domain/entities/milestone_trophy.dart`.

Dokumen ini adalah baseline Fase 0 roadmap redesign badge: mencatat semua
trofi, bentuk efektif yang dipakai, kepemilikan bentuk per keluarga, dan
overlap yang diketahui. **Aturan: `TrophyShape` tidak boleh dipinjam antar
keluarga.** Bentuk generik bawaan tier (`shield`, `octagon`, `rosette`,
`star`, `crown`) hanya warisan sementara sampai keluarga bersangkutan punya
bentuk khas di fase redesign.

## Ringkasan keluarga

| Keluarga | Konstanta | Jumlah | Bentuk efektif saat ini |
|---|---|---|---|
| Juz | `kJuzTrophies` | 7 | default tier (`shield`, `octagon`, `rosette`), `star` (25), `crown` (30) |
| Activity | `kActivityTrophies` | 17 | default tier (`shield`, `octagon`, `rosette`), `star` (400), `crown` (500), `dome` (600), `mihrab` (700), `lantern` (800), `shamsa` (900), `tripleCrown` (1000) |
| Khatam | `kKhatamTrophies` | 10 | `khatamCrown` semua (1-10), `crownCount` = N |
| Streak | `kStreakTrophies` | 7 | default tier (`shield`, `octagon`, `rosette`), `star` (75), `tripleCrown` (100) |
| Special | `kSpecialTrophies` | 7 | `shamsa`, `ketupatKhatam`, `lantern`, `mihrab`, `ketupat`, `gem`, `sovereign` |
| **Total** | `kAllTrophies` | **48** | |

Default tier -> bentuk: `common` -> `shield`, `rare` -> `octagon`,
`epic` -> `rosette`, `mythic` -> `star`, `legendary` -> `crown`.
`khatamCrown` adalah bentuk khusus keluarga Khatam dan tidak punya default tier.

## Tabel semua trofi

| Code | Keluarga | Target | Tier | TrophyShape (deklarasi) | Bentuk efektif | Label | Title |
|---|---|---|---|---|---|---|---|
| `juz_1` | Juz | 1 | common | default tier | `shield` | `1` | 1 juz |
| `juz_5` | Juz | 5 | common | default tier | `shield` | `5` | 5 juz |
| `juz_10` | Juz | 10 | rare | default tier | `octagon` | `10` | 10 juz |
| `juz_15` | Juz | 15 | rare | default tier | `octagon` | `15` | 15 juz |
| `juz_20` | Juz | 20 | epic | default tier | `rosette` | `20` | 20 juz |
| `juz_25` | Juz | 25 | mythic | `star` | `star` | `25` | 25 juz |
| `juz_30` | Juz | 30 | legendary | `crown` | `crown` | `Khatam` | Khatam |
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
| `pioneer_qurafy` | Special | 2026 | mythic | `shamsa` | `shamsa` | `2026` | Perintis Qurafy |
| `ramadan_khatam_2027` | Special | 2027 | legendary | `ketupatKhatam` | `ketupatKhatam` | `1448 H` | Khatam Ramadan 1448 H |
| `dawn_guard` | Special | 1 | epic | `lantern` | `lantern` | `Fajar` | Penjaga Fajar |
| `night_guard` | Special | 1 | epic | `mihrab` | `mihrab` | `Malam` | Penjaga Malam |
| `ramadan_presence_2027` | Special | 2027 | rare | `ketupat` | `ketupat` | `1448 H` | Ramadan 1448 H |
| `supporter_qurafy` | Special | 1 | legendary | `gem` | `gem` | `Pendukung` | Pendukung Qurafy |
| `first_pro_member` | Special | 1 | legendary | `sovereign` | `sovereign` | `Pro` | Anggota Pro |

## Kepemilikan bentuk

| Bentuk | Pemilik sah | Pemakaian saat ini | Catatan |
|---|---|---|---|
| `shield` | default `common` (sementara) | `juz_1`, `juz_5`, `activity_1/10/25/50/75`, `streak_10` | Belum ada identitas keluarga; ganti di Fase 1/3 |
| `octagon` | default `rare` (sementara) | `juz_10`, `juz_15`, `activity_100/150/200`, `streak_20`, `streak_30` | Belum ada identitas keluarga |
| `rosette` | default `epic` (sementara) | `juz_20`, `activity_250/300`, `streak_40`, `streak_50` | Belum ada identitas keluarga |
| `star` | default `mythic` (sementara) | `juz_25`, `activity_400`, `streak_75` | Belum ada identitas keluarga |
| `crown` | default `legendary` (sementara) | `juz_30`, `activity_500` | Warisan; `juz_30` bentrok visual dengan `khatam_1` |
| `tripleCrown` | warisan Khatam (tidak boleh dipinjam lagi) | `activity_1000`, `streak_100` | `TripleCrownBadge`; lihat overlap di bawah |
| `khatamCrown` | **Khatam saja** (PR #170) | `khatam_1` - `khatam_10` | Emas, mahkota/ornamen mengikuti `crownCount` |
| `ketupat` | **Special Ramadan saja** (PR #169) | `ramadan_presence_2027` | Ketupat ceria |
| `ketupatKhatam` | **Special Ramadan saja** (PR #169) | `ramadan_khatam_2027` | Ketupat emas + bulan-bintang |
| `dome` | belum dimiliki keluarga | `activity_600` | Kandidat bentuk khas Activity atau Juz |
| `mihrab` | belum dimiliki keluarga | `activity_700`, `night_guard` | Dipakai Activity dan Special |
| `lantern` | belum dimiliki keluarga | `activity_800`, `dawn_guard` | Dipakai Activity dan Special |
| `shamsa` | belum dimiliki keluarga | `activity_900`, `pioneer_qurafy` | Dipakai Activity dan Special |
| `gem` | **Special** | `supporter_qurafy` | Khusus Pendukung Qurafy |
| `sovereign` | **Special** | `first_pro_member` | Khusus Anggota Pro |
| `gate`, `celestial`, `crescent` | cadangan | belum dipakai trofi katalog | Jangan dipinjam tanpa rencana keluarga |

## Duplikasi & overlap yang diketahui

1. **`juz_30` "Khatam" vs `khatam_1` "Khatam ke-1"**: sama-sama puncak emas
   bermahkota dan sama-sama berlabel "Khatam"; `juz_30` memakai `crown`
   generik sedangkan `khatam_1` memakai `khatamCrown`. Wajib dibedakan di
   Fase 1.
2. **`activity_1000` vs `khatam_10`**: keduanya tiga mahkota emas
   (`tripleCrown` vs `khatamCrown`); `tripleCrown` adalah bentuk warisan
   Khatam yang masih dipinjam `activity_1000` dan `streak_100`.
3. **`activity_1000` vs `streak_100`**: identik — sama-sama `tripleCrown`
   legendary, hanya beda angka (1000 vs 100).
4. **`juz_30` vs `activity_500`**: identik — sama-sama `crown` legendary.
5. **Kembar default per tier di dalam/antar keluarga**:
   - `shield` common: `juz_1`, `juz_5`, `activity_1/10/25/50/75`, `streak_10`.
   - `octagon` rare: `juz_10`, `juz_15`, `activity_100/150/200`,
     `streak_20`, `streak_30`.
   - `rosette` epic: `juz_20`, `activity_250/300`, `streak_40`, `streak_50`.
   - `star` mythic: `juz_25`, `activity_400`, `streak_75`.
6. **Activity vs Special memakai bentuk yang sama**: `activity_700` &
   `night_guard` (`mihrab`), `activity_800` & `dawn_guard` (`lantern`),
   `activity_900` & `pioneer_qurafy` (`shamsa`). Special juga memakai
   `imageAsset`/`icon` berbeda, tetapi siluetnya tetap sama.
7. **Special yang sudah unik**: `ramadan_khatam_2027` (`ketupatKhatam`),
   `ramadan_presence_2027` (`ketupat`), `supporter_qurafy` (`gem`),
   `first_pro_member` (`sovereign`). `pioneer_qurafy` masih `shamsa` generik
   dengan logo polos sebagai `imageAsset` (Fase 2).

## Guardrail otomatis

`test/features/milestone/badge_guardrail_test.dart`:

- semua `kAllTrophies` punya `code` unik dan bisa dicari lewat
  `milestoneTrophyByCode`;
- jumlah keluarga tetap: Juz 7, Activity 17, Khatam 10, Streak 7, Special 7,
  total 48; `kKhatamTrophies` berurutan target 1-10 dengan `crownCount` 1-10;
- seluruh 48 badge dirender pada ukuran 48 px, `achieved` true/false, tema
  light/dark, tanpa exception/overflow.

Golden PNG matrix tidak di-commit pada Fase 0 agar CI tetap ringan; QA visual
light/dark, achieved/locked, 48/64 px dilakukan manual oleh CEO.
