# Qurafy — Design System

**Target implementasi:** Flutter (Material 3 / custom `ThemeExtension`), bukan port langsung dari Tailwind — token & prinsip diterjemahkan ke idiom Flutter.

---

## 1. Prinsip Desain

Diturunkan langsung dari cara Tadabbur membangun antarmukanya:

1. **Kertas, bukan layar.** Warna dasar disebut `paper`/`surface`, bukan `background`. Tujuannya membuat layar terasa seperti mushaf, bukan aplikasi teknis.
2. **Tenang secara default, tegas saat perlu.** Elemen aksi sekunder (tombol play, menu) transparan/pudar sampai di-hover atau di-fokus; hanya elemen yang sedang aktif (ayat terputar, target hari ini) yang mendapat warna aksen penuh.
3. **Satu set token semantik, banyak tema.** Semua komponen memakai nama warna semantik (`ink`, `body`, `muted`, `accent`, dst) — tema (`light`, `dark`, `mushaf`, `night`, dst) tinggal mengganti nilai token, komponen tidak berubah.
4. **Teks Arab diperlakukan berbeda.** Tidak pernah diberi letter-spacing, ukurannya independen dari skala tipografi UI (`--arabic-size` sendiri), dan searah kanan-ke-kiri (`dir="rtl"`) secara eksplisit.
5. **Motion untuk mengarahkan perhatian, bukan hiasan.** Transisi halus (100–200ms), dan wajib menghormati `prefers-reduced-motion` / setting aksesibilitas serupa.
6. **Reading boundary terlihat, bukan cuma dipaksa backend.** Batas visual (state locked/disabled) dipakai untuk merefleksikan hard reading boundary Khatam Plan — user *melihat* kenapa sesuatu tidak bisa disentuh, bukan sekadar mendapat error.

---

## 2. Color Tokens

Diadaptasi dari `layout.css` Tadabbur. Nama token dipertahankan sama persis agar mudah dipetakan lintas platform (web ⇄ Flutter).

| Token | Peran | Light | Dark |
|---|---|---|---|
| `paper` | Warna dasar layar (bukan card) | `#FAF9F7` | `#171412` |
| `surface` | Permukaan elemen (card, sheet, app bar) | `#FFFFFF` | `#211D1A` |
| `edge` | Border/divider tegas | `#E7E5E4` | `#35302B` |
| `edgeSoft` | Border/divider halus, chip background | `#F0EFED` | `#2A2622` |
| `ink` | Teks judul/heading, teks Arab | `#1C1917` | `#F5F5F4` |
| `body` | Teks paragraf utama | `#44403C` | `#D6D3D1` |
| `muted` | Teks sekunder (label, meta info) | `#78716C` | `#A8A29E` |
| `faint` | Teks tersier (timestamp, placeholder) | `#A8A29E` | `#78716C` |
| `accent` | Warna aksi utama & progress | `#047857` | `#34D399` |
| `accentSoft` | Background elemen aktif (chip, highlight) | accent 12% di atas surface | accent 16% alpha |
| `onAccent` | Teks/ikon di atas `accent` | `#FFFFFF` | `#0C0A09` |
| `chart` | Warna grafik progress khatam | `#047857` | `#059669` |

> **Catatan implementasi Flutter:** definisikan sebagai `ThemeExtension<QurafyColors>` agar dapat diakses via `Theme.of(context).extension<QurafyColors>()`, sama seperti `@theme inline` di Tailwind — satu sumber token, dipakai di seluruh widget tanpa hardcode hex.

### 2.1 Tema Bawaan (mengikuti struktur Tadabbur)
MVP Qurafy cukup 2 tema (`light`, `dark`); struktur token di atas sudah disiapkan agar tema tambahan (mis. `mushaf` — kertas krem/tinta sepia, seperti di Tadabbur) bisa ditambah di roadmap tanpa mengubah komponen.

| Tema | Karakter | Status |
|---|---|---|
| `light` | Default, kertas putih-krem, aksen hijau tua | MVP |
| `dark` | Ink terang di atas coklat gelap, aksen hijau mint | MVP |
| `mushaf` | Kertas krem mushaf Madinah, tinta sepia, aksen emas | Roadmap |

---

## 3. Typography

