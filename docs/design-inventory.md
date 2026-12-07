# Inventaris Desain Qurafy (Keadaan Kode Saat Ini)

Dokumen ini mencatat kondisi desain yang **benar-benar terpasang di kode saat ini** (bukan rencana ideal). Tujuannya agar setiap perancangan ulang layar langsung memakai token, primitif, dan pola yang sudah ada tanpa menciptakan gaya baru. Untuk prinsip dan rasional visual, rujuk `docs/design-system.md`.

> **Catatan struktur berkas:** Token tema tidak berada di `lib/core/theme/`, melainkan di `lib/core/design_system/` dan diakses lewat extension `BuildContextExt` (`context.colors`, `context.typography`, `context.tajweedColors`, `context.recitationFeedback`) di `lib/core/extensions/context_extension.dart`.

---

## 1. Token Desain

### 1.1 Warna Utama (`QurafyColors`)

Sumber: `lib/core/design_system/colors.dart` (didaftarkan sebagai `ThemeExtension<QurafyColors>` di `lib/core/design_system/theme.dart`).

| Token | Nilai Light | Nilai Dark | Catatan di Kode |
| --- | --- | --- | --- |
| `paper` | `#FAFAFA` | `#0A0A0A` | Dasar `Scaffold` |
| `surface` | `#FFFFFF` | `#171717` | Kartu, sheet, bottom bar |
| `edge` | `#E5E5E5` | `#2E2E2E` | Border/divider tegas |
| `edgeSoft` | `#F2F2F2` | `#1F1F1F` | Border halus, latar chip/track |
| `ink` | `#0A0A0A` | `#FAFAFA` | Heading, teks Arab, ikon aktif |
| `body` | `#262626` | `#E5E5E5` | Teks isi utama |
| `muted` | `#737373` | `#A3A3A3` | Label, teks sekunder |
| `faint` | `#A3A3A3` | `#737373` | Placeholder, timestamp, ikon pasif |
| `accent` | `#16A34A` | `#4ADE80` | Aksen utama & aksi aktif |
| `accentSoft` | `alphaBlend(#16A34A 10%, #FFFFFF)` | `#4ADE80` alpha `0.16` | Latar chip/kotak ikon menonjol |
| `accentFaint` | `alphaBlend(#16A34A 6%, #FFFFFF)` | `#4ADE80` alpha `0.09` | Latar halus untuk daftar/pill banyak |
| `onAccent` | `#FFFFFF` | `#052E10` | Teks/ikon di atas `accent` |
| `chart` | `#16A34A` | `#22C55E` | Grafik progres khatam |
| `accentDeep` | `#047857` | `#10B981` | Batang grup & penanda hari ini |
| `heroGradientStart` | `#ECFDF5` | `#052E14` | Awal gradasi hero banner terang |
| `heroGradientEnd` | `#FFFFFF` | `#0A0A0A` | Akhir gradasi hero banner terang |
| `miss` | `alphaBlend(#E7000B 10%, #FFFFFF)` | `alphaBlend(#EF4444 10%, #171717)` | Status terlewat (lihat §6.4) |
| `danger` | `#EF4444` | `#F87171` | Aksi destruktif & error validasi |
| `planSurfaceStart` | `#26292B` | `#222222` | Awal gradasi kartu gelap Khatam |
| `planSurfaceEnd` | `#0D0F10` | `#121212` | Akhir gradasi kartu gelap Khatam |
| `planSurfaceBorder` | `#FFFFFF` alpha `0.10` | `#2E2E2E` alpha `0.60` | Border 1px kartu gelap Khatam |

### 1.2 Palet Warna Domain Khusus

Selain `QurafyColors`, ada empat token warna domain khusus dan satu peta ikon di `lib/core/design_system/`:

- **Tema Kertas Mushaf (`MushafTheme`)** — `lib/core/design_system/mushaf_theme.dart`: 8 tema yang menimpa `QurafyColors` pada subtree halaman mushaf lewat `MushafTheme.wrap`:
  | ID (`label`) | `paper` | `ink` | `frame` | `flow` | Pro |
  | --- | --- | --- | --- | --- | --- |
  | `classic` (Putih) | `#FFFFFF` | `#0A0A0A` | `#16A34A` | `#16A34A` | Tidak |
  | `zaitun` (Zaitun) | `#F0F3EA` | `#2F3A2F` | `#728C63` | `#2F7D32` | Tidak |
  | `krem` (Krem) | `#F8F1E3` | `#43362A` | `#B08D57` | `#A9611C` | Ya |
  | `gading` (Gading) | `#F5F0E1` | `#3E3A2E` | `#A68A4E` | `#9C6A12` | Ya |
  | `sutra` (Sutra) | `#F7EDE7` | `#4A3730` | `#B08968` | `#AC5636` | Ya |
  | `zamrud` (Zamrud) | `#0F2A22` | `#F2EAD9` | `#C6A664` | `#6FE3A1` | Ya |
  | `marun` (Marun) | `#2A1418` | `#F4E9DC` | `#D4AF6A` | `#F0A98B` | Ya |
  | `nila` (Nila) | `#101A2B` | `#F1E9D8` | `#BB9A5E` | `#8FC3FF` | Ya |

- **Warna Tajwid (`TajweedColors`)** — `lib/core/design_system/tajweed_colors.dart` (`ThemeExtension`, terdaftar di `theme.dart`):
  | Token | Light | Dark | Cakupan |
  | --- | --- | --- | --- |
  | `silent` | `#9CA3AF` | `#6B7280` | Huruf tidak dibaca |
  | `red` | `#E0303A` | `#F08A90` | Idgham bilaghunnah, mutajanisain/mutaqaribain |
  | `pink` | `#D6338A` | `#F08CC0` | Idgham bighunnah/mimi, ghunnah, mad lazim |
  | `blue` | `#1A62B5` | `#7FB0E8` | Iqlab, mad wajib muttasil |
  | `green` | `#1B7A3E` | `#6FC48A` | Ikhfa, mad thabi'i/jaiz/silah |
  | `purple` | `#7A2A6B` | `#C98FBD` | Qalqalah |

- **Umpan Balik Tilawah Hifz (`RecitationFeedbackColors`)** — `lib/core/design_system/recitation_feedback_colors.dart` (`ThemeExtension`, terdaftar di `theme.dart`):
  | Token | Light | Dark | Peran |
  | --- | --- | --- | --- |
  | `correct` | `#16A34A` | `#4ADE80` | Kata dibaca benar |
  | `helped` | `#D97706` | `#FBBF24` | Kata dibantu |
  | `incorrect` | `#D92D20` | `#F97066` | Kata keliru |
  | `skipped` | `#E5484D` | `#F87171` | Kata terlewat |

- **Palet Lencana Trofi (`TrophyPalette`)** — `lib/core/design_system/trophy_palette.dart`: `commonStart #55657D`, `commonEnd #2B3542`, `rareStart #1E4E79`, `rareEnd #0A2337`, `epicStart #6B1F3A`, `epicEnd #2A0A16`, `epicRim #D3B072`, `mythicStart #064E3B`, `mythicEnd #022C22`, `mythicRim #6EE7B7`, `legendaryStart #FCD34D`, `legendaryEnd #92400E`, `legendaryRim #FFFBEB`.
- **Peta Ikon Habit (`HabitIcon`)** — `lib/core/design_system/habit_icon.dart`: memetakan 29 `iconKey` string ke `LucideIcons.*` (fallback `LucideIcons.circle`).

### 1.3 Tipografi (`QurafyTypography`)

Sumber: `lib/core/design_system/typography.dart` (`ThemeExtension<QurafyTypography>`, preset `QurafyTypography.standard`) dan pendaftaran aset font di `pubspec.yaml` (`assets/fonts/`).

| Token | Font & Fallback | Ukuran | Weight | Line Height / Tracking |
| --- | --- | --- | --- | --- |
| `arabic` | `KFGQPC Uthmanic Hafs` → Amiri, Scheherazade, Noto Naskh, serif | `36.0` | default | `height: 2.2`, `letterSpacing: 0.0` |
| `heading` | `Inter` → `sans-serif` | `20.0` | `w600` | default |
| `body` | `Inter` → `sans-serif` | `15.0` | `w400` | `height: 1.6` |
| `label` | `Inter` → `sans-serif` | `13.0` | `w500` | default |
| `caption` | `Inter` → `sans-serif` | `12.0` | `w400` | default |
| `fontVoice` | `Lora` → `Source Serif 4`, `Georgia`, `serif` | tidak di-set | `w500` | default |

Pemilihan font Arab dinamis tersedia lewat `QurafyTypography.getArabicTextStyle(fontFamilyKey:, fontSize:, color:)` (`lib/core/design_system/typography.dart`), dengan kunci `'indopak'` (`IndoPak Nastaleeq`, default melalui konstanta `defaulQuranFont`), `'uthmanic'` (`KFGQPC Uthmanic Hafs`), `'amiri'` (`Amiri Quran`), dan `'scheherazade'` (`Scheherazade New`), default `fontSize: 36.0`, `height: 2.2`, `letterSpacing: 0.0`.

> **Fakta aset font (`pubspec.yaml` & `assets/fonts/`):** Hanya 4 font Arab yang dibundel (`kfgqpc_uthmanic_hafs_regular.otf`, `Amiri-*.ttf`, `ScheherazadeNew-*.ttf`, `indopak_nastaleeq.ttf`). `Inter` dan `Lora` tidak dibundel di `pubspec.yaml` dan paket `google_fonts` tidak dipasang, sehingga keduanya jatuh ke font sistem (lihat §6.4).

### 1.4 Spacing & Radius (`QurafySpacing`)

Sumber: `lib/core/design_system/spacing.dart`.

| Kategori | Token | Nilai (`double`) | Helper `EdgeInsets` |
| --- | --- | --- | --- |
| Spacing | `space1` | `4.0` | `all1`, `horizontal1`, `vertical1` |
| Spacing | `space2` | `8.0` | `all2`, `horizontal2`, `vertical2` |
| Spacing | `space3` | `12.0` | `all3`, `horizontal3`, `vertical3` |
| Spacing | `space4` | `16.0` | `all4`, `horizontal4`, `vertical4` |
| Spacing | `space5` | `20.0` | `all5`, `horizontal5`, `vertical5` |
| Spacing | `space6` | `24.0` | `all6`, `horizontal6`, `vertical6` |
| Spacing | `space8` | `32.0` | `all8`, `horizontal8`, `vertical8` |
| Radius | `radiusSm` | `4.0` | — |
| Radius | `radiusMd` | `6.0` | — |
| Radius | `radiusLg` | `8.0` | — |
| Radius | `radiusXl` | `12.0` | — |
| Radius | `radiusPill` | `999.0` | — |

