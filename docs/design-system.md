# Qurafy — Design System

**Referensi:** [github.com/fahreziadh/tadabbur](https://github.com/fahreziadh/tadabbur) — Quran web reader dengan bahasa visual "kertas & tinta" yang tenang, minim distraksi, dan sadar konteks ibadah.
**Target implementasi:** Flutter (Material 3 / custom `ThemeExtension`), bukan port langsung dari Tailwind — token & prinsip diterjemahkan ke idiom Flutter.

---

## 1. Prinsip Desain

Diturunkan langsung dari cara Tadabbur membangun antarmukanya:

1. **Kertas, bukan layar.** Warna dasar disebut `paper`/`surface`, bukan `background`. Tujuannya membuat layar terasa seperti mushaf, bukan aplikasi teknis.
2. **Tenang secara default, tegas saat perlu.** Elemen aksi sekunder (tombol play, menu) transparan/pudar sampai di-hover atau di-fokus; hanya elemen yang sedang aktif (ayat terputar, target hari ini) yang mendapat warna aksen penuh.
3. **Satu set token semantik, banyak tema.** Semua komponen memakai nama warna semantik (`ink`, `body`, `muted`, `accent`, dst) — tema (`light`, `dark`, `mushaf`, `night`, dst) tinggal mengganti nilai token, komponen tidak berubah.
4. **Teks Arab diperlakukan berbeda.** Tidak pernah diberi letter-spacing, ukurannya independen dari skala tipografi UI (`--arabic-size` sendiri), dan searah kanan-ke-kiri (`dir="rtl"`) secara eksplisit.
5. **Motion untuk mengarahkan perhatian, bukan hiasan.** Transisi halus (100–200ms), dan wajib menghormati `prefers-reduced-motion` / setting aksesibilitas serupa.
6. **Reading boundary terlihat, bukan cuma dipaksa backend.** Batas visual (state locked/disabled) dipakai untuk merefleksikan hard reading boundary Khatam Plan — user _melihat_ kenapa sesuatu tidak bisa disentuh, bukan sekadar mendapat error.

---

## 2. Color Tokens

Diadaptasi dari `layout.css` Tadabbur, dengan satu perubahan sengaja: light mode Qurafy **tidak** memakai nuansa cream/stone hangat seperti referensi — dibuat murni **putih–hitam (neutral gray scale) + hijau** sebagai satu-satunya warna aksen. Dark mode tetap mengikuti prinsip yang sama (netral gelap + hijau), disesuaikan agar kontrasnya konsisten dengan light mode. Nama token dipertahankan sama persis agar mudah dipetakan lintas platform (web ⇄ Flutter).

| Token               | Peran                                                  | Light                      | Dark             |
| ------------------- | ------------------------------------------------------ | -------------------------- | ---------------- |
| `paper`             | Warna dasar layar (bukan card)                         | `#FAFAFA`                  | `#0A0A0A`        |
| `surface`           | Permukaan elemen (card, sheet, app bar)                | `#FFFFFF`                  | `#171717`        |
| `edge`              | Border/divider tegas                                   | `#E5E5E5`                  | `#2E2E2E`        |
| `edgeSoft`          | Border/divider halus, chip background                  | `#F2F2F2`                  | `#1F1F1F`        |
| `ink`               | Teks judul/heading, teks Arab                          | `#0A0A0A`                  | `#FAFAFA`        |
| `body`              | Teks paragraf utama                                    | `#262626`                  | `#E5E5E5`        |
| `muted`             | Teks sekunder (label, meta info)                       | `#737373`                  | `#A3A3A3`        |
| `faint`             | Teks tersier (timestamp, placeholder)                  | `#A3A3A3`                  | `#737373`        |
| `accent`            | Warna aksi utama & progress                            | `#16A34A`                  | `#4ADE80`        |
| `accentSoft`        | Background elemen aktif (chip, highlight)              | accent 10% di atas surface | accent 16% alpha |
| `onAccent`          | Teks/ikon di atas `accent`                             | `#FFFFFF`                  | `#052E10`        |
| `chart`             | Warna grafik progress khatam                           | `#16A34A`                  | `#22C55E`        |
| `heroGradientStart` | Titik awal gradasi hero banner                         | `#ECFDF5`                  | `#052E14`        |
| `heroGradientEnd`   | Titik akhir gradasi hero banner (menyatu ke `surface`) | `#FFFFFF`                  | `#0A0A0A`        |
| `planSurfaceStart`  | Titik awal kartu gelap Khatam (kiri-atas)              | `#26292B`                  | `#222222`        |
| `planSurfaceEnd`    | Titik akhir kartu gelap Khatam (kanan-bawah)           | `#0D0F10`                  | `#121212`        |
| `planSurfaceBorder` | Border tipis di atas kartu gelap Khatam                | putih 10%                  | `edge` 60%       |

> **Gradient dipakai terbatas** — dua keluarga saja: (1) **hero banner terang** `heroGradientStart → heroGradientEnd` di puncak halaman (lihat §7.7), (2) **kartu Khatam gelap** `planSurfaceStart → planSurfaceEnd`, khusus untuk kartu target di dashboard Khatam dan bottom sheet aksi (jadwal hari ini, recovery, ubah target) — lihat §9.5. Di luar keduanya, elemen tetap flat sesuai §5: kartu biasa, tombol, chip, dan progress bar tidak pakai gradient. Layar form (mis. buat rencana) tetap flat; ringkasan pakai kartu terang, bukan gelap.

> **Catatan implementasi Flutter:** definisikan sebagai `ThemeExtension<QurafyColors>` agar dapat diakses via `Theme.of(context).extension<QurafyColors>()`, sama seperti `@theme inline` di Tailwind — satu sumber token, dipakai di seluruh widget tanpa hardcode hex.

> **Kenapa bukan cream/stone seperti Tadabbur:** referensi memakai `paper` hangat (`#FAF9F7`) untuk kesan "kertas mushaf". Qurafy sengaja memilih putih murni + hitam pekat agar tampilan lebih netral/modern seperti produk SaaS umumnya, dengan hijau (`accent`) sebagai satu-satunya warna yang membawa makna — bukan dekorasi. Struktur token & prinsip "tenang secara default" (§1) tetap identik dengan referensi, hanya palet dasarnya yang diganti.

### 2.1 Tema Bawaan

MVP Qurafy cukup 2 tema (`light`, `dark`); struktur token di atas sudah disiapkan agar tema tambahan bisa ditambah di roadmap tanpa mengubah komponen.

| Tema     | Karakter                                                 | Status  |
| -------- | -------------------------------------------------------- | ------- |
| `light`  | Putih bersih, teks hitam pekat, aksen hijau              | MVP     |
| `dark`   | Hitam/abu gelap netral, teks putih-abu, aksen hijau mint | MVP     |
| `mushaf` | Kertas krem mushaf Madinah, tinta sepia, aksen emas      | Roadmap |

---

## 3. Typography

### 3.1 Font

| Peran                               | Font                                | Fallback chain                                             |
| ----------------------------------- | ----------------------------------- | ---------------------------------------------------------- |
| Teks Arab (Al-Qur'an)               | KFGQPC Uthmanic Hafs (self-hosted)  | Amiri Quran → Scheherazade New → Noto Naskh Arabic → serif |
| Teks UI (Latin/Indonesia)           | Font sistem / Inter                 | sans-serif                                                 |
| **Wordmark & voice** (`font-voice`) | **Lora** (self-hosted/Google Fonts) | Source Serif 4 → Georgia → serif                           |

**`font-voice`** dipakai **sangat terbatas**, hanya untuk elemen yang butuh kesan personal/editorial — bukan token typography umum:

- Logo/wordmark "Qurafy" di splash & login screen.
- Judul plan di Hero Banner (§7.7, mis. "Ramadan Challenge").

Di luar dua tempat itu, **semua teks Latin tetap pakai font UI sans-serif** (`heading`, `body`, `label`, `caption` di §3.2) — serif tidak dipakai untuk navigasi, tombol, atau body text, agar tetap terasa sebagai app modern, bukan majalah. Sebelumnya token ini mengandalkan `serif` generic (fallback default sistem/browser — biasanya jadi Times New Roman atau Georgia tergantung device); sekarang di-lock ke **Lora** eksplisit supaya wordmark tampil konsisten di semua platform, bukan bergantung font bawaan OS.

Weight yang dipakai: `Lora Medium (500)` untuk wordmark besar (login/splash), `Lora SemiBold (600)` untuk judul plan di Hero Banner.

### 3.2 Skala

Teks Arab **tidak** memakai skala tipografi UI biasa — punya token ukuran sendiri (`arabicSize`, default setara `2rem`/32sp), independen dan bisa diatur user (font size setting, sudah ada di PRD §4).

| Style     | Ukuran                            | Penggunaan                                              |
| --------- | --------------------------------- | ------------------------------------------------------- |
| `arabic`  | user-adjustable (default 32sp)    | Ayat Al-Qur'an — `leading: loose`, tanpa letter-spacing |
| `heading` | 20–24sp, semibold                 | Judul layar, nama surah                                 |
| `body`    | 15sp, regular, `leading: relaxed` | Terjemahan ayat, teks konten                            |
| `label`   | 13sp, medium                      | Chip nomor ayat, badge status                           |
| `caption` | 12sp, regular                     | Meta info, timestamp, helper text                       |

### 3.3 Aturan Teks Arab

- Selalu `TextDirection.rtl` untuk blok ayat.
- `letterSpacing: 0` — dipertahankan mutlak, tracking apa pun merusak sambungan huruf Arab.
- Nomor ayat ditampilkan dalam angka Arab (٣٢), bukan Latin, di ukuran ~60% dari `arabicSize`, warna `accent`.

---

## 4. Spacing & Radius

Skala 4px, konsisten dengan pola Tailwind di repo referensi (`gap-1`, `py-6`, `px-2.5`, dst → dikonversi ke kelipatan 4).

| Token     | Nilai | Contoh pemakaian                                                   |
| --------- | ----- | ------------------------------------------------------------------ |
| `space-1` | 4     | gap ikon-teks kecil                                                |
| `space-2` | 8     | padding chip, gap tombol                                           |
| `space-3` | 12    | padding internal card kecil                                        |
| `space-4` | 16    | padding standar card/sheet                                         |
| `space-6` | 24    | jarak antar-ayat (`VerseCard` di Tadabbur pakai `py-6` antar item) |
| `space-8` | 32    | jarak antar-section layar                                          |

| Radius        | Nilai | Pemakaian                  |
| ------------- | ----- | -------------------------- |
| `radius-sm`   | 4     | focus ring                 |
| `radius-md`   | 6     | tombol, input, chip        |
| `radius-lg`   | 8–12  | card, highlight ayat aktif |
| `radius-pill` | 999   | badge status, avatar       |

> **Varian kontrol form khatam (`CreatePlanPage`).** Sejak revisi "soft controls", kontrol form khatam tidak lagi memakai satu resep `radius-md` + border `edge` yang seragam — itu terasa kaku. Pemetaan yang dipakai sekarang: field teks & date field = radius **12** dengan latar **`surface` putih + border tipis `edge`** saat idle (border `accent` saat fokus); latar field **tidak boleh abu `edgeSoft`** karena terbaca seperti field ter-disable. Kontrol kecil (stepper +/-) = radius **10**; chip/pill pilihan cepat (durasi khatam) = **`radius-pill`** penuh. Tab pilihan titik awal bacaan memakai pola **indikator meluncur** yang sama dengan `AnalyticsPeriodTabs` / `_SmoothSliderTabs`: satu bar pill `edgeSoft` dengan blok `surface` yang bergeser halus lewat `AnimatedAlign` (260ms, `easeInOutCubic`), bukan tiga kotak terpisah. Aksen (`accent`/`accentSoft`) hanya muncul di state aktif atau di ikon kalender.

---

## 5. Elevation & Border

Repo referensi Tadabbur **hampir tidak memakai shadow** — pemisahan visual dilakukan lewat `border` tipis. Untuk Qurafy, prinsip ini dipertahankan sebagai default, dengan **satu pelonggaran terkontrol** mengikuti referensi UI planner (§7.7): card yang "berdiri sendiri" di atas background abu-abu sangat pucat (bukan `paper` putih polos) boleh memakai shadow sangat lembut sebagai pengganti border tegas — bukan keduanya sekaligus.

- **Flat card** (menyatu list, di atas `paper`): tetap `border-bottom: 1px solid edgeSoft`, tanpa shadow — tidak berubah dari §7.2.
- **Elevated/Stat card** (berdiri sendiri di atas page background): `border: 1px solid edgeSoft` tipis **+ bayangan lembut** dari `qfCardShadow(context)` — `black` alpha `0.045` (light) / `0.28` (dark), `blur 20`, offset `(0, 8)`. Radius `16–20px`, mengikuti kesan "planner board".
- Shadow lebih tegas (`opacity ≤ 0.08`, blur besar) **tetap eksklusif** untuk elemen mengambang (bottom sheet, dialog, popover) — tidak berubah.
- Divider antar-item list = `border-bottom: 1px solid edgeSoft`, hilang di item terakhir — tidak berubah.

> **Satu sumber bayangan.** Jangan menulis `BoxShadow` sendiri di dalam layar. Pakai `QfSurfaceCard` (yang sudah memanggil `qfCardShadow`), atau panggil `qfCardShadow(context)` langsung bila kartunya tidak bisa memakai `QfSurfaceCard` (mis. butuh gradasi khusus). Dua pengecualian yang sah: kartu "hari ini" di `PlanTimelineList` (memakai nada `accent`, bukan hitam) dan permukaan gelap `QfPlanSurface`.
>
> Nilai `blur 20 / y 8` dipilih karena itulah yang sudah dipakai kartu form (`QfFormCard`, acuan `habit_form_page`) — sebelumnya kartu statistik memakai `blur 4 / y 1` yang praktis tak terlihat sehingga terbaca datar, sementara kartu timeline memakai dua lapis bayangan sekaligus. Ketiganya kini satu angka.

> **Page background:** layar dashboard/planner boleh memakai abu sangat pucat (`#FAFAFA`) alih-alih `paper` putih polos agar card putih di atasnya punya kontras. Layar reader (fokus pada teks Arab) tetap `paper` putih polos — perbedaan ini disengaja: dashboard = "papan kerja", reader = "kertas mushaf". Layar biasa (mis. Pengaturan) memakai `paper` polos.

---

## 6. Motion

| Token          | Durasi    | Easing      | Pemakaian                                               |
| -------------- | --------- | ----------- | ------------------------------------------------------- |
| `motion-fast`  | 100ms     | ease-out    | hover/tap state warna                                   |
| `motion-base`  | 150–200ms | ease-in-out | expand/collapse (tafsir panel, accordion), fade opacity |
| `motion-slide` | 200–250ms | ease-out    | bottom sheet, side panel masuk/keluar                   |

**Wajib:** semua durasi di atas dikalikan 0 (instan) jika sistem mengaktifkan reduce-motion — persis pola `dur()` helper di Tadabbur (`prefers-reduced-motion` → return 0).

---

## 7. Component Specs — Primitives

Pola dasar yang diambil langsung dari repo referensi: **border tipis + fill lembut** untuk menyatakan state, bukan shadow tebal atau warna solid mencolok. Semua primitive di bawah wajib dibangun dari token §2–§6, tidak ada nilai hardcoded.

### 7.1 Button

Tadabbur tidak punya "tombol besar" ala CTA marketing — semua tombolnya kecil, inline, dan tenang (`rounded-md`, border tipis, padding rapat: `px-2 py-1` desktop / `px-2.5 py-2` touch). Pola ini dipertahankan, ditambah satu varian baru (`Primary` besar) khusus untuk CTA penuh di mobile (mis. "Continue Reading") yang tidak ada padanannya di web reader.

| Varian              | Background                               | Border                 | Teks/Ikon                   | Radius      | Pemakaian                                                                                                                                                          |
| ------------------- | ---------------------------------------- | ---------------------- | --------------------------- | ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Primary**         | `accent` solid                           | none                   | `onAccent`                  | `radius-md` | CTA utama layar (mis. "Continue Reading", "Create Plan") — dipakai hemat, maksimal 1 per layar                                                                     |
| **Secondary**       | `surface`                                | 1px `edge`             | `body`                      | `radius-md` | Aksi setara non-primary (mis. "Cancel", "Change Target Date")                                                                                                      |
| **Ghost/Ikon**      | transparan → `edgeSoft` saat hover/press | none                   | `faint` → `body` saat aktif | `radius-md` | Ikon aksi di action row (play, copy link, menu) — persis pola `VerseCard`                                                                                          |
| **Active/Selected** | `accentSoft`                             | 1px `accent` 50% alpha | `accent`                    | `radius-md` | Tombol yang merepresentasikan state aktif (mis. toggle play sedang berjalan)                                                                                       |
| **Destructive**     | `surface`                                | 1px `edge`             | `body` (bukan merah)        | `radius-md` | Aksi seperti "Cancel Plan" — **sengaja tidak diberi warna merah** di style default, konsisten dengan nada tenang §1; merah hanya muncul di dialog konfirmasi final |
| **Disabled**        | `surface`/`edgeSoft`                     | 1px `edgeSoft`         | `faint`                     | `radius-md` | Opacity ~50%, tidak ada state hover                                                                                                                                |

**State transition:** semua varian pakai `motion-fast` (100ms) untuk perubahan warna background/border saat hover/press — tidak ada scale/bounce animation (selaras §6, motion untuk fungsi bukan hiasan).

**Ukuran:**
| Size | Tinggi | Padding horizontal | Font |
|---|---|---|---|
| `sm` (inline, action row) | 28dp | 8dp | `label` (13sp) |
| `md` (default) | 40dp | 16dp | `body` (15sp) |
| `lg` (CTA penuh mobile, full-width) | 48dp | 20dp | `body` (15sp) semibold |

### 7.2 Card

Prinsip inti dari repo: **card dipisahkan dari `paper` via border, bukan shadow** (lihat §5). Ada dua level card:

| Level                               | Background                       | Border                                          | Radius           | Padding            | Contoh                                                                          |
| ----------------------------------- | -------------------------------- | ----------------------------------------------- | ---------------- | ------------------ | ------------------------------------------------------------------------------- |
| **Flat card** (menyatu dengan list) | `paper` (sama dengan background) | `edgeSoft` bottom-only, hilang di item terakhir | 0                | `space-6` vertikal | `VerseCard`, item `PlanTimelineList` — meniru pola divider list Tadabbur persis |
| **Elevated card** (berdiri sendiri) | `surface`                        | 1px `edgeSoft` full                             | `radius-lg` (12) | `space-4`          | `TodayScheduleCard`, `ProgressCard`, dialog/sheet content                       |

**State card interaktif** (mis. `TodayScheduleCard`):

- Default: border `edgeSoft`.
- Completed: background beralih ke `accentSoft`, border `accent` 30% alpha — perubahan warna saja, tanpa checkmark besar yang mendominasi (checklist kecil di corner, mengikuti skala ikon §9).
- Tidak pernah pakai shadow untuk menyatakan "elevated"/aktif — hanya lewat border + fill, konsisten §5.

### 7.3 Input & Select

Semua bidang isian memakai satu bahan yang sama: **permukaan bergradasi, bukan kotak bergaris**. Ini menggantikan resep lama (`surface` + border `edge` 1px) yang membuat field terbaca sebagai bingkai — karena latar kartu form juga `surface`, satu-satunya yang terlihat dari resep lama adalah garisnya.

Gradasi: diagonal `topLeft → bottomRight`, dari `edgeSoft` (70% di light, 55% di dark) ke `surface`. Karena ujung kanan-bawah berakhir di `surface` (warna kartu di belakangnya), field menyatu dengan latar dan yang tersisa hanya sisi kiri-atas yang sedikit lebih dalam.

| State    | Permukaan                                     | Garis tepi                       |
| -------- | --------------------------------------------- | -------------------------------- |
| Default  | gradasi `edgeSoft` → `surface`                | **tidak ada**                    |
| Focus    | gradasi yang sama                             | `accent` 35% (light) / 45% (dark), 1px |
| Error    | gradasi yang sama                             | `miss`, 1px                      |
| Disabled | gradasi yang sama, teks `faint`               | tidak ada                        |

Radius `12`. Garis fokus sengaja **tipis dan berwarna `accent`** — bukan `ink` 1.4px seperti sebelumnya, yang terbaca sebagai tekanan.

> **Jangan** memakai `filled: true` + `fillColor: surface` untuk field di dalam kartu `surface`. Field akan hilang dan hanya menyisakan garisnya.

#### Widget core (jangan tulis ulang)

| Widget              | Berkas                                        | Dipakai untuk                              |
| ------------------- | --------------------------------------------- | ------------------------------------------ |
| `QfFieldSurface`    | `core/widgets/inputs/qf_field_surface.dart`    | Pembungkus permukaan; juga `gradientOf()` / `selectedGradientOf()` |
| `QfTextField`       | `core/widgets/inputs/qf_text_field.dart`       | Semua input teks                           |
| `QfFieldRow`        | `core/widgets/inputs/qf_field_row.dart`        | Baris label + nilai yang membuka sheet      |
| `QfDateField`       | `core/widgets/inputs/qf_date_field.dart`       | Kolom tanggal + pil "Hari ini" / "90 hari"  |
| `QfStepperRow`      | `core/widgets/inputs/qf_stepper_row.dart`      | Stepper angka berlabel (`min`/`max` memakukan nilai & mematikan tombol di batas) |
| `QfStepButton`      | `core/widgets/inputs/qf_step_button.dart`      | Tombol bulat `−` / `+`                     |
| `QfInlineField`     | `core/widgets/inputs/qf_stepper_row.dart`      | Kolom kecil sebaris kontrol lain (mis. satuan) |
| `QfNumberBadge`     | `core/widgets/inputs/qf_number_badge.dart`     | Badge nomor juz / surah / ayat              |
| `QfPill`            | `core/widgets/chips/qf_pill.dart`             | Pilihan tunggal dari deret (kategori, waktu, durasi) |
| `QfSegmentedTabs`   | `core/widgets/inputs/qf_segmented_tabs.dart`   | **Satu-satunya** tab slider: N label + ikon opsional |
| `QfFormCard`        | `core/widgets/cards/qf_form_card.dart`         | Kartu pembungkus kelompok isian (radius 20) |
| `QfCardDivider`     | `core/widgets/cards/qf_form_card.dart`         | Pemisah tipis antar-isian dalam kartu       |

Acuan visual: `habit_form_page.dart`.

> **Satu tab slider saja.** Jangan membuat widget tab/segmented baru. `QfSegmentedTabs`
> menangani 1..N label, ikon opsional, dan penanda yang meluncur. `DatePeriodTabs`
> (Mingguan/Bulanan/Tahunan/Semua) hanyalah pembungkus tipis di atasnya.

### 7.4 Chip & Badge

Dua keluarga berbeda, jangan dicampur:

**(a) `QfChip` — badge status.** Menyatakan keadaan, tidak bisa ditekan. Dari `VerseCard`: chip nomor ayat = `bg-edge-soft`, `text-faint`, `rounded` kecil, font `label` medium.

| Varian                   | Background                                    | Teks           | Pemakaian                                    |
| ------------------------ | --------------------------------------------- | -------------- | -------------------------------------------- |
| **Neutral chip**         | `edgeSoft`                                    | `faint`        | Label meta (nomor ayat, nomor hari)          |
| **Status: Completed**    | `accentSoft`                                  | `accent`       | Badge status schedule selesai                |
| **Status: Missed**       | `edgeSoft` (netral, bukan merah — lihat §8.3) | `muted`        | Badge status schedule terlewat               |
| **Status: Active/Today** | `accentSoft`                                  | `accent`, bold | Menandai hari berjalan di `PlanTimelineList` |

**(b) `QfPill` — pilihan yang bisa ditekan.** Kedua keadaan bergradasi, hanya nadanya berbeda:

| State    | Gradient                        | Teks                    | Penanda       |
| -------- | ------------------------------- | ----------------------- | ------------- |
| Terpilih | `accentFaint` → `surface`       | `ink` 90%, w500         | titik `accent` 5px |
| Tidak    | `edgeSoft` → `surface`          | `muted` 90%, w400       | —             |

Keduanya berakhir di `surface` dengan arah diagonal yang sama, sehingga deretan pill terbaca sebagai satu bahan — tidak ada pill datar yang menyela di antara yang bergradasi. Border hanya pada pill terpilih: `accent` 10% (light) / 14% (dark), semata untuk menutup tepi gradasi.

Radius: `radius-md` untuk chip persegi, `radius-pill` untuk badge counter dan `QfPill`.

### 7.5 Bottom Sheet & Dialog

Satu-satunya tempat `shadow` boleh dipakai lebih terlihat (§5): `surface` background, `radius-lg` di sudut atas (sheet) atau semua sudut (dialog), shadow soft (`opacity 0.08`, blur besar). Masuk dengan `motion-slide`. Konten internal (button, card) tetap ikuti spec di atas — sheet bukan "tema lain", hanya container.

### 7.6 Progress Indicator

Progress bar khatam pakai token `chart`, bukan `accent` polos (§2), agar konsisten dengan elemen data lain di masa depan (grafik statistik). Track kosong = `edgeSoft`. Radius penuh (`radius-pill`). Tinggi standar 6–8dp untuk progress bar horizontal di card.

### 7.7 Hero Banner (elemen gradient satu-satunya)

Diadaptasi dari layar planner referensi (bukan dari Tadabbur — elemen baru khusus dashboard Khatam Plan):

- Background: `linear-gradient(135deg, heroGradientStart → heroGradientEnd)`, mengalir dari hijau sangat pucat di kiri-atas menyatu ke putih/`surface` di kanan-bawah. **Selalu diagonal lembut, tidak pernah radial atau multi-warna.**
- Radius besar: `20–24px`, tanpa border (gradient sendiri sudah jadi pemisah visual dari page background).
- Isi: badge pill kecil (`Neutral chip`, §7.4) sebagai label kategori (mis. "KHATAM PLANNER"), judul plan (`font-voice`/Lora SemiBold — satu-satunya tempat di luar wordmark & teks Arab yang boleh pakai serif, lihat §3.1), deskripsi singkat (`body`, `muted`), dan ikon bulat kecil di kiri (`surface` circle, border tipis) sebagai anchor visual.
- Aksi di kanan (mis. "Plan Settings") = **Secondary button** (§7.1) dengan background `surface` solid (bukan transparan) agar tetap terbaca di atas gradient.
- Hanya **satu hero banner per layar**, selalu di posisi paling atas — bukan pola yang diulang untuk card lain.

### 7.8 Stat Tile

Grid kecil 2–4 kolom berisi metrik ringkas (mis. "Today: Pending", "Remaining: 30 targets", "Streak: 0 hari") di dalam satu Elevated card besar (§5). Tiap tile:

- Ikon kecil (16–18px, `faint`) + label (`caption`, `muted`, uppercase-tracking tipis) di baris atas.
- Nilai (`body` bold atau `heading` kecil, `ink`) di baris bawah.
- Tidak ada border/background sendiri per tile — dipisahkan hanya oleh spacing (`space-4`–`space-6`), karena sudah berada di dalam satu card besar (hindari "card di dalam card").
- Baris chip tambahan di bawah grid (mis. "0 exact days done") boleh pakai `Neutral chip` (§7.4) untuk info sekunder yang tidak cukup penting jadi tile sendiri.

### 7.9 Consistency Heatmap

Grid kotak kecil (`radius-sm`, ~14–16px) merepresentasikan status harian sepanjang durasi plan, dipetakan dari 3 warna status yang sama dengan §7.4 (bukan token baru):

- **Done** → `accentSoft` fill.
- **Missed** → warna netral pudar (bukan merah terang) — tetap konsisten dengan keputusan §8.3 bahwa "missed" tidak diberi visual alarm; cukup satu step lebih gelap dari "Upcoming" agar terbedakan.
- **Upcoming** → `edgeSoft` fill, tanpa border.
- Hari ini ditandai outline 2px `ink` (bukan fill baru) di atas kotak sesuai statusnya, supaya "hari ini" tetap terlihat terlepas dari status apa pun.
- Legend di bawah grid: dot kecil + label `caption`, mengikuti urutan Done → Missed → Upcoming.

---

## 8. Komponen Inti (dipetakan dari repo referensi → konteks Qurafy)

| Komponen di Tadabbur      | Fungsi asal                                              | Padanan di Qurafy                                  | Catatan adaptasi                                                                                                                                                                                                                   |
| ------------------------- | -------------------------------------------------------- | -------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `VerseCard`               | Satu ayat + terjemahan + action row (play, tafsir, copy) | `VerseCard` di Reader/Focus Mode                   | Action row disederhanakan: di Focus Mode, hanya elemen milik hari berjalan yang interaktif — ayat di luar boundary schedule tampil **redup/disabled**, bukan disembunyikan (transparansi memberi tahu "ada, tapi belum waktunya"). |
| `TafsirPanel`             | Panel expand tafsir per-ayat                             | Tidak dipakai MVP (Notes/Tafsir = non-goal)        | Disiapkan sebagai pola _expandable panel_ untuk fitur serupa di Phase 3.                                                                                                                                                           |
| `ActivityBar` / `Sidebar` | Navigasi utama (surah, search, notes, progress)          | `BottomNavigationBar`: Home, Today, Plan, Settings | Web pakai rail kiri; mobile MVP pakai bottom nav 4 item, ikon linework tipis konsisten (bukan filled solid) mengikuti gaya ikon Tadabbur.                                                                                          |
| `ProgressView`            | Ringkasan progres baca                                   | `ProgressCard` di Dashboard                        | Progress bar pakai warna `chart` token, bukan `accent` polos, agar konsisten dengan grafik lain nantinya.                                                                                                                          |
| `Minimap`                 | Navigasi cepat posisi dalam surah                        | Tidak di MVP                                       | Ide dicatat untuk _jump to page_ di dalam Khatam Plan Detail (Phase 2).                                                                                                                                                            |
| `SelectionPopover`        | Menu kontekstual saat teks di-select                     | Tidak di MVP                                       | —                                                                                                                                                                                                                                  |
| `NowPlayingPill`          | Pill mengambang status audio                             | Tidak di MVP (audio = Phase 3)                     | —                                                                                                                                                                                                                                  |
| `SettingSelect`           | Dropdown setting dengan preview tema                     | `SettingsTile` (theme, reader mode, font size)     | Swatch tema tetap menampilkan warna asli temanya sendiri (bukan warna tema aktif) — pola ini dipertahankan agar user bisa preview tema lain sebelum memilih.                                                                       |

---

## 9. Komponen Baru — Khusus Domain Khatam Plan

Tidak ada padanan langsung di Tadabbur (yang murni reader), didesain mengikuti prinsip §1:

### 9.1 `TodayScheduleCard`

Card utama Dashboard. Menampilkan `Day N/Total`, range halaman target, progress bar (`chart` token), dan CTA `Continue Reading`.

- State kosong (belum baca hari ini): border `edge`, CTA warna `accent` solid.
- State partial: progress bar terisi sebagian, CTA tetap `Continue Reading`.
- State completed: card beralih ke `accentSoft` background, ikon checklist, CTA berubah jadi label read-only "Selesai hari ini".

### 9.2 `ScheduleBoundaryLock`

Overlay/state pada halaman Reader ketika user scroll melewati batas hari (§5.4 PRD). Bukan blocking modal — cukup indikator inline halus (mirip `word-selected` underline di Tadabbur): teks di luar boundary tampil dengan opacity turun + label kecil "Bagian besok" di tepi, tombol completion disembunyikan untuk konten itu.

### 9.3 `PlanTimelineList`

List `PlanSchedule` per hari (Plan Detail screen). Item: `day_number`, tanggal, range halaman, status chip (`completed` = `accentSoft` + ikon centang; `missed` = warna netral `muted` dengan ikon jam, **bukan warna merah/error** — missed day bukan kesalahan sistem, jadi tidak diberi visual "danger").

### 9.4a `EditPlanSheet` ("Sesuaikan Rencana")

Bottom sheet ubah durasi / susun ulang target khatam. Dipakai gaya yang sama dengan §9.6:

- **Satu massa gelap.** Kartu status target (`QfPlanSurface`) jadi satu-satunya fokal point: baris "Progres baca" + badge pill hijau, "$N/$M hari", "Bacaan terakhir" + posisi terakhir, satu kotak penjelasan lembut, lalu divider halus, lalu baris "Estimasi selesai" & "Target harian". Tombol CTA hitam diletakkan di luar kartu (dipisah ruang), bukan massa gelap kedua.
- **Tanpa label uppercase ber-tracking.** Semua label sentence-case (`Progres baca`, `Bacaan terakhir`, `Target waktu baru`, `Estimasi selesai`, `Target harian`). Sudah tidak ada `letterSpacing` dekoratif.
- **Chip durasi berbentuk pill.** Preset (30/60/90/180 hari) dan "Pilih tanggal" memakai `radius-pill`; terpilih = `accentSoft` + border `accent` + teks `accent` (bukan blok hitam seperti sebelumnya).
- **Tanpa kartu putih kedua.** Estimasi dulu punya kartu putih terpisah yang menduplikasi data — kini menyatu di kartu gelap.
- Header: judul + subtitle + tombol tutup bundar (`edgeSoft`). `Column` judul dibungkus `Expanded` agar subtitle panjang tidak overflow.
- CTA utama ("Simpan & Susun Ulang Jadwal") tinggi 52, radius 14, teks 15 — selaras tombol `Buat Rencana Khatam`. Tombol sekunder tetap `QfDestructiveButton` (netral, lihat §7.5).

### 9.4b `PausePlanSheet` ("Jeda rencana" / "Perpanjang jeda")

Bottom sheet jeda rencana. Nada copy: "berhenti sebentar, bukan berhenti" — tidak menyalahkan pengguna, tidak menawarkan apa pun yang menghapus bacaan.

- **Field tanggal**: satu baris **putih + border `edge` tipis** (radius 12) — ikon kalender dalam kotak `edgeSoft` kecil beraksen, tanggal besar + rentang ("6 Sep → 8 Sep · 3 hari") sebagai subteks di dalam field yang sama (bukan baris terpisah di luar). Latar field tidak boleh abu `edgeSoft` polos karena terbaca seperti ter-disable. Untuk paket Gratis, di bawah field ada hint kecil `faint`: "Paket Gratis maksimal 5 hari per jeda." (Pro tanpa hint, batasnya tanggal target).
- **Kuota per paket**: baris kuota beda per tier — Gratis "Sisa jeda di paketmu: N dari 2", Pro "Jeda tanpa batas di paket Pro" (ikon `sparkles` accent). Peringatan kuota habis hanya muncul untuk Gratis.
- **Chip alasan**: pill penuh, terpilih = `accentSoft` + ikon & teks `accent`. Menekan pilihan yang sama membatalkan alasan (semua opsional).
- **Textarea alasan** (muncul untuk "Lainnya"): putih + border `edge` tipis, fokus `accent`. Radius 12.
- **Ringkasan efek jeda**: kotak `edgeSoft` berisi daftar ringkas (ikon + satu baris), **bukan dinding teks**. Baris yang benar-benar mengubah keadaan (target bergeser) diberi aksen: ikon `accent` + teks lebih tebal — satu-satunya titik terang di daftar.
- **Info kuota** (`_buildQuotaLine`) dibungkus `Expanded` agar tidak overflow; peringatan kuota habis memakai latar `edgeSoft` lembut (bukan kartu putih ber-border).
- Sebutan label section (`Sampai kapan?`, `Alasan menjeda`) sentence-case, `ink`, weight 600, fontSize 14 — sama dengan `_buildFieldLabel` di §9.6.

### 9.5 `QfPlanSurface` (kartu gelap Khatam)

Primitif `lib/core/widgets/cards/qf_plan_surface.dart` — permukaan gelap bergradasi yang jadi penanda kartu target Khatam:

- Background: `linear-gradient(135deg, planSurfaceStart → planSurfaceEnd)`, border tipis `planSurfaceBorder`, shadow `rgba(0,0,0,0.12)` blur 16 offset (0,4). Radius default 20.
- Dipakai di: ringkasan recovery sheet, kartu status target di edit sheet, massa khatam di layar buat rencana (lihat §9.6), dan **kartu Statistik & Analisis di dashboard Home**.
- Aturan: satu massa gelap per layar. Jika gelap muncul dua kali, tidak ada lagi fokal point.
- **Khusus dashboard Home:** massa gelap tunggal itu dipakai kartu Statistik & Analisis (`HomeAnalyticsTile`), yang memakai gradasi gelap sendiri (`#272C32 → #1A1E23`) mengikuti pola §9.5. Kartu Khatam (`QuickReadingCard`) tampil terang. Hierarkinya: Khatam = keseharian, Statistik = bidang data yang dibuka saat ingin meninjau ritme.

### 9.6 Layar Buat Rencana (massa khatam)

Layar buat/ubah rencana menaruh kontrol (nama, rentang tanggal, titik awal bacaan) di area **terang** yang tenang: latar `paper`, field `surface`, label sentence-case (bukan uppercase ber-tracking), pemisah section berupa ruang. Di bawahnya, satu **massa gelap** `QfPlanSurface` menutup halaman sebagai ringkasan murni: jumlah hari, rentang tanggal, metrik per hari/halaman/juz, ditutup tombol `Buat Rencana Khatam` (putih solid). Tanggal selesai diletakkan tepat setelah tanggal mulai supaya terbaca sebagai satu rentang, dengan pill durasi (30/60/90/180 hari, Atur sendiri) tepat di bawahnya. Aturan: kontrol di terang, hasil di gelap; maksimum satu massa gelap per layar.

---

## 10. Ikonografi

Mengikuti gaya `Icon.svelte` Tadabbur: **line icon, stroke tipis (~1.5px), tanpa fill**, konsisten di seluruh nav dan action button. Ikon solid/filled hanya dipakai untuk menandai state _aktif_ (mis. ikon home terisi saat berada di tab Home).

---

## 11. Paywall & Upgrade Surfaces

Komponen ini muncul saat fitur Pro diakses oleh pengguna Free. **Dilarang** menampilkan kata-kata ancaman kehilangan data (MR-21: "Teks mushaf, terjemahan, dan audio qari tetap gratis" wajib tampil). Desain mengikuti **calm editorial minimal**, dial ENERGY 1 / RHYTHM 1 / MOTION 1.

### 11.1 Prinsip Visual Paywall

| Prinsip                  | Aturan                                                                  |
| ------------------------ | ----------------------------------------------------------------------- |
| **Flat, no gradient**    | Gradient hanya untuk Hero Banner (§7.7). Paywall flat surface + border. |
| **One accent**           | Hijau hanya pada wordmark "PRO" dan CTA utama. Ikon benefit muted.      |
| **Editorial left-align** | Header "Qurafy PRO" rata kiri (Lora/serif wordmark), bukan center.      |
| **List not cards**       | Benefit = bordered list dengan divider, bukan mosaic card/grid.         |
| **Radius hierarchy**     | 24 modal → 16 list container → 12 button (dari skala spacing).          |
| **Copy plain Indonesian**| No buzzwords, no em dash (R-02), MR-21 trust note wajib di bawah CTA.   |

### 11.2 Bottom Sheet Paywall (`QfPaywallBottomSheet`)

Dipakai untuk aksi terisolasi (Ekspor/Share arsip, recovery, custom reminder, dll).

**Struktur:**
1. Drag handle (center, 32×4dp, `edge`)
2. Header: "Qurafy" (Lora 14sp semi) + "PRO" (caption 10sp accent, letter-space 0.8)
3. Headline: "Jadwal berubah, khatam tetap jalan" (heading 20sp bold, letter-space -0.3)
4. Sub-copy: "Fitur ini bagian dari Qurafy Pro. Bacaan Al-Quran dan rencana khatam aktif tetap bisa dipakai seperti biasa." (body 13sp muted)
5. Benefit list: container border `edgeSoft`, radius 16, 3 baris + divider
   - Ikon 18sp `muted` + title label 13sp semi + subtitle caption 12sp muted
   - Ikon: `chartColumn` (analytics), `refreshCw` (recovery loop), `share2` (share)
6. CTA primary: FilledButton full-width 48dp, `accent` bg, radius 12, label 14sp bold "Lihat Paket Pro"
7. Secondary: TextButton "Nanti saja" (muted)
8. Trust note: "Teks mushaf, terjemahan, dan audio qari tetap gratis" (caption 11sp muted, center)

### 11.3 Full-Screen Overlay Paywall (`AnalyticsPaywallOverlay`)

Dipakai untuk layar penuh yang terkunci (Analytics retrospektif, Phase 3 Yearly/Weekly).

**Struktur visual sama** dengan bottom sheet, perbedaan:
- Masuk lewat blur + scrim fade-in (σ=10, delay ~650ms setelah konten dummy selesai animasi)
- Close button (✕ circle, surface+edge) top-right → pop halaman (bukan dismiss sheet)
- Tap-backdrop ditahan saat overlay tampil
- Blur dihapus sebelum pop supaya tidak mengikuti transisi keluar

### 11.3a Overlay Standar (`QfBlurOverlay`)

Aturan tetap (keputusan CEO, Des 2026): **overlay informasi/izin = blur penuh
tanpa card**. Card hanya dipakai untuk konten yang memang kartu, seperti
perayaan trophy (`trophy_reveal_dialog.dart`); overlay izin, disclaimer, dan
permintaan aksi tidak boleh memakai card/panel/kotak.

- Komponen: `lib/core/widgets/overlays/qf_blur_overlay.dart` (`QfBlurOverlay`).
- Latar: `BackdropFilter` blur (sigma 8, animasi masuk) + scrim hitam 0.78.
- Konten: slot bebas, langsung di atas blur; tanpa gradient, shadow, border,
  atau permukaan berwarna milik sendiri.
- Non-dismissible secara default; konten menyediakan tombol aksi/skip sendiri.
- Semantics: `scopesRoute: true` dengan label dialog.
- Aman 320dp + `textScale` 1.3; target sentuh 44dp; maksimal tiga role teks.

### 11.4 Wrapper Intercept (`QfProFeatureWrapper`)

Komponen pembungkus tombol fitur Pro untuk tier Free.

**Perilaku:**
- Pro: render child normal, `onPressed` jalan
- Free + not loading: `AbsorbPointer(child)` + `Positioned.fill GestureDetector` → `QfPaywallBottomSheet.show()`; `onPressed` **tidak** dipanggil
- Free + `isLoading==true`: bypass gate, render child normal (loading state shown)

**Gaya visual tombol Free:** tetap enabled, badge "PRO" di sudut kanan atas (via `QfProBadge`), tidak di-disable flat — user _melihat_ kenapa tidak bisa disentuh (reading boundary terlihat, prinsip §1.6).

### 11.5 Pro Badge (`QfProBadge`)

Label kecil "PRO" di dekat elemen terkunci.
- Ukuran default 12sp, optional `size` prop
- Background `accentSoft`, teks `accent`, radius pill
- Dipakai di: profil, samping tombol fitur, header layar Pro-only

---

## 12. Time-of-Day Background (Dashboard Only)

Elemen dinamis khusus **Home Dashboard** — background bagian atas layar berubah nuansa mengikuti waktu sholat aktif saat ini, dihitung otomatis dari waktu perangkat (bukan dipilih manual oleh user; prayer-time strip yang bisa di-tap hanya untuk **preview** di dalam sesi berjalan, bukan pengaturan permanen).

### 12.1 Prinsip

- **Hanya menyentuh area background/hero** (fade dari warna waktu ke `paper` putih dalam 220–240px pertama). Card, tombol, warna `accent`, dan seluruh sisa layar **tidak berubah** — token putih–hitam–hijau tetap dominan. Ini nuansa suasana, bukan re-theming penuh.
- Transisi antar waktu sholat pakai `motion-base` (150–200ms) pada properti background, tidak instan/patah.
- Bukan pengganti dark mode — ini murni dekorasi kontekstual di Home Dashboard.

### 12.2 Preset per Waktu Sholat

| Waktu   | Gradient (top → `paper`)                 | Ikon indikator | Catatan                                                                                                                                                               |
| ------- | ---------------------------------------- | -------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Subuh   | `#2B3A66` → `#E8CFC0` → `paper` (3-stop) | `moon-stars`   | Navy gelap di atas, **semburat cahaya fajar** (peach pudar) di tengah sebelum fade ke putih — merepresentasikan horizon yang mulai terang, bukan sekadar "gelap flat" |
| Dzuhur  | `#5EB3F5` → `#EAF4FF` → `paper` (3-stop) | `sun`          | Biru langit vivid + terang matahari — satu-satunya preset "cerah tegas"                                                                                               |
| Ashar   | `#FDF0DD` → `paper`                      | `sun-low`      | Kuning keemasan pudar                                                                                                                                                 |
| Maghrib | `#FBDCC7` → `#F6C9D6` → `paper` (3-stop) | `sunset-2`     | Oranye → pink sebelum fade ke putih — merefleksikan sunset asli                                                                                                       |
| Isya    | `#1E2340` → `paper` (2-stop, flat)       | `moon`         | Navy gelap paling pekat, **tanpa semburat warna lain** — langsung fade ke putih                                                                                       |

> **Subuh vs Isya — kenapa harus jelas beda, bukan cuma beda kode hex:** Isya pakai gradient 2-stop polos (gelap → putih langsung, malam penuh). Subuh pakai gradient **3-stop dengan warna horizon di tengah** (gelap → peach pudar → putih) — ini secara struktural beda, bukan cuma nuansa warna yang mirip. Kalau diimplementasikan dan hasilnya masih terlihat "sama kayak Isya", berarti stop tengah `#E8CFC0` belum ter-render — cek urutan `colors:`/`stops:` di gradient-nya.

### 12.3 State Khusus — Malam & Menjelang Fajar (Bintang)

Saat preset **Subuh atau Isya** aktif, tambahkan **titik bintang statis**, bukan starfield penuh:

- **Maksimal 12 titik**, ukuran 1–2px, warna putih, opacity tetap ~0.55 (bukan random per-render, posisi fixed supaya tidak "berkedip" saat rebuild).
- **Tanpa animasi twinkle/blink** — diam sepenuhnya. Berkedip termasuk kategori "motion sebagai hiasan" yang dilarang §1 prinsip 5.
- Tersebar hanya di area gradient gelap (atas), tidak menembus ke area card putih di bawahnya. **Khusus Subuh**: bintang hanya di 1/3 bagian atas (area warna `#2B3A66`), tidak sampai ke area horizon glow `#E8CFC0` — supaya transisi gelap→terang tetap terlihat jelas, bukan tertutup bintang.
- Posisi titik bintang **boleh sama persis** antara preset Subuh dan Isya untuk bagian atasnya (satu set koordinat fixed, dibatasi ke area yang relevan per preset).
- 3 preset lain (Dzuhur, Ashar, Maghrib) murni gradient tanpa ornamen, supaya bintang tetap terasa sebagai detail spesial waktu malam, bukan pola berulang di semua kondisi.

### 12.4 Kontras Teks Otomatis

Karena background Subuh & Isya gelap, teks yang duduk di atasnya **wajib** ikut berubah supaya tetap kontras:

- Greeting ("Assalamu'alaikum," + nama) → beralih dari `muted`/`ink` ke abu terang/putih selama preset **Subuh atau Isya** aktif.
- Badge waktu sholat di header tetap `surface` putih solid (tidak berubah) — supaya tetap terbaca di atas background gelap maupun terang.
- Elemen lain di bawah fade (card putih, quick action hitam, dst) **tidak perlu** logic kontras tambahan karena sudah berada di luar area gradient.

### 12.5 Interaksi Preview (Prayer-Time Strip)

Prayer-time strip di header (5 kartu waktu sholat) berfungsi ganda:

1. **Indikator otomatis** — waktu yang sedang berjalan saat ini mendapat highlight `ink` solid (sesuai §7 pola existing).
2. **Tap untuk preview** — men-tap kartu waktu lain akan sementara menampilkan preset background waktu tersebut (untuk keperluan preview/testing di dalam sesi), tanpa mengubah data waktu sholat aktual atau state tersimpan. Ini murni UI state lokal, hilang saat halaman di-refresh/dibuka ulang — bukan fitur "pilih tema manual".

---

## 13. Aksesibilitas

- Kontras teks vs background minimum WCAG AA (4.5:1) di kedua tema.
- Focus indicator konsisten: ring 2px warna `accent` 55% opacity, offset 1px (dipertahankan identik dari `:focus-visible` Tadabbur) — relevan untuk Flutter web/tablet dengan keyboard/trackpad.
- Semua state warna (completed/missed) dibantu ikon + label teks, tidak mengandalkan warna saja (colorblind-safe), sejalan dengan keputusan §8.3 di atas untuk tidak memakai merah pada `missed`.
- Preset Subuh & Isya (§12.3) memakai bintang dekoratif statis, bukan animasi — memenuhi kebutuhan pengguna sensitif motion tanpa perlu logic `prefers-reduced-motion` tambahan khusus untuk elemen ini.