### 3.1 Font
| Peran | Font | Fallback chain |
|---|---|---|
| Teks Arab (Al-Qur'an) | KFGQPC Uthmanic Hafs (self-hosted) | Amiri Quran → Scheherazade New → Noto Naskh Arabic → serif |
| Teks UI (Latin/Indonesia) | Font sistem / Inter | sans-serif |

### 3.2 Skala
Teks Arab **tidak** memakai skala tipografi UI biasa — punya token ukuran sendiri (`arabicSize`, default setara `2rem`/32sp), independen dan bisa diatur user (font size setting, sudah ada di PRD §4).

| Style | Ukuran | Penggunaan |
|---|---|---|
| `arabic` | user-adjustable (default 32sp) | Ayat Al-Qur'an — `leading: loose`, tanpa letter-spacing |
| `heading` | 20–24sp, semibold | Judul layar, nama surah |
| `body` | 15sp, regular, `leading: relaxed` | Terjemahan ayat, teks konten |
| `label` | 13sp, medium | Chip nomor ayat, badge status |
| `caption` | 12sp, regular | Meta info, timestamp, helper text |

### 3.3 Aturan Teks Arab
- Selalu `TextDirection.rtl` untuk blok ayat.
- `letterSpacing: 0` — dipertahankan mutlak, tracking apa pun merusak sambungan huruf Arab.
- Nomor ayat ditampilkan dalam angka Arab (٣٢), bukan Latin, di ukuran ~60% dari `arabicSize`, warna `accent`.

---

## 4. Spacing & Radius

Skala 4px, konsisten dengan pola Tailwind di repo referensi (`gap-1`, `py-6`, `px-2.5`, dst → dikonversi ke kelipatan 4).

| Token | Nilai | Contoh pemakaian |
|---|---|---|
| `space-1` | 4 | gap ikon-teks kecil |
| `space-2` | 8 | padding chip, gap tombol |
| `space-3` | 12 | padding internal card kecil |
| `space-4` | 16 | padding standar card/sheet |
| `space-6` | 24 | jarak antar-ayat (`VerseCard` di Tadabbur pakai `py-6` antar item) |
| `space-8` | 32 | jarak antar-section layar |

| Radius | Nilai | Pemakaian |
|---|---|---|
| `radius-sm` | 4 | focus ring |
| `radius-md` | 6 | tombol, input, chip |
| `radius-lg` | 8–12 | card, highlight ayat aktif |
| `radius-pill` | 999 | badge status, avatar |

---

## 5. Elevation & Border

Repo referensi **hampir tidak memakai shadow** — pemisahan visual dilakukan lewat `border` tipis (`edge` / `edgeSoft`), bukan drop shadow. Ini dipertahankan di Flutter:

- Card/sheet dipisahkan dari `paper` dengan `Border.all(color: edgeSoft, width: 1)`, bukan `BoxShadow`.
- Shadow **hanya** dipakai untuk elemen yang benar-benar mengambang di atas konten lain (bottom sheet modal, dialog) — tetap soft (`opacity ≤ 0.08`, `blur` besar, `offset` kecil).
- Divider antar-item list (mis. antar hari di schedule list) = `border-bottom: 1px solid edgeSoft`, hilang di item terakhir.

---

## 6. Motion

| Token | Durasi | Easing | Pemakaian |
|---|---|---|---|
| `motion-fast` | 100ms | ease-out | hover/tap state warna |
| `motion-base` | 150–200ms | ease-in-out | expand/collapse (tafsir panel, accordion), fade opacity |
| `motion-slide` | 200–250ms | ease-out | bottom sheet, side panel masuk/keluar |

**Wajib:** semua durasi di atas dikalikan 0 (instan) jika sistem mengaktifkan reduce-motion — persis pola `dur()` helper di Tadabbur (`prefers-reduced-motion` → return 0).

---

## 7. Komponen Inti (dipetakan dari repo referensi → konteks Qurafy)

| Komponen di Tadabbur | Fungsi asal | Padanan di Qurafy | Catatan adaptasi |
|---|---|---|---|
| `VerseCard` | Satu ayat + terjemahan + action row (play, tafsir, copy) | `VerseCard` di Reader/Focus Mode | Action row disederhanakan: di Focus Mode, hanya elemen milik hari berjalan yang interaktif — ayat di luar boundary schedule tampil **redup/disabled**, bukan disembunyikan (transparansi memberi tahu "ada, tapi belum waktunya"). |
| `TafsirPanel` | Panel expand tafsir per-ayat | Tidak dipakai MVP (Notes/Tafsir = non-goal) | Disiapkan sebagai pola *expandable panel* untuk fitur serupa di Phase 3. |
| `ActivityBar` / `Sidebar` | Navigasi utama (surah, search, notes, progress) | `BottomNavigationBar`: Home, Today, Plan, Settings | Web pakai rail kiri; mobile MVP pakai bottom nav 4 item, ikon linework tipis konsisten (bukan filled solid) mengikuti gaya ikon Tadabbur. |
| `ProgressView` | Ringkasan progres baca | `ProgressCard` di Dashboard | Progress bar pakai warna `chart` token, bukan `accent` polos, agar konsisten dengan grafik lain nantinya. |
| `Minimap` | Navigasi cepat posisi dalam surah | Tidak di MVP | Ide dicatat untuk *jump to page* di dalam Khatam Plan Detail (Phase 2). |
| `SelectionPopover` | Menu kontekstual saat teks di-select | Tidak di MVP | — |
| `NowPlayingPill` | Pill mengambang status audio | Tidak di MVP (audio = Phase 3) | — |
| `SettingSelect` | Dropdown setting dengan preview tema | `SettingsTile` (theme, reader mode, font size) | Swatch tema tetap menampilkan warna asli temanya sendiri (bukan warna tema aktif) — pola ini dipertahankan agar user bisa preview tema lain sebelum memilih. |

---

## 8. Komponen Baru — Khusus Domain Khatam Plan

Tidak ada padanan langsung di Tadabbur (yang murni reader), didesain mengikuti prinsip §1:

### 8.1 `TodayScheduleCard`
Card utama Dashboard. Menampilkan `Day N/Total`, range halaman target, progress bar (`chart` token), dan CTA `Continue Reading`.
- State kosong (belum baca hari ini): border `edge`, CTA warna `accent` solid.
- State partial: progress bar terisi sebagian, CTA tetap `Continue Reading`.
- State completed: card beralih ke `accentSoft` background, ikon checklist, CTA berubah jadi label read-only "Selesai hari ini".

### 8.2 `ScheduleBoundaryLock`
Overlay/state pada halaman Reader ketika user scroll melewati batas hari (§5.4 PRD). Bukan blocking modal — cukup indikator inline halus (mirip `word-selected` underline di Tadabbur): teks di luar boundary tampil dengan opacity turun + label kecil "Bagian besok" di tepi, tombol completion disembunyikan untuk konten itu.

### 8.3 `PlanTimelineList`
List `PlanSchedule` per hari (Plan Detail screen). Item: `day_number`, tanggal, range halaman, status chip (`completed` = `accentSoft` + ikon centang; `missed` = warna netral `muted` dengan ikon jam, **bukan warna merah/error** — missed day bukan kesalahan sistem, jadi tidak diberi visual "danger").

### 8.4 `RegenerateConfirmSheet`
Bottom sheet konfirmasi saat regenerate/ubah target date. Mengikuti pola `motion-slide`, isi penjelasan singkat "riwayat bacaanmu tidak akan hilang" (menegaskan Rule §5.7 PRD secara visual, bukan cuma copy teknis).

---

## 9. Ikonografi

Mengikuti gaya `Icon.svelte` Tadabbur: **line icon, stroke tipis (~1.5px), tanpa fill**, konsisten di seluruh nav dan action button. Ikon solid/filled hanya dipakai untuk menandai state *aktif* (mis. ikon home terisi saat berada di tab Home).

---

## 10. Aksesibilitas

- Kontras teks vs background minimum WCAG AA (4.5:1) di kedua tema.
- Focus indicator konsisten: ring 2px warna `accent` 55% opacity, offset 1px (dipertahankan identik dari `:focus-visible` Tadabbur) — relevan untuk Flutter web/tablet dengan keyboard/trackpad.
- Semua state warna (completed/missed) dibantu ikon + label teks, tidak mengandalkan warna saja (colorblind-safe), sejalan dengan keputusan §8.3 di atas untuk tidak memakai merah pada `missed`.