### 1.5 Elevation, Shadow, dan Border

Tidak ada kelas token elevation terpisah di `lib/core/design_system/`. Pengaturan aktual tersebar di `theme.dart` dan primitif kartu:

| Sumber | Komponen / Helper | Nilai Elevation / Shadow | Border / Radius |
| --- | --- | --- | --- |
| `lib/core/design_system/theme.dart` | `AppBarTheme` | `elevation: 0`, `scrolledUnderElevation: 0` | latar `colors.paper` |
| `lib/core/design_system/theme.dart` | `CardThemeData` | `elevation: 0` | `edgeSoft` 1.0px, radius `8.0` |
| `lib/core/design_system/theme.dart` | `DividerThemeData` | — | `edgeSoft`, `thickness: 1.0`, `space: 1.0` |
| `lib/core/design_system/theme.dart` | `PopupMenuThemeData` | `elevation: 0`, `surfaceTintColor: transparent` | `edgeSoft` 1.0px, radius `14.0` |
| `lib/core/widgets/cards/qf_surface_card.dart` | `qfCardShadow(context)` | `black` alpha `0.045` (light) / `0.28` (dark), `blurRadius: 20`, `offset: (0, 8)` | dipakai `QfSurfaceCard`, `QfFormCard`, dan 11 berkas lain |
| `lib/core/widgets/cards/qf_plan_surface.dart` | `QfPlanSurface` | `black` alpha `0.12`, `blurRadius: 16`, `offset: (0, 4)` | `planSurfaceBorder` 1.0px, default radius `20.0` |
| `lib/core/widgets/buttons/qf_button.dart` | `QfButtonVariant.dark` | `black` alpha `0.12`, `blurRadius: 16`, `offset: (0, 4)` | `planSurfaceBorder` 1.0px, radius `6.0` / `999.0` |

### 1.6 Motion (`QurafyTheme`)

Sumber: `lib/core/design_system/theme.dart` (baris 134–136). Tidak ada helper reduced-motion terpusat di berkas ini (hanya 3 konstanta `Duration`):

| Token | Nilai | Sumber |
| --- | --- | --- |
| `QurafyTheme.motionFast` | `100ms` | `lib/core/design_system/theme.dart` |
| `QurafyTheme.motionBase` | `175ms` | `lib/core/design_system/theme.dart` |
| `QurafyTheme.motionSlide` | `225ms` | `lib/core/design_system/theme.dart` |

---

## 2. Primitif UI (`lib/core/widgets/`)

Seluruh **72 berkas Dart** di `lib/core/widgets/` dikelompokkan menurut direktorinya.

### 2.1 `buttons/` (3 berkas)

- `lib/core/widgets/buttons/qf_button.dart` (`QfButton`, `QfButtonVariant`, `QfButtonSize`, `kQfDarkGradient`) — Tombol utama 7 varian (`primary`, `secondary`, `ghost`, `activeSelected`, `destructive`, `dark`, `light`) dan 3 ukuran (`sm` 28px, `md` 40px, `lg` 48px) dengan opsi `expand` dan `pill`.
- `lib/core/widgets/buttons/qf_circle_button.dart` (`QfCircleButton`) — Tombol ikon bulat semi-transparan putih (default 44px) dengan label opsional untuk overlay gelap/modal.
- `lib/core/widgets/buttons/qf_destructive_button.dart` (`QfDestructiveButton`) — Tombol aksi destruktif full-width bertema merah (tinggi 50px, radius 14px) dengan state `isLoading` dan ikon default tempat sampah.

### 2.2 `cards/` (7 berkas)

- `lib/core/widgets/cards/qf_adhan_playing_banner.dart` (`QfAdhanPlayingBanner`) — Banner strip puncak layar saat adzan penuh berbunyi, memuat avatar gelombang suara dan tombol hentikan.
- `lib/core/widgets/cards/qf_form_card.dart` (`QfFormCard`, `QfCardDivider`) — Kartu pengelompok isian form (`surface`, radius 20px, tanpa border, `qfCardShadow`, padding 18px) beserta garis pemisah tipis internal.
- `lib/core/widgets/cards/qf_hero_banner.dart` (`QfHeroBanner`) — Banner hero terang bergradasi `heroGradientStart → heroGradientEnd` (radius 24px) dengan ikon, chip, judul `fontVoice`, dan CTA (saat ini **0 pemanggil**).
- `lib/core/widgets/cards/qf_plan_surface.dart` (`QfPlanSurface`) — Permukaan kartu gelap khas Khatam Plan (`planSurfaceStart → planSurfaceEnd`, 135°, default radius 20px) sebagai fokal point tunggal per layar.
- `lib/core/widgets/cards/qf_section_label.dart` (`QfSectionLabel`) — Label judul bagian standar (sentence-case, 13px `muted` w500) dengan opsi tombol info (`onInfo`) dan `trailing`.
- `lib/core/widgets/cards/qf_session_history_row.dart` (`QfSessionHistoryRow`) — Baris ringkasan riwayat sesi transparan putih untuk ditempatkan di atas permukaan gelap `QfPlanSurface`.
- `lib/core/widgets/cards/qf_surface_card.dart` (`QfSurfaceCard`, `qfCardShadow`) — Kartu permukaan standar (`surface`, border 1px `edgeSoft`, `qfCardShadow`, default radius 20px) dengan dukungan `onTap`.

### 2.3 `chips/` (3 berkas)

- `lib/core/widgets/chips/qf_chip.dart` (`QfChip`, `QfChipVariant`, `QfChipShape`) — Badge status non-interaktif (`neutral`, `completed`, `missed`, `activeToday`) berbentuk `pill` atau `square`.
- `lib/core/widgets/chips/qf_coming_soon_badge.dart` (`QfComingSoonBadge`) — Lencana pill kecil "Segera hadir" (`accentFaint` + teks `accentDeep` 10px w600).
- `lib/core/widgets/chips/qf_pill.dart` (`QfPill`) — Pill pilihan interaktif bergradasi `QfFieldSurface` dengan indikator titik hijau beranimasi saat terpilih.

### 2.4 `inputs/` (9 berkas)

- `lib/core/widgets/inputs/qf_date_field.dart` (`QfDateField`, `QfDateBadge`, `QfDateBadgeTone`) — Kolom pemilih tanggal di atas `QfFieldSurface` dengan ikon kalender, nilai, dan badge durasi/hari ini.
- `lib/core/widgets/inputs/qf_field_row.dart` (`QfFieldRow`) — Baris isian ringkas (label kiri, nilai kanan + chevron) untuk membuka pemilih atau sheet.
- `lib/core/widgets/inputs/qf_field_surface.dart` (`QfFieldSurface`) — Permukaan dasar bidang isian tanpa border bergradasi lembut `edgeSoft → surface` (atau `accentFaint → surface` saat terpilih), radius default 12px.
- `lib/core/widgets/inputs/qf_number_badge.dart` (`QfNumberBadge`) — Kotak badge nomor surah/juz/halaman (default 30px, radius 8px) bergradasi `QfFieldSurface` dengan animasi state terpilih.
- `lib/core/widgets/inputs/qf_segmented_tabs.dart` (`QfSegmentedTabs`) — Tab segmen tunggal dengan track pill `QfFieldSurface` (tinggi 42px) dan indikator pill putih bergeser mulus.
- `lib/core/widgets/inputs/qf_step_button.dart` (`QfStepButton`) — Tombol bulat `−`/`+` (default 32px) bergradasi `QfFieldSurface` untuk kontrol stepper.
- `lib/core/widgets/inputs/qf_stepper_row.dart` (`QfStepperRow`, `QfInlineField`) — Baris stepper angka (label, `QfStepButton`, `QfTextField` 58px dengan clamp min/max) serta input teks pendek sebaris.
- `lib/core/widgets/inputs/qf_surah_inline_picker.dart` (`QfSurahInlinePicker`) — Pemilih surah inline yang dapat dibuka-tutup lengkap dengan kolom pencarian dan daftar scrollable.
- `lib/core/widgets/inputs/qf_text_field.dart` (`QfTextField`) — TextField standar di atas `QfFieldSurface` (radius 12px) tanpa border saat idle dan border `accent`/`danger` saat fokus atau error.

### 2.5 `nav/` (1 berkas)

- `lib/core/widgets/nav/qf_settings_tile.dart` (`QfSettingsTile`) — Baris pengaturan bergaya list setting (judul, subjudul opsional, `trailing`, padding 18×15px).

### 2.6 `sheets/` (3 berkas)

- `lib/core/widgets/sheets/reading_session_formatter.dart` (`ReadingSessionFormatter`) — Utilitas pemformat rentang waktu, posisi ayat/halaman, dan ringkasan sesi membaca (non-widget).
- `lib/core/widgets/sheets/reading_session_models.dart` (`ReadingSessionItem`, `ReadingSessionSummary`, `ReadingSessionSubject`) — Model tampilan netral untuk daftar sesi membaca lintas fitur Khatam dan Khatam Bareng (non-widget).
- `lib/core/widgets/sheets/reading_sessions_sheet.dart` (`ReadingSessionsSheet`) — Modal bottom sheet riwayat sesi membaca dengan kotak ringkasan, skeleton, daftar sesi, dan CTA `QfButton(dark, lg)`.

### 2.7 `pickers/` (3 berkas)

- `lib/core/widgets/pickers/qf_inline_time_picker.dart` (`QfInlineTimePicker`) — Pemilih waktu 2 roda (`ListWheelScrollView` jam & menit) inline dengan haptic dan batas waktu nonaktif.
- `lib/core/widgets/pickers/qf_reciter_grid.dart` (`QfReciterGrid`) — Grid 3 kolom pemilih qari presentasional yang memadukan avatar ombak suara, nama, dan label gaya bacaan.
- `lib/core/widgets/pickers/qf_reciter_preview_grid.dart` (`QfReciterPreviewGrid`) — Wrapper stateful di atas `QfReciterGrid` yang menghubungkan `QuranAudioPlayerService` untuk pratinjau audio qari.

### 2.8 `reader/` (20 berkas)

**Root `reader/` (8 berkas):**

- `lib/core/widgets/reader/qf_animated_saved_icon.dart` (`QfAnimatedSavedIcon`, `QfSavedIconType`) — Ikon favorit dan bookmark beranimasi `CustomPainter` (pop/retak hati dan isi air bookmark).
- `lib/core/widgets/reader/qf_bouncy_word_tap.dart` (`QfBouncyWordTap`) — Pembungkus ketukan kata dengan efek pegas skala `1.0 → 0.88 → 1.0` dan haptic ringan.
- `lib/core/widgets/reader/qf_flowing_word.dart` (`QfFlowingWord`) — Kata Arab dengan sapuan gradasi warna kanan-ke-kiri (`ShaderMask`) mengikuti durasi segmen murottal.
- `lib/core/widgets/reader/qf_mushaf_shell.dart` (`QfMushafShell`, `MushafHeaderInfo`) — Shell utama pembaca mushaf Madinah 15 baris (`PageView` RTL, zoom `InteractiveViewer`, prefetch, dan sinkronisasi audio).
- `lib/core/widgets/reader/qf_reciter_audio_avatar.dart` (`QfReciterAudioAvatar`) — Avatar qari kecil (default 36px) dengan animasi 2 lapis gelombang suara untuk header reader.
- `lib/core/widgets/reader/qf_tajweed_text.dart` (`QfTajweedText`, `tajweedColorFor`) — Renderer `Text.rich` untuk markup tajwid berbasis `TajweedColors` dengan cache span.
- `lib/core/widgets/reader/qf_verse_reader_shell.dart` (`QfVerseReaderShell`) — Shell pembaca daftar ayat (`CustomScrollView`, sliver header, tracking scroll sesi, banner focus-lock, dan auto-scroll audio).
- `lib/core/widgets/reader/qf_word_tooltip.dart` (`QfWordTooltip`, `QfTooltipArrowDirection`) — Overlay tooltip terjemahan per kata dengan panah menyatu, tombol putar audio kata, dan bilah progres.

**Subdirektori `reader/mushaf/` (10 berkas):**

- `lib/core/widgets/reader/mushaf/mushaf_ayah_save_actions.dart` (`MushafAyahSaveActions`) — Extension `BuildContext` bersama untuk toggle favorit dan bookmark ayat mushaf (non-widget).
- `lib/core/widgets/reader/mushaf/mushaf_gesture_hint_overlay.dart` (`MushafGestureHintOverlay`) — Overlay tutorial full-screen gelap yang memeragakan 3 gestur mushaf (geser, cubit, ketuk ganda).
- `lib/core/widgets/reader/mushaf/mushaf_line_row.dart` (`MushafJustifiedLineRow`, `ModernAyahBadge`, `isWordAfterTarget`) — Satu baris teks mushaf rata penuh (blur pasca-target, mode hafalan, tajwid, flowing word) beserta badge roset ayat.
- `lib/core/widgets/reader/mushaf/mushaf_madinah_page.dart` (`MushafMadinahPage`, `MushafOpeningSpreadPage`) — Halaman mushaf Madinah 15 baris (dan spread pembuka hal. 1–2) berbingkai dengan badge kunci "Bagian Besok".
- `lib/core/widgets/reader/mushaf/mushaf_ornaments.dart` (`MushafPageFramePainter`, `MushafBismillahLine`, `PageNumberFooter`, `AyahRosettePainter`, dll.) — Kumpulan ornamen bingkai, sulur, basmalah, angka Arab-Indic, dan roset halaman mushaf.
- `lib/core/widgets/reader/mushaf/mushaf_page_skeleton.dart` (`MushafPageSkeleton`) — Skeleton 15 baris berbingkai dengan `QfShimmer` saat halaman mushaf dimuat.
- `lib/core/widgets/reader/mushaf/mushaf_surah_header_line.dart` (`MushafSurahHeaderLine`, `SurahBandPainter`, `MushafStarMark`) — Pita dekoratif judul surah (jumlah ayat, bintang 8 sudut, nama Arab, Makkiyah/Madaniyah).
- `lib/core/widgets/reader/mushaf/mushaf_tutorial_prefs.dart` (`MushafTutorialPrefs`) — Penyimpanan flag `SharedPreferences` sekali-lihat untuk tutorial gestur mushaf (non-widget).
- `lib/core/widgets/reader/mushaf/qf_mushaf_ayah_sheet.dart` (`QfMushafAyahSheet`, `MushafAyahAction`) — Bottom sheet detail ayat mushaf berisi teks Arab, terjemahan lipat, 5 tombol aksi, dan CTA sesi opsional.
- `lib/core/widgets/reader/mushaf/qf_mushaf_header.dart` (`QfMushafHeader`) — Header reader mushaf setinggi 52px (tombol kembali, info surah/juz, slot audio/tajwid, preferensi, dan chip timer).

**Subdirektori `reader/verse/` (2 berkas):**

- `lib/core/widgets/reader/verse/qf_surah_bismillah_header.dart` (`QfSurahBismillahHeader`) — Header pemisah pergantian surah (nama Arab/Latin dan baris Basmalah) di dalam daftar ayat.
- `lib/core/widgets/reader/verse/qf_verse_list_view.dart` (`QfVerseListView`) — Sliver daftar `QfVerseCard` berindeks `AutoScrollTag` lengkap dengan header transisi surah, skeleton, dan error retry.

### 2.9 `audio/`, `avatar/`, dan `physical/` (3 berkas)

- `lib/core/widgets/audio/qf_reciter_avatar_with_sound_wave.dart` (`QfReciterAvatarWithSoundWave`) — Avatar qari (default 86px) dengan animasi 3 lapis ombak suara, badge centang terpilih, dan tombol putar cuplikan.
- `lib/core/widgets/avatar/qf_avatar.dart` (`QfAvatar`, `AvatarSource`) — Avatar pengguna tunggal yang menangani foto network/asset ter-resize, inisial fallback, mode tersembunyi, dan ring 2px.
- `lib/core/widgets/physical/physical_timer_shell.dart` (`PhysicalTimerShell`, `PhysicalTimerSession`) — Shell layar timer baca mushaf fisik selalu-gelap (lingkaran 288px berdenyut, target, metadata, persistensi draft, focus-lock).

### 2.10 Berkas Umum di Root `lib/core/widgets/` (20 berkas)

- `lib/core/widgets/date_period_tabs.dart` (`DatePeriodTabs`, `DatePeriod`) — Wrapper `QfSegmentedTabs` khusus pemilih periode (`Mingguan / Bulanan / Tahunan / Semua`).
- `lib/core/widgets/period_navigator_header.dart` (`PeriodNavigatorHeader`) — Bar navigasi periode kiri/kanan dengan label tengah dan debounce pemanggilan API (default 400ms).
- `lib/core/widgets/qf_consistency_heatmap.dart` (`QfConsistencyHeatmap`, `QfHeatmapDay`, `QfHeatmapDayStatus`) — Kartu heatmap konsistensi tilawah 7 kolom (grid atau pager bulanan) dengan streak badge dan detail ketukan hari.
- `lib/core/widgets/qf_error_view.dart` (`QfErrorView`) — Tampilan error layar penuh standar berbasis `ErrorCategory` (`server`/`network`/`system`) dan tombol ulangi `QfButton(dark, md)`.
- `lib/core/widgets/qf_habit_check_dot.dart` (`QfHabitCheckDot`, `qfHabitDoneGradient`) — Bulatan centang habit (default 20px) bergradasi hijau dengan animasi busur progres `CustomPainter`.
- `lib/core/widgets/qf_info_dialog.dart` (`QfInfoDialog`, `QfInfoSection`) — Dialog informasi read-only (`AlertDialog`, radius 16px) untuk daftar penjelasan singkat bertajuk.
- `lib/core/widgets/qf_loading_dialog.dart` (`QfLoadingDialog`) — Modal loading blocking `76×76` (radius 16px) dengan cincin titik berputar dan huruf Arab Iqra (`ا ق ر أ`).
- `lib/core/widgets/qf_mini_toast.dart` (`QfMiniToast`) — Overlay toast kapsul gelap (`QfPlanSurface`, `radiusPill`) di bawah layar untuk umpan balik singkat.
- `lib/core/widgets/qf_native_confirm_dialog.dart` (`QfNativeConfirmDialog`) — Dialog konfirmasi adaptif platform (`CupertinoActionSheet` di iOS, `AlertDialog` di Android) termasuk opsi aksi destruktif.
- `lib/core/widgets/qf_paywall_bottom_sheet.dart` (`QfPaywallBottomSheet`) — Pintu masuk paywall Qurafy Pro: menuju rute `subscriptionPlansPath` bila tersedia, atau menampilkan dark bottom sheet hero foto.
- `lib/core/widgets/qf_pro_badge.dart` (`QfProBadge`, `QfQurafyProWordmark`, `QfProMedalBadge`) — Badge pill "PRO" hijau gradasi, wordmark serif "Qurafy PRO", dan lencana koin medali emas Pro.
- `lib/core/widgets/qf_pro_feature_wrapper.dart` (`QfProFeatureWrapper`) — Pembungkus gate entitlement Pro yang meredupkan child, mengarahkan tap ke paywall, dan menempelkan badge/kunci Pro.
- `lib/core/widgets/qf_progress_bar.dart` (`QfProgressBar`, `qfProgressGradient`) — Bilah progres horizontal kapsul (tinggi default 6px) dengan gradasi hijau Qurafy.
- `lib/core/widgets/qf_send_hour_conflict_sheet.dart` (`QfSendHourConflictSheet`) — Bottom sheet saat jam kirim pengingat ditolak server, menawarkan daftar pilihan jam alternatif.
- `lib/core/widgets/qf_skeleton.dart` (`QfShimmer`, `QfSkeleton`, `QfSurahTileSkeleton`, `QfVerseCardSkeleton`, `QfKhatamPlanSkeleton`, `QfPrayerTimesStripSkeleton`) — Primitif shimmer dan preset kerangka loading standar.
- `lib/core/widgets/qf_snack_bar.dart` (`QfSnackBar`, `QfSnackBarType`) — Facade statis (`show`, `success`, `error`, `warning`) yang meneruskan seluruh notifikasi toast ke `QfMiniToast.show`.
- `lib/core/widgets/qf_stat_grid.dart` (`QfStatGrid`, `QfStatItem`) — Kartu metrik datar berborder `edgeSoft` (radius 8px) dengan baris nilai sejajar dan chip info opsional.
- `lib/core/widgets/qf_verse_card.dart` (`QfVerseCard`) — Kartu satu ayat pada verse reader (chip nomor ayat, toolbar aksi, kata Arab interaktif + tooltip, transliterasi, terjemahan lipat).
- `lib/core/widgets/qf_watermark.dart` (`QfWatermark`) — Watermark merek Qurafy (logo + teks serif) untuk kartu bagikan.
- `lib/core/widgets/quran_marquee.dart` (`QfQuranMarquee`) — Latar dekoratif 6 baris teks ayat Arab RTL beropasitas 0.08 yang bergulir otomatis untuk layar login.

---

## 3. Inventaris Layar (`lib/features/*/presentation/pages`)

Terdapat **73 berkas** di bawah `lib/features/*/presentation/pages/` (**67 layar aktual** + **6 berkas helper/delegate/view tertanam**), ditambah **2 shell** di `lib/features/dashboard/` dan **3 fitur tanpa folder `pages/`**. Seluruh rute didaftarkan di `lib/core/router/app_router.dart`, kecuali 3 layar yang ditandai *(belum terdaftar di `app_router.dart`)*.

### 3.1 Fitur Inti, Dashboard, dan Navigasi

| Fitur | Layar / Berkas | Komponen Utama yang Dipakai |
| --- | --- | --- |
| `splash` | `SplashPage` (`lib/features/splash/presentation/pages/splash_page.dart`) | Tanpa primitif `Qf*`; aura radial, logo aset, wordmark `fontVoice`, `flutter_animate` |
| `onboarding` | `OnboardingIntroPage` (`lib/features/onboarding/presentation/pages/onboarding_intro_page.dart`) | Paksa `QurafyTheme.dark`, `VideoPlayer`, `QfButton(light, lg)`, `QfProMedalBadge`, `TrophyBadge` |
| `onboarding` | `LocationPermissionPage` (`lib/features/onboarding/presentation/pages/location_permission_page.dart`) | `QfSurfaceCard`, `qfCardShadow`, `QfButton(dark/secondary, lg)`, `_PrivacySheet` |
| `auth` | `LoginPage` (`lib/features/auth/presentation/pages/login_page.dart`) | `QfQuranMarquee`, `kQfDarkGradient`, `QfLoadingDialog`, `QfSnackBar`, wordmark `fontVoice` |
| `dashboard` | `HomeScreen` (`lib/features/dashboard/home_screen.dart`) | Shell 5 tab `StatefulShellRoute.indexedStack`, Material `BottomNavigationBar`, `QfAvatar` |
| `dashboard` | `GuestShell` (`lib/features/dashboard/guest_shell.dart`) | `Scaffold(body: SurahPage())` tanpa bottom navigation bar |
| `home` | `HomePage` (`lib/features/home/presentation/pages/home_page.dart`) | `HomePrayerSliverAppBar`, `HomeDashboardBody`, `HomeEmptyState`, `DashboardShortcutCards`, `QuickReadingCard`, `KhatamGroupProgressCard`, `HomeAnalyticsTile`, `InspirationCard`, `ReadingSessionHistorySheet` |

### 3.2 Fitur Khatam Personal (`khatam`)

| Layar / Berkas | Peran | Komponen Utama yang Dipakai |
| --- | --- | --- |
| `KhatamPlanPage` (`lib/features/khatam/presentation/pages/khatam_plan_page.dart`) | Layar (Tab 2) | `QfErrorView`, `QfConsistencyHeatmap`, `QfLoadingDialog`, `QfNativeConfirmDialog`, `QfSnackBar`, `TodayScheduleHeroCard`, `KhatamProgressCard`, `MissedScheduleBanner`, `PlanTimelineList`, `KhatamEmptyState`, `EditPlanSheet`, `RecoveryPlanSheet`, `PausePlanSheet` |
| `CreatePlanPage` (`lib/features/khatam/presentation/pages/create_plan_page.dart`) | Layar | `QfFormCard`, `QfCardDivider`, `QfTextField`, `QfDateField`, `QfPill`, `QfSegmentedTabs`, `QfSurahInlinePicker`, `QfStepperRow`, `QfNumberBadge`, `QfFieldSurface`, `QfButton(dark, lg)`, `QfLoadingDialog`, `QfSnackBar` |
| `KhatamArchivePage` (`lib/features/khatam/presentation/pages/khatam_archive_page.dart`) | Layar | `QfButton(secondary, lg)`, `QfPaywallBottomSheet`, `QfProFeatureWrapper`, `QfErrorView`, `QfSnackBar`, `KhatamArchiveCard`, `AnalyticsSectionCard`, `AnalyticsMetricGrid` |
| `KhatamArchiveDetailPage` (`lib/features/khatam/presentation/pages/khatam_archive_detail_page.dart`) | Layar | `QfButton(secondary, lg)`, `QfPaywallBottomSheet`, `QfProFeatureWrapper`, `QfErrorView`, `KhatamArchiveHeroCard`, `KhatamDailyChart`, `KhatamPrayerDistributionCard`, `KhatamTotalsCard` |
| `KhatamCompletionPage` (`lib/features/khatam/presentation/pages/khatam_completion_page.dart`) | Layar | `QfSurfaceCard`, `QfButton(dark/secondary, lg)`, `EmojiRainAnimation`, `_HeroBanner` (`heroGradientStart→End` + `fontVoice`) |
| `KhatamMushafPage` (`lib/features/khatam/presentation/pages/khatam_mushaf_page.dart`) | Layar | `QfMushafShell`, `QfMushafHeader`, `QfMushafAyahSheet`, `QfButton(dark, md)`, `QfLoadingDialog`, `QfSnackBar`, `QfMiniToast`, `QfNativeConfirmDialog`, `MushafGestureHintOverlay`, `TargetConfirmationDialog` |
| `KhatamReaderPage` (`lib/features/khatam/presentation/pages/khatam_reader_page.dart`) | Layar | `QfVerseReaderShell`, `QfLoadingDialog`, `QfSnackBar`, `SaveSessionDialog` |
| `KhatamReaderHeaderDelegate` (`lib/features/khatam/presentation/pages/khatam_reader_header_delegate.dart`) | Helper sliver | `QfProgressBar`, `QfReciterAudioAvatar` (bukan layar) |
| `VerseScrollTracker` (`lib/features/khatam/presentation/pages/khatam_reader_scroll_tracker.dart`) | Helper scroll | Utilitas evaluasi posisi ayat terhadap header (bukan layar) |
| `ReadingSessionController` (`lib/features/khatam/presentation/pages/reading_session_controller.dart`) | Controller | `ChangeNotifier` timer & progres sesi baca (bukan layar) |

### 3.3 Fitur Khatam Bareng (`khatam_group`)

| Layar / Berkas | Peran | Komponen Utama yang Dipakai |
| --- | --- | --- |
| `KhatamGroupHomePage` (`lib/features/khatam_group/presentation/pages/khatam_group_home_page.dart`) | Layar (Tab 3) | `QfPlanSurface`, `QfButton`, `QfSectionLabel`, `QfSurfaceCard`, `QfProFeatureWrapper`, `QfErrorView`, `QfSnackBar`, `KhatamGroupStage`, `GroupInvitationsBlock`, `GroupHistoryCard`, `GroupModeInfoSheet`, `JoinByCodeDialog` |
| `CreateGroupPage` (`lib/features/khatam_group/presentation/pages/create_group_page.dart`) | Layar *(via `Navigator.push`)* | `QfFormCard`, `QfCardDivider`, `QfTextField`, `QfComingSoonBadge`, `QfFieldSurface`, `QfStepperRow`, `QfSurahInlinePicker`, `QfDateField`, `QfSegmentedTabs`, `QfButton`, `QfShimmer`, `QfSkeleton`, `GroupMemberAvatar` |
| `ScanQrPage` (`lib/features/khatam_group/presentation/pages/scan_qr_page.dart`) | Layar *(via `Navigator.push`)* | `MobileScanner`, `QfButton(secondary, lg)`, backdrop `planSurfaceStart→End` |
| `GroupHistoryPage` (`lib/features/khatam_group/presentation/pages/group_history_page.dart`) | Layar | `QfTextField`, `GroupHistoryCard`, `GroupHistoryListSkeleton`, `_HistoryEmpty` |
| `GroupHistoryDetailPage` (`lib/features/khatam_group/presentation/pages/group_history_detail_page.dart`) | Layar | `QfButton(secondary/destructive)`, `QfSectionLabel`, `QfSurfaceCard`, `QfNativeConfirmDialog`, `QfSnackBar`, `GroupHistoryDetailSkeleton` |
| `GroupReaderPage` (`lib/features/khatam_group/presentation/pages/group_reader_page.dart`) | Layar | `QfVerseReaderShell`, `QfSnackBar`, `ReadingSessionController`, `SaveSessionDialog` |
| `GroupPhysicalTimerPage` (`lib/features/khatam_group/presentation/pages/group_physical_timer_page.dart`) | Layar | `PhysicalTimerShell`, `QfLoadingDialog`, `QfSnackBar` |
| `KhatamGroupDetailPage` (`lib/features/khatam_group/presentation/pages/detail/khatam_group_detail_page.dart`) | Layar (deep link) | Wrapper `Scaffold` di atas `KhatamGroupStage` |
| `GroupAnalyticsPage` (`lib/features/khatam_group/presentation/pages/detail/group_analytics_page.dart`) | Layar | `QfAvatar`, `QfPlanSurface`, `QfSectionLabel`, `QfSurfaceCard`, `QfErrorView`, `PeriodNavigatorHeader`, `AnalyticsSectionCard`, `QurafyConsistencyCalendar`, `GroupPrayerTimeCard`, `GroupWeeklyActivityCard` |
| `GroupMemberAnalyticsPage` (`lib/features/khatam_group/presentation/pages/detail/group_member_analytics_page.dart`) | Layar | `QfAvatar`, `GroupMemberAnalyticsSkeleton`, `_SectionTitle` & `_ReadingTile` & `_ErrorView` lokal |
| `KhatamGroupManageInvitePage` (`lib/features/khatam_group/presentation/pages/detail/khatam_group_manage_invite_page.dart`) | Layar | `QfButton(secondary/destructive, lg)`, `QfNativeConfirmDialog`, `QfSnackBar`, `GroupInviteHero` |
| `KhatamGroupPrivacyPage` (`lib/features/khatam_group/presentation/pages/detail/khatam_group_privacy_page.dart`) | Layar | `QfSurfaceCard`, `Switch.adaptive` |
| `KhatamGroupRotationBoardPage` (`lib/features/khatam_group/presentation/pages/detail/khatam_group_rotation_board_page.dart`) | Layar | `QfNativeConfirmDialog`, `QfSnackBar`, `RelaySlotAvatar`, `PopupMenuButton`, `showOpenRelayInfo` |
| `KhatamGroupSettingsPage` (`lib/features/khatam_group/presentation/pages/detail/khatam_group_settings_page.dart`) | Layar | `QfSurfaceCard`, `QfTextField`, `QfButton(dark, sm)`, `QfSnackBar`, `showDatePicker` |
| `KhatamGroupStage` (`lib/features/khatam_group/presentation/pages/group_stage_view.dart`) | View tertanam | Switcher `GroupLobbyView` / `GroupDetailView` dalam `GroupCompletionGate` (bukan rute) |
| `GroupDetailView` (`lib/features/khatam_group/presentation/pages/detail/group_detail_view_page.dart`) | View tertanam | `GroupDetailHeaderDelegate`, `ProgressHero`, `MyTurnDeck`, `OpenSlotsRail`, `GroupMemberTile`, `QfNativeConfirmDialog`, `QfSnackBar`, `GroupSlotSessionsSheet` (bukan rute) |

### 3.4 Fitur Baca Al-Qur'an, Hifz, Tafsir, Audio, dan Alat Ibadah

| Fitur | Layar / Berkas | Komponen Utama yang Dipakai |
| --- | --- | --- |
| `surah` | `SurahPage` (`lib/features/surah/presentation/pages/surah_page.dart`) | `QfTextField`, `QfErrorView`, `QfNativeConfirmDialog`, `QfShimmer`, `QfSurahTileSkeleton` |
| `quran` | `QuranMushafPage` (`lib/features/quran/presentation/pages/quran_mushaf_page.dart`) | `QfMushafShell`, `QfMushafHeader`, `QfMushafAyahSheet`, `MushafGestureHintOverlay` |
| `quran` | `QuranReaderPage` (`lib/features/quran/presentation/pages/quran_reader_page.dart`) | `QfVerseReaderShell`, `SurahVerseSource` |
| `quran` | `TajweedInfoPage` (`lib/features/quran/presentation/pages/tajweed_info_page.dart`) | `QfFormCard`, `QfCardDivider`, `tajweedColorFor`, `TajweedParser` |
| `quran` | `QuranReaderHeaderDelegate` (`lib/features/quran/presentation/pages/quran_reader_header_delegate.dart`) | Helper sliver header (`QfReciterAudioAvatar`, `fontVoice`, bukan layar) |
| `read` | `PhysicalTimerPage` (`lib/features/read/presentation/pages/physical_timer_page.dart`) | `PhysicalTimerShell`, `QfLoadingDialog`, `QfSnackBar` |
| `tafsir` | `TafsirPage` (`lib/features/tafsir/presentation/pages/tafsir_page.dart`) | `QfSurfaceCard`, `QfButton(secondary, sm)`, `TafsirVerseCard`, `TafsirAnswerCard`, `TafsirAnswerSkeleton` |
| `media_player` | `MediaPlayerPage` (`lib/features/media_player/presentation/pages/media_player_page.dart`) | Paksa `QurafyTheme.dark`, `QfSectionLabel`, `QfSurfaceCard`, `QfShimmer`, `QfSkeleton`, `QfErrorView`, `AmbientVideoBackdrop`, `PlayerArtwork`, `PlayerProgressBar`, `PlayerTransportControls`, `PlayerQueueList`, `PlayerSettingsSheet`/`QariPickerSheet`/`SurahPickerSheet` |
| `hifz` | `HifzEmptyPage` (`lib/features/hifz/presentation/pages/hifz_empty_page.dart`) | `QfPlanSurface`, `QfButton(light, lg)`, `QfSectionLabel`, `QfSurfaceCard`, `QfNumberBadge`, `QfChip`, `QfTextField`, `HifzIntroOverlay` |
| `hifz` | `HifzGoalPage` (`lib/features/hifz/presentation/pages/hifz_goal_page.dart`) | `QfFormCard`, `QfCardDivider`, `QfSurahInlinePicker`, `QfSegmentedTabs`, `QfButton(dark, lg)` |
| `hifz` | `HifzHomePage` (`lib/features/hifz/presentation/pages/hifz_home_page.dart`) | `QfPlanSurface`, `QfSectionLabel`, `QfSurfaceCard`, `QfConsistencyHeatmap`, `fontVoice` |
| `hifz` | `HifzMurajaahPage` (`lib/features/hifz/presentation/pages/hifz_murajaah_page.dart`) | Wrapper `Scaffold` untuk `HifzMurajaahView` |
| `hifz` | `HifzRecitePage` (`lib/features/hifz/presentation/pages/hifz_recite_page.dart`) | `QfSectionLabel`, `QfSurfaceCard`, `QfChip`, `QfButton(ghost/primary/secondary)` |
| `hifz` | `HifzSessionPage` (`lib/features/hifz/presentation/pages/hifz_session_page.dart`) | `QfButton(dark, lg)`, `QfMiniToast`, `SessionVerseView`, `HifzMurajaahView` |
| `hifz` | `HifzSessionDebugPage` (`lib/features/hifz/presentation/pages/hifz_session_debug_page.dart`) | Layar galeri debug: `QfSectionLabel`, `QfSurfaceCard`, `StepIndicator`, `WordChip`, `RecordButton`, `ResultSummaryCard` |
| `qibla` | `QiblaPage` (`lib/features/qibla/presentation/pages/qibla_page.dart`) | Kanvas `paper` tanpa kartu, `QiblaCompassDial`, `QfButton(secondary)`, `QfErrorView` |
| `prayer_time` | `AdhanSettingsPage` (`lib/features/prayer_time/presentation/pages/adhan_settings_page.dart`) | `QfSurfaceCard`, `QfSectionLabel`, `QfSegmentedTabs`, `QfSettingsTile`, `QfButton(ghost, sm)`, `PrayerAlarmToggles` |
| `zakat` | `ZakatCalculatorPage` (`lib/features/zakat/presentation/pages/zakat_calculator_page.dart`) | Kanvas `paper` tanpa kartu, `QfSectionLabel`, `QfTextField`, `QfShimmer`, `QfSkeleton` |
| `zikir` | `ZikirCounterPage` (`lib/features/zikir/presentation/pages/zikir_counter_page.dart`) | Kanvas `paper`, `QfSectionLabel`, `QfSegmentedTabs`, `QfFieldSurface`, `QfButton(ghost/dark)`, `_TasbihArcPainter`, `_TasflowSheet` |

### 3.5 Fitur Analitik, Progres, Habit, Inspirasi, dan Bagikan

| Fitur | Layar / Berkas | Komponen Utama yang Dipakai |
| --- | --- | --- |
| `analytics` | `AnalyticsPage` (`lib/features/analytics/presentation/pages/analytics_page.dart`) | `QfSectionLabel`, `QfErrorView`, `DatePeriodTabs`, `PeriodNavigatorHeader`, `AnalyticsHeroCard`, `ReadingBarChart`, `QurafyConsistencyCalendar`, `AnalyticsEmptyState`, `AnalyticsPaywallOverlay`, `DayActivitySheet` |
| `weekly_recap` | `WeeklyRecapDetailPage` (`lib/features/weekly_recap/presentation/pages/weekly_recap_detail_page.dart`) | `QfButton`, `QfSectionLabel`, `QfSurfaceCard`, `QfFieldSurface`, `QfChip`, `QfNumberBadge`, `QfShimmer`, `QfSkeleton`, `QfErrorView`, `AnalyticsSectionCard`, `ReadingBarChart` |
| `journey` | `JourneyCalendarPage` (`lib/features/journey/presentation/pages/journey_calendar_page.dart`) | `QfShimmer`, `QfSkeleton`, `JourneyDayHeader`, `JourneyWeeksGrid`, `JourneyLegendFooter`, `JourneyTimelineView` |
| `habit_tracker` | `HabitTrackerPage` (`lib/features/habit_tracker/presentation/pages/habit_tracker_page.dart`) | `QfSurfaceCard`, `QfErrorView`, `QfSnackBar`, `HabitProgressHeader` (`QfPlanSurface`), `PrayerChecklist`, `AnimatedHabitList`, `HabitEmptyState` |
| `habit_tracker` | `HabitFormPage` (`lib/features/habit_tracker/presentation/pages/habit_form_page.dart`) | Layar *(via `Navigator.push`)*: `QfFormCard`, `QfCardDivider`, `QfTextField`, `QfInlineField`, `QfPill`, `QfSegmentedTabs`, `QfStepperRow`, `QfInlineTimePicker`, `QfButton(dark, lg)`, `QfSnackBar` |
| `milestone` | `MilestonePage` (`lib/features/milestone/presentation/pages/milestone_page.dart`) | Kanvas `paper` tanpa kartu, `QfSectionLabel`, `QfInfoDialog`, `QfErrorView`, `QfSkeleton`, `MilestoneTrophyTile` |
| `milestone` | `MilestoneActivityPage` (`lib/features/milestone/presentation/pages/milestone_activity_page.dart`) | Kanvas `paper` tanpa kartu, `QfErrorView`, `MilestoneTrophyTile` (grid 3 kolom) |
| `inspiration` | `InspirationPage` (`lib/features/inspiration/presentation/pages/inspiration_page.dart`) | `QfSectionLabel`, `QfErrorView`, `QfShimmer`, `InspirationCategoryCard`, `InspirationArabicText`, `InspirationCircleButton`, `InspirationCover` |
| `inspiration` | `InspirationDetailPage` (`lib/features/inspiration/presentation/pages/inspiration_detail_page.dart`) | `QfErrorView`, `InspirationCircleButton`, `InspirationCover`, `InspirationVerseCard` |
| `share_card` | `ShareCardPage` (`lib/features/share_card/presentation/pages/share_card_page.dart`) | `QfPaywallBottomSheet`, `QfProBadge`, `ShareCardPreview`, `ShareCardToolBar`, `ShareCardToolPanel`, `ShareCardActionsSheet` |
| `share_card` | `ShareCardSessionLoaderPage` (`lib/features/share_card/presentation/pages/share_card_session_loader_page.dart`) | Gate loader menuju `ShareCardSessionPage`; `QfButton(secondary)`, `QfErrorView` |
| `share_card` | `ShareCardSessionPage` (`lib/features/share_card/presentation/pages/share_card_session_page.dart`) | `QfPaywallBottomSheet`, `QfProBadge`, `ShareCardPreview`, `ShareCardToolBar`, `ShareCardActionsSheet` |

### 3.6 Fitur Pengaturan, Notifikasi, Langganan, dan Legal

| Fitur | Layar / Berkas | Komponen Utama yang Dipakai |
| --- | --- | --- |
| `settings` | `SettingsPage` (`lib/features/settings/presentation/pages/settings_page.dart`) | Layar (Tab 4): `QfSectionLabel`, `QfLoadingDialog`, `QfNativeConfirmDialog`, `ProfileCard`, `SettingsGroup`, `SettingsItem`, `LogoutButton`, `MilestonePreviewHost`, `showLanguagePicker` |
| `settings` | `BookmarksPage` (`lib/features/settings/presentation/pages/bookmarks_page.dart`) | `QfSegmentedTabs`, `QfErrorView`, `QfShimmer`, `QfVerseCardSkeleton`, `QfSnackBar`, `SavedVerseCard`, `AddBookmarkNoteSheet` |
| `settings` | `ReaderPreferencesPage` (`lib/features/settings/presentation/pages/reader_preferences_page.dart`) | `QfFormCard`, `QfCardDivider`, `QfSnackBar`, `QfPaywallBottomSheet`, `ReaderPreviewCard`, `MushafThemeSelector`, `ArabicFontSelector`, `ReciterPickerBottomSheet` |
| `notification` | `NotificationPage` (`lib/features/notification/presentation/pages/notification_page.dart`) | `QfSectionLabel`, `QfSegmentedTabs`, `QfErrorView`, `QfShimmer`, `QfSnackBar`, `NotificationItemCard`, `QfNotificationListSkeleton` |
| `notification` | `NotificationSettingsPage` (`lib/features/notification/presentation/pages/notification_settings_page.dart`) | `QfPlanSurface`, `QfButton(light, pill)`, `QfQurafyProWordmark`, `QfPaywallBottomSheet`, `QfErrorView`, `QfSendHourConflictSheet`, `QfSnackBar`, `ReminderSectionHeader`, `ReminderSectionCard`, `QuietHoursSection` |
| `notification` | `NotificationInfoPage` (`lib/features/notification/presentation/pages/notification_info_page.dart`) | `ReminderSectionHeader`, `ReminderSectionCard`, konstanta `QfSettingsTile.horizontalPadding` |
| `subscription` | `ManageSubscriptionPage` (`lib/features/subscription/presentation/pages/manage_subscription_page.dart`) | `QfPlanSurface`, `QfButton`, `QfSectionLabel`, `QfSurfaceCard`, `QfTextField`, `QfQurafyProWordmark`, `QfSnackBar`, `_RedeemCodeBottomSheet` |
| `subscription` | `ProPromotionPage` (`lib/features/subscription/presentation/pages/pro_promotion_page.dart`) | Paksa `QurafyTheme.dark`, parallax `SliverAppBar`, `QfPlanSurface`, `QfButton`, `QfQurafyProWordmark`, `QfSnackBar` |
| `subscription` | `SubscriptionPlansPage` (`lib/features/subscription/presentation/pages/subscription_plans_page.dart`) | Paksa `QurafyTheme.dark`, parallax `SliverAppBar`, `QfPlanSurface`, `QfSectionLabel`, `QfSurfaceCard`, `QfButton`, `QfProMedalBadge`, `QfQurafyProWordmark`, `QfErrorView`, `QfSnackBar` |
| `subscription` | `SupportQurafyPage` (`lib/features/subscription/presentation/pages/support_qurafy_page.dart`) | Paksa `QurafyTheme.dark`, parallax `SliverAppBar`, `QfPlanSurface`, `QfSectionLabel`, `QfSurfaceCard`, `QfSnackBar` |
| `legal` | `LegalPage` (`lib/features/legal/presentation/pages/legal_page.dart`) | `WebViewWidget`, `LinearProgressIndicator`, `QfErrorView` (dipakai rute `/legal/privacy` & `/legal/terms`) |

**Fitur tanpa direktori `pages/` (3 fitur):**
- `focus_lock` (`lib/features/focus_lock/presentation/widgets/`) — `FocusLockFailureListener`, `FocusLockStatusRefresh`, dan `FocusLockStatusTile` (dipasang di layar/sheet lain).
- `reminders` (`lib/features/reminders/presentation/widgets/`) — `ReminderPushListener` (headless listener di dashboard).
- `saved_verses` (`lib/features/saved_verses/presentation/widgets/`) — `SavedVerseCard` dan `AddBookmarkNoteSheet` (diimpor oleh `BookmarksPage` dan `MushafAyahSaveActions`).

---

## 4. Pola yang Berulang

### 4.1 Section Label
- **Standar aktif:** `QfSectionLabel` (`lib/core/widgets/cards/qf_section_label.dart`) dipakai di **24 berkas fitur** (sentence-case, `13.0` w500 `colors.muted`, opsional `onInfo` + `trailing`). Empat fitur membuat wrapper tipis di atasnya (`KhatamSummarySectionLabel` di `khatam_archive_summary.dart`, `_SectionTitle` di `group_analytics_page.dart`, `NotificationSectionHeader` di `notification_section_card.dart`, `ReminderSectionHeader` di `reminder_section_card.dart`).
- **Pola alternatif di form:** `QfFormCard(title: ...)` (`lib/core/widgets/cards/qf_form_card.dart`) menggantikan section label di luar kartu untuk layar form/preferensi.
- **Sisa pola lama / kustom:** 8 berkas masih membuat label lokal sendiri (mis. `_SectionHeader` di `habit_tracker_page.dart`, `SectionLabel` di `group_detail_misc.dart`, `_SectionTitle` di `group_member_analytics_page.dart`, `ShareCardSectionLabel` di `share_card_section_label.dart`), dan label eyebrow ber-tracking lebar (`letterSpacing: 0.5–1.2`) masih ditemukan di 11 berkas (lihat §6.3).

### 4.2 Kartu Permukaan
- **Kartu terang standar:** `QfSurfaceCard` (`lib/core/widgets/cards/qf_surface_card.dart`, `surface`, border 1px `edgeSoft`, `qfCardShadow`, radius 20px) dipakai di **49 berkas**; 4 fitur membungkusnya jadi kartu spesifik (`AnalyticsSectionCard`, `HomeCard`, `NotificationSectionCard`, `ReminderSectionCard`).
- **Kartu form:** `QfFormCard` (`lib/core/widgets/cards/qf_form_card.dart`, tanpa border, `qfCardShadow`, radius 20px) dipakai di **9 berkas** form & referensi (`create_plan_page.dart`, `create_group_page.dart`, `habit_form_page.dart`, `hifz_goal_page.dart`, `reader_preferences_page.dart`, `tajweed_info_page.dart`, dll.).
- **Kartu gelap tunggal (fokal point):** `QfPlanSurface` (`lib/core/widgets/cards/qf_plan_surface.dart`, 15 pemakai) menjaga prinsip maksimum satu massa gelap per layar (rujuk `docs/design-system.md` §2 & §9.5) di `habit_tracker_page`, `hifz_empty_page`, `hifz_home_page`, `khatam_empty_state`, `today_schedule_hero_card`, `khatam_group_home_page`, `group_analytics_page`, `notification_settings_page`, dan 4 layar `subscription`.
- **Layar tanpa kartu (kanvas `paper` bersih):** `milestone_page.dart`, `milestone_activity_page.dart`, `qibla_page.dart`, `zakat_calculator_page.dart`, dan `zikir_counter_page.dart` sengaja tidak membungkus konten dengan kartu.

### 4.3 Badge "Segera Hadir"
- **Visual badge:** Sepenuhnya seragam melalui `QfComingSoonBadge` (`lib/core/widgets/chips/qf_coming_soon_badge.dart`), saat ini terpasang di 2 lokasi: `lib/features/khatam_group/presentation/pages/create_group_page.dart` (opsi mode Khatam Bersama) dan `lib/features/read/presentation/widgets/focus_mode_sheet.dart`.
- **Pola non-badge (toast/snackbar):** Fitur yang belum rilis tanpa badge di tombol menampilkan `QfSnackBar` (`loginAppleComingSoon` di `login_page.dart`, `subRedeemComingSoon` di `manage_subscription_page.dart`, `subTrialSoon` di `pro_promotion_page.dart`, `subPlanPurchaseSoon` di `subscription_plans_page.dart`).

### 4.4 Empty State
- **Belum ada primitif `QfEmptyView` di `lib/core/widgets/`.** Terdapat 3 pola berulang yang dibuat terpisah di tiap fitur (15+ implementasi):
  1. **Hero gelap onboarding fitur** (`QfPlanSurface` + CTA `QfButton(light, lg)`): `KhatamEmptyState` (`khatam_empty_state.dart`), `_EmptyHero` (`khatam_group_home_page.dart`), `_EmptyHero` (`hifz_empty_page.dart`).
  2. **Ikon dalam lingkaran/kotak `edgeSoft` (52–64px) + judul + subjudul:** `notification_page.dart`, `bookmarks_page.dart`, `group_history_page.dart` (`_HistoryEmpty`), `weekly_recap_detail_page.dart` (`_EmptyWeekView` dalam `QfSurfaceCard`), `HabitEmptyState` (`habit_empty_state.dart`), `AnalyticsEmptyState` (`analytics_empty_state.dart`), `HomeEmptyState` (`home_empty_state.dart`).
  3. **Teks tenang terpusat** untuk hasil pencarian kosong atau riwayat kosong: `surah_page.dart`, `inspiration_page.dart` (`_Empty`), `manage_subscription_page.dart`, `khatam_archive_page.dart` (`_ArchiveEmptyView`).

### 4.5 Error View
- **Standar layar penuh:** `QfErrorView` (`lib/core/widgets/qf_error_view.dart`) dipakai di **22 berkas** layar/fitur dengan `ErrorCategory` (`server`/`network`/`system`) dan tombol coba lagi `QfButton(dark, md)`.
- **Pola kompak dalam kartu/sheet (belum ada varian core):** Ketika konteks sekitar tidak boleh hilang, fitur membangun kartu error lokal: `HomeCardError` (`lib/features/home/presentation/widgets/home_card_error.dart`), `_ErrorGroupCard` (`khatam_group_progress_card.dart`), `_TafsirErrorCard` (`tafsir_page.dart`), serta tampilan error inline di `manage_subscription_page.dart` dan `reciter_picker_bottom_sheet.dart`.

### 4.6 Navigasi Bawah
- **Satu-satunya implementasi:** `HomeScreen` (`lib/features/dashboard/home_screen.dart`), menampung 5 cabang `StatefulShellRoute.indexedStack` (`lib/core/router/app_router.dart`).
- **Spesifikasi aktual:** Material `BottomNavigationBar` (`BottomNavigationBarType.fixed`), latar `colors.surface`, garis atas 1px `colors.edgeSoft`, warna aktif `colors.ink`, pasif `colors.faint`, **ikon saja tanpa teks** (`showSelectedLabels: false`, `showUnselectedLabels: false`, label tetap diisi untuk semantik). Item ke-5 (Akun) memakai `_NavbarAvatar` (`QfAvatar` 24×24 dalam cincin `1.5px colors.ink` saat aktif / `1.0px colors.edgeSoft` saat pasif).
- **Mode tamu:** `GuestShell` (`lib/features/dashboard/guest_shell.dart`) sengaja tidak memasang navigasi bawah.

### 4.7 Bottom Sheet
- **Belum ada primitif pembungkus `QfBottomSheet` di `lib/core/widgets/`.** Terdapat **27 pemanggilan `showModalBottomSheet` di 25 berkas** dan 21 berkas `*_sheet.dart`, dengan dua pola wadah:
  1. `backgroundColor: Colors.transparent` lalu child menggambar `Container` bersudut atas membulat sendiri (12 lokasi, mis. `qf_paywall_bottom_sheet.dart`, `qf_mushaf_ayah_sheet.dart`, `khatam_plan_page.dart`, `recovery_plan_sheet.dart`, `day_activity_sheet.dart`, `create_group_page.dart`).
  2. `backgroundColor: colors.surface` + `RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: ...))` langsung di `showModalBottomSheet` (15 lokasi, mis. `reading_sessions_sheet.dart`, `qf_send_hour_conflict_sheet.dart`, `hifz_empty_page.dart`, `add_bookmark_note_sheet.dart`, `reciter_picker_bottom_sheet.dart`, `player_settings_sheet.dart`).
- **Handle geser:** Material `showDragHandle` tidak dipakai sama sekali (0 lokasi); semua sheet menggambar pill `Container` manual (`36×4` di 12 sheet, `32×4` di `qf_mushaf_ayah_sheet.dart` dan `ready_to_read_sheet.dart`). Hanya `media_player` yang punya helper header sheet lokal (`lib/features/media_player/presentation/widgets/player_sheet_header.dart`).

---

## 5. Aturan Aksesibilitas yang Sudah Dipakai di Kode

| Aspek | Bukti Implementasi di Kode | Celah Aksesibilitas Saat Ini |
| --- | --- | --- |
| **Target sentuh** | `QfButtonSize.lg` = `48.0` (`qf_button.dart`); `QfCircleButton` = `44.0` (`qf_circle_button.dart`); `QfTextField` ~48px (`qf_text_field.dart`); `QfSettingsTile` ~50px (`qf_settings_tile.dart`); `BoxConstraints(minHeight: 48.0)` di `create_plan_page.dart`; hit box 48×48 tombol tutup di `pro_promotion_page.dart`; `MaterialTapTargetSize.padded` di `location_permission_page.dart` & `pro_promotion_page.dart`; tombol "Selengkapnya" `minHeight: 44` di `qf_verse_card.dart`. | `QfButton` memakai `MaterialTapTargetSize.shrinkWrap` (membuat `sm` 28px & `md` 40px di bawah 44px; juga di 12 berkas lain); tidak ada pemakaian `kMinInteractiveDimension` (0 lokasi); ikon info `QfSectionLabel` hanya 22×22px, `QfStepButton` 32px, `PeriodNavigatorHeader` 36×36px, play button di `qf_word_tooltip.dart` 27px & `qf_reciter_avatar_with_sound_wave.dart` 26px, `QfHabitCheckDot` 20px tanpa padding hit area. |
| **Label semantik & tooltip** | `Semantics(...)` dipakai di **34 tempat / 27 berkas**, termasuk `qf_section_label.dart`, `qf_habit_check_dot.dart`, `qf_pro_badge.dart`, `hifz_session_page.dart`, `today_schedule_hero_card.dart`, `player_transport_controls.dart`, `milestone_trophy_tile.dart`, dan layar `subscription`. `ExcludeSemantics` dipakai di `qf_flowing_word.dart` & `reveal_arabic_word.dart`. `semanticLabel` di 5 berkas gambar/ikon. `Tooltip` berdiri sendiri di 10 lokasi (`qf_reciter_audio_avatar.dart`, `player_transport_controls.dart`, dll.), dan 38 dari 93 `IconButton` memakai `tooltip`. | `MergeSemantics`: 0 lokasi. 55 dari 93 `IconButton` tidak punya `tooltip` (termasuk tombol Play, Favorite, Bookmark di `qf_verse_card.dart`). Banyak tombol kustom `GestureDetector`/`InkWell` (`QfButton`, `QfCircleButton`, `QfPill`, `QfSegmentedTabs`, `QfDateField`, `QfStepButton`) tidak membungkus `Semantics`. `QfQuranMarquee` belum diberi `ExcludeSemantics`. |
| **Reduced motion** | `MediaQuery.disableAnimationsOf(context)` / `disableAnimations` sudah dicek di **18 berkas**: `app_router.dart`, `physical_timer_shell.dart`, `onboarding_intro_page.dart`, `qibla_page.dart`, `qibla_compass_dial.dart`, `hifz_session_page.dart`, `hifz_intro_overlay.dart`, `step_indicator.dart`, `analytics_paywall_overlay.dart`, `animated_top_banner_host.dart`, `dashboard_header.dart`, `dashboard_shortcut_menu.dart`, `group_invitations_block.dart`, `ambient_video_backdrop.dart`, `player_artwork.dart`, `player_transport_controls.dart`, `trophy_reveal_dialog.dart`, dan 3 layar `subscription`. | Belum ada helper durasi sadar reduced-motion di `lib/core/design_system/theme.dart` (rujuk `docs/design-system.md` §6). Animasi di mayoritas primitif core (`QfShimmer`, `QfLoadingDialog`, `QfQuranMarquee`, `QfReciterAudioAvatar`, `QfReciterAvatarWithSoundWave`, `QfSegmentedTabs`, `QfPill`, `QfHabitCheckDot`, `MushafGestureHintOverlay`) dan 2 pemakai `flutter_animate` (`splash_page.dart`, `notification_page.dart`) belum mengecek `disableAnimations`. |
| **Kontras & tema** | Palet light/dark terpisah secara eksplisit di `colors.dart`, `tajweed_colors.dart`, `recitation_feedback_colors.dart`, dan 8 `MushafTheme` (`mushaf_theme.dart`) termasuk catatan khusus di `colors.dart` soal `accentFaint` pada dark mode dan `TrophyPalette` gelap agar teks putih kontras. | Belum ada dukungan `highContrast` (0 lokasi), `accessibleNavigation` (0 lokasi), maupun `boldText` (0 lokasi). |
| **Teks Arab & Dynamic Type** | `TextDirection.rtl` eksplisit di **83 tempat / 41 berkas**, `letterSpacing: 0.0` dijaga di `typography.dart`, dan ukuran font Arab independen dapat diatur pengguna (`ReaderPreferencesPage`). `MediaQuery.textScalerOf(context)` dicek di `qf_verse_card.dart` dan `share_card_fit_text.dart`. | Tidak ada manajemen `Focus` / focus ring keyboard di seluruh `lib/` (rujuk `docs/design-system.md` §13; `FocusNode` hanya dipakai untuk input teks di 6 berkas). |

---

## 6. Celah di Kode Saat Ini

### 6.1 Warna Hardcode di Luar `lib/core/design_system/`

Di luar `lib/core/design_system/`, ditemukan **196 `Color(0x...)` di 33 berkas** dan **474 `Colors.*` monokrom di 103 berkas** (`Colors.white`/`Colors.black` dan turunannya; nol `Colors.red`/`green`/`amber`). Sebagian merupakan kebocoran token, sebagian lagi palet domain yang belum dipindah ke `lib/core/design_system/`:

- **Bypass token hijau (`accent`/`chart`/`accentDeep`):**
  - `lib/core/widgets/qf_progress_bar.dart` (`#86EFAC`, `#22C55E`, `#15803D`) — juga memakai gradasi, bertentangan dengan `docs/design-system.md` §7.6.
  - `lib/core/widgets/qf_consistency_heatmap.dart` (`#86EFAC`, `#22C55E`, `#15803D`, `#4ADE80`, `#16A34A`).
  - `lib/core/widgets/qf_loading_dialog.dart` (`#16A34A`, `#059669`, `#0D9488`, `#10B981`, `#22C55E`).
  - `lib/core/widgets/audio/qf_reciter_avatar_with_sound_wave.dart` & `lib/core/widgets/reader/qf_reciter_audio_avatar.dart` (keduanya menyalin `#86EFAC`, `#22C55E`, `#4ADE80`).
  - `lib/features/media_player/presentation/widgets/player_gradient_track_shape.dart` (`#22C55E`, `#15803D`, `#065F46`), `lib/features/analytics/presentation/widgets/reading_bar_chart.dart` (`#065F46`, `#064E3B`), dan `lib/features/subscription/presentation/pages/manage_subscription_page.dart` (`#4ADE80`).
- **Bypass token merah `danger` & tambahan pink di luar palet:**
  - `lib/core/widgets/buttons/qf_destructive_button.dart` (`#EF4444`, `#FEF2F2`, `#FEE2E2`, `#241414`, `#3F1D1D`) dan `lib/core/widgets/qf_native_confirm_dialog.dart` (`#EF4444`) tidak membaca `colors.danger`.
  - Pink favorit `#FB7185` di-hardcode terpisah di 3 berkas: `lib/core/widgets/qf_verse_card.dart`, `lib/core/widgets/reader/mushaf/mushaf_line_row.dart`, dan `lib/core/widgets/reader/mushaf/qf_mushaf_ayah_sheet.dart`.
- **Emas / kuning di luar palet putih–hitam–hijau:**
  - `lib/core/widgets/qf_pro_badge.dart` (21 hex hijau gradasi & emas medali Pro), `lib/features/subscription/presentation/pages/subscription_plans_page.dart` (badge emas eksklusif), `lib/features/subscription/presentation/pages/pro_promotion_page.dart` (`#FACC15` bintang ulasan), dan `lib/features/habit_tracker/presentation/widgets/habit_check_tile.dart` (`#CA8A04`).
- **Netral hitam/abu hardcode menduplikasi `ink`/`planSurface`:** `lib/core/widgets/buttons/qf_button.dart` (`#3A3F42`, `#0D0F10`, `#0A0A0A`), `lib/features/khatam_group/presentation/widgets/group_lobby_view.dart`, `lib/features/hifz/presentation/widgets/hifz_murajaah_view.dart`, `lib/features/subscription/presentation/pages/pro_promotion_page.dart`, `lib/features/subscription/presentation/pages/subscription_plans_page.dart`.
- **Palet domain khusus yang belum dipusatkan di `lib/core/design_system/`:**
  - `lib/core/widgets/physical/physical_timer_shell.dart` (`_Palette` gelap fokus, 10 hex).
  - `lib/features/home/presentation/widgets/prayer_widget.dart` (preset langit waktu shalat, 8 hex — nilainya berbeda dari `docs/design-system.md` §12.2).
  - `lib/features/share_card/` (`share_card_gradient.dart` 22 hex + 5 berkas kartu bagikan).
  - `lib/features/milestone/presentation/widgets/` (`trophy_badge.dart` 21 hex, `trophy_reveal_dialog.dart` 14 hex, `trophy_share_card.dart` 10 hex di luar `TrophyPalette`).
  - `lib/features/khatam/presentation/widgets/feel_after_read_overlay.dart` (10 hex putih transparan).

### 6.2 Ukuran, Radius, Tipografi, Shadow, dan Motion Hardcode

- **Radius:** Terdapat **310 `BorderRadius.circular(N)` hardcode** dibanding 141 pemakaian `QurafySpacing.radius*`. Nilai paling sering dipakai (`16`, `14`, `10`, `20`, `24`, `28`) tidak tersedia di `QurafySpacing`, sementara `12`, `100`, dan `999` sering ditulis langsung alih-alih `radiusXl`/`radiusPill`. Komentar di `qf_stat_grid.dart` menyebut radius 12 padahal `radiusLg` bernilai `8.0`.
- **Spacing:** 1.277 `SizedBox(height/width: N)` dan 940 `EdgeInsets.*(...)` masih ditulis angka langsung (dibanding 1.762 pemakaian `QurafySpacing.*`).
- **Tipografi mentah & risiko tipe `int`:** Terdapat **90 pemanggilan `TextStyle(...)` mentah** di 34 berkas (terbanyak: `feel_after_read_overlay.dart` 16×, `today_schedule_hero_card.dart` 15×, `habit_progress_header.dart` 6×; juga di primitif `qf_text_field.dart`, `qf_inline_time_picker.dart`, `qf_circle_button.dart`, `qf_session_history_row.dart`). Selain itu, 3 primitif core masih memakai literal integer untuk `fontSize` (melanggar aturan `AGENTS.md` §2.10): `lib/core/widgets/chips/qf_chip.dart` (`fontSize: 11`), `lib/core/widgets/nav/qf_settings_tile.dart` (`fontSize: 15`), dan `lib/core/widgets/qf_loading_dialog.dart` (`fontSize: 21`).
- **Shadow:** 77 pemanggilan `BoxShadow(...)` di 47 berkas di luar `qfCardShadow`/`QfPlanSurface` (mis. `qf_consistency_heatmap.dart` 7×, `analytics_skeleton.dart` 4×, `dashboard_shortcut_cards.dart` 4×, `group_lobby_view.dart` 4×).
- **Motion:** `QurafyTheme.motion*` hanya dipakai **9 kali di 5 berkas** (`focus_mode_sheet.dart`, `pro_promotion_page.dart`, `subscription_plans_page.dart`, `free_plan_card.dart`, `subscription_plan_card.dart`), sedangkan **194 `Duration(milliseconds: N)`** ditulis langsung di 88 berkas (paling umum: `180ms`, `300ms`, `220ms`, `240ms`, `200ms`).

### 6.3 Komponen Serupa dengan Implementasi Ganda / Berbeda

| Peran UI | Implementasi A (Primitif / Utama) | Implementasi B (Duplikat / Divergen) |
| --- | --- | --- |
| **Avatar audio qari** | `QfReciterAvatarWithSoundWave` (`lib/core/widgets/audio/qf_reciter_avatar_with_sound_wave.dart`) | `QfReciterAudioAvatar` (`lib/core/widgets/reader/qf_reciter_audio_avatar.dart`) — menyalin algoritma gelombang, durasi 2000ms/350ms, dan 3 hex hijau identik |
| **Kartu permukaan** | `QfSurfaceCard` & `QfFormCard` (`lib/core/widgets/cards/`) | 74 `Container`/`BoxDecoration` manual di 54 berkas (termasuk `qf_consistency_heatmap.dart`, `qf_stat_grid.dart`, `focus_lock_status_tile.dart`, `group_member_analytics_page.dart`) |
| **Permukaan gelap** | `QfPlanSurface` (`lib/core/widgets/cards/qf_plan_surface.dart`) | 6 berkas menggambar gradasi `planSurfaceStart → planSurfaceEnd` manual (`home_analytics_tile.dart`, `subscription_plan_card.dart`, `scan_qr_page.dart`, `group_invitations_block.dart`, `group_detail_primitives.dart`, `qf_verse_reader_shell.dart`) |
| **Tombol bulat/tutup** | `QfCircleButton` (`lib/core/widgets/buttons/qf_circle_button.dart`, hanya 2 pemakai) | 5 duplikat lokal: `InspirationCircleButton`, `_PlansCloseButton`, `_SupportCloseButton`, `_CloseButton` (`khatam_completion_page.dart`), `_OverlayCloseButton` (`analytics_paywall_overlay.dart`) |
| **Section label** | `QfSectionLabel` (`lib/core/widgets/cards/qf_section_label.dart`) | 8 label kustom (`habit_tracker_page.dart`, `hifz_goal_page.dart`, `create_group_page.dart`, `khatam_empty_state.dart`, `group_member_analytics_page.dart`, `group_detail_misc.dart`, `focus_mode_sheet.dart`, `share_card_section_label.dart`) + 11 berkas label eyebrow ber-tracking lebar |
| **Empty state** | Tidak ada primitif core | 15+ implementasi mandiri di tiap fitur (`AnalyticsEmptyState`, `HabitEmptyState`, `HomeEmptyState`, `KhatamEmptyState`, dll.) |
| **Error view** | `QfErrorView` (`lib/core/widgets/qf_error_view.dart`) | `_ErrorView` layar penuh kustom di `group_member_analytics_page.dart` + 6 tampilan error kartu/inline lokal |
| **Bottom sheet** | Tidak ada wrapper core | 27 panggilan `showModalBottomSheet` terpecah jadi 2 strategi background, 3 radius atas (`20`/`24`/`28`), dan 2 ukuran drag handle (`32×4`/`36×4`); `useSafeArea: true` hanya di 3 dari 27 lokasi |
| **Toast / Snackbar** | `QfSnackBar` → meneruskan ke `QfMiniToast` | 4 berkas masih memanggil `ScaffoldMessenger.of(context).showSnackBar` langsung (`journey_calendar_page.dart`, `media_player_page.dart`, `qari_picker_sheet.dart`, `zakat_calculator_page.dart`) |
| **Dialog konfirmasi** | `QfNativeConfirmDialog` (`lib/core/widgets/qf_native_confirm_dialog.dart`) | Cabang manual `CupertinoActionSheet`/`AlertDialog` di `habit_tracker_page.dart` dan `AlertDialog` langsung di `create_plan_page.dart` & `group_detail_view_page.dart` |
| **Avatar umum** | `QfAvatar` (`lib/core/widgets/avatar/qf_avatar.dart`) | `QurafyAvatar` terpisah di `lib/features/tafsir/presentation/widgets/qurafy_avatar.dart` |
| **Primitif mati / tak terpakai** | `QfHeroBanner` (`lib/core/widgets/cards/qf_hero_banner.dart`) | 0 pemakai di seluruh `lib/`; juga `overlay_support` di `pubspec.yaml` tanpa pemanggilan aktif, serta parameter mati `maxWidth` di `qf_pill.dart` dan `domainColor` di `qf_watermark.dart` |

### 6.4 Ketidaksinkronan Kode dengan `docs/design-system.md` & Aturan Proyek

- **Font UI & Wordmark tidak ter-bundle:** `lib/core/design_system/typography.dart` meminta `Inter` dan `Lora`, tetapi `pubspec.yaml` dan `assets/fonts/` hanya membundel 4 font Arab (`KFGQPC Uthmanic Hafs`, `Amiri Quran`, `Scheherazade New`, `IndoPak Nastaleeq`). Akibatnya `fontVoice` jatuh ke font serif OS, berlawanan dengan prinsip penguncian `Lora` di `docs/design-system.md` §3.1.
- **Konstanta & ukuran default font Arab:** `lib/core/design_system/typography.dart` memiliki typo nama konstanta publik `defaulQuranFont = 'indopak'` (kurang huruf `t`), ukuran default `36.0` (dokumen §3.2 menyebut `32sp`), dan `QurafyTypography.standard.arabic` memakai `KFGQPC Uthmanic Hafs` sementara `getArabicTextStyle` default ke `IndoPak Nastaleeq`.
- **Token `miss` dan `danger` merah:** `lib/core/design_system/colors.dart` mendefinisikan `miss` bernuansa merah (`#E7000B` 10% / `#EF4444` 10%) serta `danger` merah, dan `qf_destructive_button.dart` merender tombol destruktif merah sejak awal—berbeda dari prinsip netral di `docs/design-system.md` §2 & §7.1/§7.4.
- **Layar tidak terdaftar di `go_router` & impor lintas fitur:** 3 layar aktual (`HabitFormPage`, `CreateGroupPage`, `ScanQrPage`) dibuka lewat `Navigator.push(MaterialPageRoute(...))` tanpa rute di `lib/core/router/app_router.dart`; beberapa halaman mengimpor widget fitur lain secara langsung (`onboarding_intro_page.dart` & `settings_page.dart` → `milestone/widgets`, `bookmarks_page.dart` → `saved_verses/widgets`, `weekly_recap_detail_page.dart` & `khatam_archive_page.dart` & `group_analytics_page.dart` → `analytics/widgets`, `home_page.dart` & `group_reader_page.dart` → `khatam/widgets`).
- **Detail kecil navigasi bawah:** `lib/features/dashboard/home_screen.dart` memiliki 5 tab (dokumen §8 masih menyebut 4 tab) dan tiga ekspresi ternary mati yang mengembalikan ikon sama untuk state aktif maupun pasif (`home`, `bookOpen`, `target`).
