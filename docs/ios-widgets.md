# Qurafy iOS Widgets — Desain & Roadmap

**Status:** draft desain · belum implementasi
**Target platform:** iOS (WidgetKit) — Home Screen & Lock Screen
**Rujukan:** `docs/design-system.md` (token visual), `docs/api-contract.md` (sumber data), `docs/prayertime.md` (waktu sholat on-device), `docs/khatam-group-ui.md` (Khatam Bareng)

Dokumen ini memetakan **widget iOS mana saja yang layak dibangun**, jenis widget yang
dipakai, cara data sampai ke widget, dan rekomendasi UI yang konsisten dengan bahasa
visual Qurafy (kertas & tinta, tenang, putih–hitam–hijau). Ini dokumen desain, bukan
kode — keputusan implementasi yang butuh konfirmasi dikumpulkan di §10.

---

## 1. Ringkasan

Qurafy sudah punya satu permukaan iOS di luar aplikasi: **Live Activity** timer tilawah
(`ios/QurafyWidgets/QurafyLiveActivityWidget.swift`), yang muncul di Dynamic Island dan
Lock Screen saat sesi baca fokus berjalan. Yang belum ada adalah **widget tetap** (Home
Screen & Lock Screen) yang terlihat walau aplikasi tidak sedang dipakai — dan justru
inilah yang paling bernilai untuk kasus Qurafy: target bacaan hari ini, waktu sholat,
dan progres khatam bareng adalah hal yang pengguna ingin lihat **tanpa membuka aplikasi**.

Widget yang diusulkan, diurutkan berdasarkan nilai vs biaya:

| #   | Widget                          | Nilai                         | Data                        | Ketergantungan backend |
| --- | ------------------------------- | ----------------------------- | --------------------------- | ---------------------- |
| W1  | Waktu Sholat (semua waktu)      | Sangat tinggi (ibadah harian) | on-device, 0 ms             | tidak ada              |
| W2  | Target bacaan hari ini (Khatam) | Tinggi (core product)         | API `plans/active`          | ya                     |
| W3  | Khatam Bareng / grup            | Tinggi (fitur sosial)         | API `khatam/groups`         | ya                     |
| W4  | Countdown target khatam         | Sedang                        | API `plans/active`          | ya                     |
| W5  | Ayat / mutiara harian           | Sedang (keterlibatan)         | API `notifications` / cache | ya                     |
| W6  | Lanjut baca (quick action)      | Rendah–sedang                 | snapshot lokal              | tidak langsung         |

W1 berdiri sendiri karena datanya 100% on-device dan tidak butuh login — paling cepat
dikerjakan dan paling sedikit risiko. W2 dan W3 adalah "khatam plan" dan "group plan"
yang disebut pengguna; keduanya butuh data ber-token dari backend, jadi bergantung pada
infrastruktur berbagi data di §5.

---

## 2. Status Saat Ini

| Komponen                                 | Keadaan                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| ---------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Target ekstensi `QurafyWidgetsExtension` | Sudah ada, pakai `PBXFileSystemSynchronizedRootGroup` (path `ios/QurafyWidgets/`) — file Swift baru yang ditaruh di folder itu **otomatis ikut ter-compile**, tanpa edit `project.pbxproj`.                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| `QurafyWidgetsBundle.swift` (`@main`)    | Sudah ada, berisi `QurafyLiveActivityWidget()` + `QurafyPrayerWidget()`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Live Activity timer tilawah              | Sudah ada (`ActivityKit`, `ReadingTimerAttributes`, `LiveActivityManager.swift`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| **W1 Waktu Sholat**                      | **Sudah diimplementasikan** (`PrayerWidget.swift`): permukaan gradient gelap soft, snapshot 7 hari, penanda aktif lewat Timeline per waktu. Lima entri galeri: **Waktu Sholat** (hero + sisa jadwal, medium), **Waktu Sholat · Baris** (5 ikon berjajar, medium), **Waktu Sholat · Daftar** (medium), **Waktu Sholat · Ringkas** (small), **Waktu Sholat · Layar Kunci** (accessory inline/circular/rectangular).                                                                                                                                                                                                                             |
| **W2 Khatam Plan**                       | **Sudah diimplementasikan** (`KhatamWidget.swift`): satu entri **Khatam Plan** dengan ukuran persegi (`systemSmall`) dan panjang (`systemMedium`). Permukaan gelap `planSurface` tanpa ornamen latar, ikon mushaf terbuka, judul sans-serif besar. Versi panjang: meta `Hari/Sisa/streak` di atas progress bar, persen di ujung bar, lalu blok target bergaya Live Activity (nama surah Arab + Latin + ayat, kiri → kanan). **Saat hari ini selesai, blok target berganti ke jadwal besok dengan judul `Jadwal hari esok · Hari N`.** Snapshot ditulis `KhatamPlanBloc` saat layar Khatam Plan memuat overview — Home tidak menambah request. |
| **App Group**                            | Sudah ditambahkan: `group.app.qurafy.quran` di `ios/Runner/Runner.entitlements` dan `ios/QurafyWidgets/QurafyWidgets.entitlements`, terpasang lewat `CODE_SIGN_ENTITLEMENTS` di kedua target.                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| **Keychain Sharing**                     | Belum ada. Token disimpan di `flutter_secure_storage` (Keychain milik Runner saja).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Penulisan snapshot                       | `WidgetDataService` (Dart) → MethodChannel `app.qurafy.quran/widgets` → `UserDefaults(suiteName:)` + `WidgetCenter.reloadTimelines`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| Token warna                              | Satu sumber `WidgetTheme.swift` untuk semua widget + Live Activity: aksen `#4ADE80`, permukaan `planSurface`, teks `paper`/`muted`, hairline.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Bundle id                                | Runner = `app.qurafy.quran` · ekstensi = `app.qurafy.quran.QurafyWidgets` (pola `PBXFileSystemSynchronizedRootGroup`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |

Live Activity tidak butuh berbagi data (data dilewatkan lewat ActivityKit saat `startTimer`).
Widget tetap butuh cara membaca data saat proses aplikasi tidak berjalan — itulah peran App
Group dan snapshot di §5.

**Prasyarat uji di device (W1):** App Group `group.app.qurafy.quran` harus terdaftar di App ID
`app.qurafy.quran` dan `app.qurafy.quran.QurafyWidgets`. Dengan Automatic Signing, Xcode mendaftarkannya
saat build pertama; kalau ditolak, buka **Signing & Capabilities → + Capability → App Groups**
di kedua target. Di akun gratis (Personal Team) App Group umumnya bekerja, tetapi profile tetap
kedaluwarsa tiap 7 hari. Widget bisa dicoba di Simulator; verifikasi signing + App Group sebaiknya
di device fisik.

> **Catatan `DEVELOPMENT_TEAM`.** Nilai di `project.pbxproj` saat ini `GQBA8ZRF48`.
> `docs/focus-mode-phase3-ios-native-guide.md` menyebut `B4MMBDVUGG`. Yang benar adalah
> yang tertera di pbxproj; jangan menyalin nilai dari dokumen lain.

---

## 3. Jenis Widget iOS yang Relevan (Keluarga WidgetKit)

WidgetKit punya beberapa "keluarga" ukuran, bukan ukuran bebas. Tidak semua cocok untuk
tiap data — tabel ini jadi acuan pemilihan:

| Keluarga               | Lokasi               | Ukuran/rasio       | Cocok untuk                                                                                                 |
| ---------------------- | -------------------- | ------------------ | ----------------------------------------------------------------------------------------------------------- |
| `systemSmall`          | Home Screen          | 1×1 ikon (persegi) | satu angka besar + label (countdown sholat, % khatam, hari tersisa)                                         |
| `systemMedium`         | Home Screen          | 2×1                | dua–tiga metrik sejajar (jadwal sholat 5 waktu, target + progres)                                           |
| `systemLarge`          | Home Screen          | 2×2                | ringkasan kaya (progres + timeline + ayat) — **hindari di v1**, cenderung jadi "dashboard kecil" yang berat |
| `accessoryInline`      | Lock Screen          | satu baris teks    | `Subuh 04:41 · Khatam 64%`                                                                                  |
| `accessoryCircular`    | Lock Screen          | lingkaran kecil    | persentase progres khatam, atau hitung mundur sholat                                                        |
| `accessoryRectangular` | Lock Screen          | baris lebar        | jadwal 2–3 waktu sholat berikutnya + target baca                                                            |
| **Live Activity**      | Lock Screen / Island | dinamis            | sudah ada (timer tilawah); bukan prioritas dokumen ini                                                      |

**Keterbatasan penting (memengaruhi desain, bukan pilihan):**

1. **Tidak ada refresh real-time / per menit.** Widget di-refresh lewat _Timeline_ yang
   dijadwalkan sistem. `Text(…, style: .timer)` hanya berlaku di Live Activity, **bukan** di
   Home Screen widget. Countdown menit-ke-menit di Home Screen adalah kebohongan UI — sistem
   paling sering hanya mengizinkan refresh tiap ~15 menit dan tidak menjaminnya.
2. **Widget di-render oleh sistem, bukan proses kita.** Tidak ada Dart, tidak ada `adhan`
   package, tidak ada Dio. Yang tersedia: Swift + SwiftUI + `UserDefaults(suiteName:)` +
   `URLSession` (kalau mau fetch sendiri) + `AppIntent` (interaktif, iOS 17+).
3. **Semua teks di render dari snapshot lokal**, bukan fetch live. Widget yang "selalu
   akurat" adalah target yang tidak realistis; desain harus tampil tenang saat data basi.

Prinsip desain yang diturunkan dari keterbatasan ini:

> **Tampilkan "keadaan saat terakhir disegarkan", bukan "live".** Untuk waktu sholat, akurasi
> ke menit dijamin karena dihitung astronomis (bukan countdown render). Untuk progres khatam,
> tampilkan angka yang benar terakhir kali aplikasi dibuka, dan biarkan ketukan membuka
> aplikasi untuk angka terkini.

### 3.1 Bagaimana widget muncul di galeri

Perlu dipahami sebelum memilih "berapa desain": setiap `WidgetConfiguration` (baik
`StaticConfiguration` maupun `AppIntentConfiguration`) adalah **satu entri di galeri widget
iOS**. Varian ukuran dari config yang sama (`supportedFamilies: [.systemSmall, .systemMedium]`)
**bukan** entri terpisah — ia tampil sebagai pilihan ukuran setelah pengguna memilih widget itu.

Artinya:

- Mendaftarkan W1, W2, W3 → galeri menampilkan **3 kartu** Qurafy.
- Menambah 4 desain sholat sebagai 4 config berbeda → galeri menampilkan **4 kartu
  "Waktu Sholat"** sekaligus (ramai, dan membingungkan).
- Satu config dengan parameter gaya (`AppIntentConfiguration` + opsi "Gaya tampilan") →
  **satu kartu**, desain dipilih lewat layar "Edit Widget". Lebih rapi, tapi pilihan gaya
  tersembunyi di menu edit, bukan langsung terlihat.

**Rekomendasi:** untuk waktu sholat, daftarkan **paling banyak 2 entri** (`Ringkas` dan
`Lengkap`), lalu sediakan varian desain di dalam masing-masing (§4.1). Widget lain satu entri
masing-masing. Jangan mendaftarkan setiap desain sebagai widget terpisah — galeri yang penuh
membuat widget yang bagus justru tenggelam.

> **Catatan refresh highlight.** Highlight "sholat aktif" di widget bisa bergeser **tepat**
> di tiap waktu sholat, karena Timeline boleh memuat satu entri per batas waktu (5–6 entri
> per hari). Yang tidak mungkin adalah countdown per menit — untuk itu pakai jam statis.
> Jadi widget "semua waktu + penanda aktif" adalah kasus yang didukung platform dengan baik.

---

## 4. Kandidat Widget (dipetakan ke domain)

### W1 — Waktu Sholat (semua waktu tampil)

- **Keluarga:** `systemMedium` (utama, wajib untuk daftar lengkap) + `systemSmall` (versi
  ringkas) + `accessoryRectangular`/`accessoryInline` (Lock Screen).
- **Data:** on-device. `PrayerTimeLocalDataSourceImpl` sudah menghitung Kemenag RI
  (Subuh 20°, Isya 18°, ihtiyat +2 menit kecuali Terbit -2, madhab Syafi'i) lewat package `adhan`.
- **Isi:** **semua waktu sholat** — Subuh, Dzuhur, Ashar, Maghrib, Isya. Terbit/Syuruq
  opsional (ditampilkan lebih redup sebagai penanda, bukan sholat).
- **Strategi data:** snapshot jadwal (detail §5.2) — aplikasi menulis 7 hari ke depan ke
  App Group; widget hanya merender.
- **Refresh:** satu entri Timeline per batas waktu sholat (5–6 entri/hari) supaya penanda
  "aktif/berikutnya" bergeser tepat. Jam **statis** (waktu tidak berubah dalam sehari),
  bukan countdown per menit.
- **Deep link:** buka tab Dashboard (yang memuat prayer-time strip).
- **Tanpa login.** Widget ini boleh tampil meski belum login.

#### 4.1 Varian desain (semua pakai token §6)

Ada empat arah visual yang semuanya "clean elegan" dan konsisten bahasa Qurafy. Pilih 2 yang
didaftarkan, sisanya bisa jadi gaya di dalam config.

**A. Daftar (medium) — default, paling terbaca.**
Semua waktu sebagai baris vertikal rata kiri; jam rata kanan. Sholat aktif = teks `accent`

- titik `accent`; yang lewat = `faint`; yang akan datang = `body`. Tanpa kolom, tanpa kotak.

```
Subuh     04:41     ← faint
Dzuhur    11:51     ← faint
Ashar     15:05     ← accent + ● (aktif)
Maghrib   17:58     ← body
Isya      19:08     ← body
```

**B. Strip (medium) — horizontal, rapat.**
Lima–enam kolom sejajar: nama di atas (`caption muted`), jam di bawah (`body` 15sp
monospaced). Kolom aktif diberi latar `accentSoft` radius 8, teks `accent`. Cocok untuk
kesan "satu pandangan".

```
Subuh   Dzuhur   Ashar    Maghrib   Isya
04:41   11:51    15:05    17:58     19:08
                    ▔▔▔▔▔
```

**C. Fokus + sisa (small & medium) — satu dominan.**
Waktu berikutnya besar (34sp `ink` + `dalam 1j 12m` `muted`), lalu sisa waktu sebagai
deret kecil di bawah. Untuk `systemSmall` ini yang paling masuk akal karena tidak memaksa
6 baris di ruang sempit.

```
Dzuhur
11:51
dalam 1j 12m
Ashar 15:05 · Maghrib 17:58 · Isya 19:08
```

**D. Garis waktu (medium/large) — paling editorial.**
Garis vertikal tipis `edgeSoft` dengan titik per waktu: aktif = titik `accent` terisi,
lewat = titik `faint`, akan datang = cincin `edge` kosong. Nama + jam di kanan titik.
Kesan "perjalanan hari" yang tenang, serupa `PlanTimelineList` di aplikasi.

```
●─ Subuh    04:41
●─ Dzuhur   11:51
◉─ Ashar    15:05   ← accent
○─ Maghrib  17:58
○─ Isya     19:08
```

**Aturan yang berlaku di keempatnya:** label sentence-case (`Subuh`, bukan `SUBUH`), tanpa
`letterSpacing` dekoratif, hanya satu warna aksen (`accent`) untuk menandai yang aktif,
waktu yang lewat memakai `faint`/`muted` (bukan merah), dan bila Terbit ditampilkan ia lebih
redup dari sholat. Tidak ada ikon dekoratif berlebih — jam dan nama sudah cukup.

### W2 — Target bacaan hari ini (Khatam Plan)

- **Keluarga:** `systemMedium` (utama). Bisa `systemSmall` (hanya %) sebagai varian ringkas.
- **Data:** `GET /api/v1/tracker/khatam/plans/active` → `currentSchedule` (range hari ini,
  `sessionSummary`, `progress`). Ada juga `GET /plans/:id/overview`.
- **Strategi data:** snapshot (§5.2). Setiap selesai baca / app resume, tulis snapshot.
- **Refresh:** entri Timeline jangka pendek (15–30 menit) + refresh paksa saat app menulis
  snapshot baru (`WidgetCenter.shared.reloadTimelines`).
- **Deep link:** `dashboardPath` (atau langsung `khatamReaderPath` kalau ada sesi berjalan).
- **Gating:** gratis untuk semua (target harian adalah core product, bukan Pro).

**UI (systemMedium) — permukaan gelap `planSurface`:**

```
┌────────────────────────────────────────┐
│  Khatam Ramadhan          Hari 5/30     │   ← judul Lora + meta muted
│                                        │
│  Al-Baqarah 2:120  →  2:141            │   ← rentang bacaan hari ini
│  ▓▓▓▓▓▓▓▓░░░░░░░░░░  64%               │   ← progress bar chart token
│  Sisa hari ini 8 halaman                │   ← caption muted
└────────────────────────────────────────┘
```

Ini satu-satunya widget yang memakai **massa gelap** `planSurfaceStart → planSurfaceEnd`
(konsisten §9.5 design-system: kartu target Khatam = gelap, fokal point tunggal). Widget
lain tetap terang/flat.

### W3 — Khatam Bareng (Group Plan)

- **Keluarga:** `systemMedium` (utama). `systemSmall` = hanya % kolektif + nama grup.
- **Data:** `GET /api/v1/khatam/groups/me` (daftar grup) + `…/{groupId}` (detail/progres).
- **Strategi data:** snapshot (§5.2). Grup aktif teratas (atau grup yang dipilih pengguna)
  ditulis saat app dibuka.
- **Refresh:** Timeline jangka pendek + reload saat app menulis snapshot.
- **Deep link:** `khatamGroupListPath` atau `khatamGroupDetailPath/:groupId`.
- **Gating:** mematuhi aturan **tanpa peringkat** (`BR-GROUP-3`, `khatam-group-ui.md` §2) —
  widget menampilkan **angka agregat saja**, tidak pernah "siapa belum baca", tidak pernah
  leaderboard.

**UI (systemMedium) — terang/flat:**

```
┌────────────────────────────────────────┐
│  Keluarga Ramadhan        Estafet       │   ← nama + badge mode
│  5 anggota · sisa 12 hari              │   ← meta muted
│  ▓▓▓▓▓▓░░░░░░░░░░  48%                 │   ← progress kolektif
│  "M dari N ayat selesai"               │   ← caption, tanpa identitas
└────────────────────────────────────────┘
```

### W4 — Countdown target khatam

- **Keluarga:** `accessoryInline` atau `systemSmall`.
- **Data:** `plans/active` → `progress.daysRemaining`, `targetDate`.
- **UI:** `Tersisa 18 hari` + nama plan. Nilai tambah rendah sendiri — sebaiknya digabung
  ke W2 (`systemMedium` sudah memuat `Hari 5/30`), bukan widget terpisah. **Prioritas rendah,
  kerjakan hanya kalau diminta.**

### W5 — Ayat / mutiara harian

- **Keluarga:** `systemMedium`.
- **Data:** `GET /api/v1/notifications` kategori `hikmah` / push `daily_verse`, atau cache
  lokal ayat terakhir.
- **UI:** teks Arab (RTL, font KFGQPC/Amiri — lihat §3.3 design-system) + terjemahan singkat.
  Perlu perhatian ekstra: render teks Arab di widget butuh font yang ikut di-bundle ke
  ekstensi, dan `TextDirection.rtl` eksplisit.
- **Risiko:** teks Arab multi-baris di widget rawan terpotong; nilai estetiknya menurun di
  ukuran kecil. **Defer ke phase berikutnya** sampai W1–W3 mapan.

### W6 — Lanjut baca / shortcut

- **Keluarga:** `systemSmall` atau `accessoryCircular`.
- **UI:** tombol/angka "Lanjut baca" → buka `khatamReaderPath`.
- Dengan iOS 17 bisa jadi **interaktif** (`AppIntent`) — satu ketukan langsung lanjut tanpa
  membuka aplikasi dulu. Nilai tambah rendah; masuk phase akhir.

---

## 5. Arsitektur Berbagi Data (bagian tersulit)

Widget berjalan di proses terpisah dan **tidak bisa memanggil Dart, package `adhan`, atau
Dio**. Semua data harus tersedia lewat mekanisme sistem:

### 5.1 Kanal data yang tersedia

| Kanal                                     | Untuk apa                                                                                           | Butuh konfigurasi                                                                            |
| ----------------------------------------- | --------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| **App Group `UserDefaults(suiteName:)`**  | Snapshot JSON kecil (jadwal sholat, progres, target, ayat) yang ditulis Runner dan dibaca ekstensi. | `com.apple.security.application-groups` di **kedua** target + id grup yang sama.             |
| **Keychain Sharing**                      | Widget fetch API sendiri dengan token dari `flutter_secure_storage`.                                | `keychain-access-groups` di kedua target. Lebih kompleks, port auth + `URLSession` ke Swift. |
| **`WidgetCenter.shared.reloadTimelines`** | Memberi tahu sistem "ada data baru, render ulang sekarang" dari Runner.                             | Tidak ada — API standar.                                                                     |
| **Timeline provider**                     | Menjadwalkan kapan widget di-render berikutnya.                                                     | Tidak ada — API standar.                                                                     |

### 5.2 Dua strategi, dua data

**(a) Snapshot (rekomendasi v1) — untuk semua widget.**
Runner menulis JSON ringan ke App Group setiap kali ada perubahan yang relevan (selesai baca,
app resume, login, buka detail grup). Ekstensi hanya membaca snapshot dan merender. Kelebihan:
tanpa port auth/API ke Swift, tanpa duplikasi logika, satu sumber kebenaran tetap di Runner.
Kekurangan: data basi sampai app dibuka lagi — diterima, karena widget memang bukan
pengganti aplikasi.

**(b) Rekomputasi on-device di Swift — khusus W1 (waktu sholat).**
Karena waktu sholat murni astronomis dan tidak butuh login, ada dua pilihan untuk W1:

1. **Snapshot jadwal** dari Runner (konsisten dengan strategi a): Runner yang sudah punya
   `adhan` menulis 7 hari jadwal + nama kota ke App Group. Widget merender tanpa hitung apa pun.
2. **Port rumus Kemenag ke Swift**: ekstensi menghitung sendiri dari koordinat terakhir yang
   disimpan di App Group. Sekitar ~60 baris (parameter Kemenag + `PrayerTimes`). Kelebihan:
   widget tetap akurat meski app lama tidak dibuka. Kekurangan: duplikasi logika (satu di
   Dart, satu di Swift) yang harus diuji dua kali.

Rekomendasi: **mulai dengan (1)**, naik ke (2) hanya kalau ternyata jadwal sering basi
(setelah beberapa hari tanpa membuka app). Perhitungan Kemenag sudah dipakai identik di
`prayer_time_local_data_source.dart`; port Swift-nya harus menyalin angka yang sama persis
(Subuh 20°, Isya 18°, ihtiyat +2 kecuali Terbit -2, madhab Syafi'i).

### 5.3 Bentuk snapshot

Satu kunci per jenis data, nilai = JSON string. Contoh:

```json
// key: "qurafy.widgets.prayer"
{ "city": "Jakarta, ID", "days": [ { "date": "2026-11-06", "subuh": "04:41", "dzuhur": "11:51", "ashar": "15:05", "maghrib": "17:58", "isya": "19:08" } ] }

// key: "qurafy.widgets.khatam"
{ "planTitle": "Khatam Ramadhan", "day": 5, "totalDays": 30, "percent": 64, "startLabel": "Al-Baqarah 2:120", "endLabel": "2:141", "remainingPages": 8 }

// key: "qurafy.widgets.group"
{ "name": "Keluarga Ramadhan", "mode": "estafet", "memberCount": 5, "daysRemaining": 12, "percent": 48, "doneLabel": "3120 dari 6236 ayat" }
```

Snapshot ditulis lewat satu `MethodChannel` baru (pola yang sama dengan
`LiveActivityService`/`FocusLockService`), atau — lebih bersih — service Dart yang memanggil
`UserDefaults(suiteName:)` via channel dan menulis JSON. Ekstensi membaca dengan
`UserDefaults(suiteName: "group.app.qurafy.quran")`.

---

## 6. Design System → SwiftUI

Widget **wajib** memakai token yang sama dengan aplikasi, diterjemahkan ke `Color` Swift.
Perbedaan utama dari Live Activity yang sudah ada: Home Screen widget tampil di latar
**terang maupun gelap**, jadi warnanya harus merespons `@Environment(\.colorScheme)`,
bukan di-hardcode satu nilai.

### 6.1 Token warna

```swift
enum QfColor {
    static let paper  = Color(red: 250/255, green: 250/255, blue: 250/255)  // light
    static let ink    = Color(red: 10/255,  green: 10/255,  blue: 10/255)
    static let body   = Color(red: 38/255,  green: 38/255,  blue: 38/255)
    static let muted  = Color(red: 115/255, green: 115/255, blue: 115/255)
    static let faint  = Color(red: 163/255, green: 163/255, blue: 163/255)
    static let edgeSoft = Color(red: 242/255, green: 242/255, blue: 242/255)
    static let accent = Color(red: 22/255,  green: 163/255, blue: 74/255)   // #16A34A light
    static let accentDark = Color(red: 74/255, green: 222/255, blue: 128/255) // #4ADE80 dark
    static let chartLight = Color(red: 22/255, green: 163/255, blue: 74/255)
    static let chartDark  = Color(red: 34/255, green: 197/255, blue: 94/255)  // #22C55E
    // planSurface (gelap, sama di kedua mode):
    static let planSurfaceStart = Color(red: 38/255,  green: 41/255,  blue: 43/255)  // #26292B
    static let planSurfaceEnd   = Color(red: 13/255,  green: 15/255,  blue: 16/255)  // #0D0F10
}
```

Fungsi bantu untuk memilih token berdasarkan mode (mirip yang sudah dipakai Live Activity,
tapi sekarang sadar warna sistem):

```swift
@Environment(\.colorScheme) var scheme
var accent: Color { scheme == .dark ? QfColor.accentDark : QfColor.accent }
var inkOnPaper: Color { scheme == .dark ? QfColor.paper : QfColor.ink }
```

> **Catatan:** Live Activity yang ada meng-hardcode `qfAccent = #4ADE80` (nilai dark) di atas
> latar `qfInk`. Itu benar untuk Live Activity yang memang selalu gelap. Home Screen widget
> tidak boleh menyalin pola itu mentah-mentah — ia harus merespons `colorScheme`.

### 6.2 Tipografi

| Peran                      | Font SwiftUI                                                                    | Token aplikasi               |
| -------------------------- | ------------------------------------------------------------------------------- | ---------------------------- |
| Judul plan (widget Khatam) | `Font.custom("Lora", size: 15).weight(.semibold)`                               | `font-voice` / Lora SemiBold |
| Angka dominan (jam, %)     | `.system(size: 34, weight: .semibold, design: .rounded)` + `.monospacedDigit()` | `heading`                    |
| Label / meta               | `.system(size: 12)` warna `muted`                                               | `caption`                    |
| Teks Arab (W5, deferred)   | font KFGQPC/Amiri yang di-bundle ke ekstensi + `TextDirection.rtl`              | §3.3                         |

### 6.3 Prinsip visual yang mengikat

1. **Putih–hitam–hijau saja.** Tidak ada warna baru. `missed` tetap netral abu (`muted`),
   bukan merah — konsisten §8.3 design-system.
2. **Flat, kecuali kartu Khatam.** Hanya widget W2 yang boleh memakai gradasi gelap
   `planSurfaceStart → planSurfaceEnd` (135°). Selebihnya latar `surface` polos + border
   `edgeSoft` 1px + shadow sangat lembut (bukan dua-duanya tebal).
3. **Border tipis, bukan shadow tebal.** Bayangan lembut `blur 20 / y 8 / black 0.045` hanya
   bila diperlukan untuk memisahkan dari wallpaper; iOS memberi `.containerBackground` sendiri,
   jadi hindari shadow custom kecuali di atas wallpaper gelap.
4. **Label sentence-case.** `Subuh`, `Hari 5/30`, `Sisa hari ini` — tidak ada uppercase
   ber-tracking (`NAMA PLAN`), tidak ada `letterSpacing` dekoratif. Ini ciri default AI yang
   paling sering muncul; pastikan tidak masuk.
5. **Satu fokal point per widget.** Satu angka besar atau satu progress bar, bukan dua-duanya
   bertumpuk di satu kartu kecil.
6. **Ikon outline.** Gunakan `SF Symbols` line-style (stroke tipis), konsisten §10 design-system.
7. **Hormati reduce-motion.** Widget tidak pakai animasi; `timeline`-nya tidak boleh
   mengandalkan transisi.

---

## 7. Rekomendasi UI per Widget (spesifikasi ringkas)

Spesifikasi visual per widget mengikuti token §6. Diagram di §4 adalah sketsa; ini aturan
yang lebih presisi.

### 7.1 W1 Waktu Sholat — `systemMedium` (daftar lengkap) + `systemSmall` (ringkas)

- **Latar:** `surface` (light) / `#171717` (dark), radius mengikuti `.containerBackground`.
- **Medium (varian A/B/D):** semua 5 sholat tampil. Nama `body`/`muted` 13sp, jam `body` 15sp
  `monospacedDigit()`. Aktif = `accent` + titik 5px; lewat = `faint`; akan datang = `body`.
  Terbit (opsional) 11sp `faint`, tanpa titik.
- **Small (varian C):** waktu berikutnya 34sp `ink` `monospacedDigit()`, `dalam 1j 12m`
  (`muted`, 11sp), sisa waktu satu baris `caption` `faint`.
- **Padding:** `space-4` (16) horizontal, `space-3` (12) vertikal; jarak antar-baris 6–8.
- **Lock Screen `accessoryRectangular`:** dua kolom — kiri nama + jam sholat berikutnya,
  kanan waktu sesudahnya. `accessoryCircular` = nama sholat aktif + jam. `accessoryInline` =
  satu baris `Subuh 04:41 · Maghrib 17:58`.

### 7.2 W2 Target Khatam — `systemMedium` (permukaan gelap)

- **Latar:** `LinearGradient(planSurfaceStart → planSurfaceEnd, 135°)`, radius 16–20.
- **Header:** judul plan Lora SemiBold (`paper`, 15sp) + `Hari 5/30` (`muted`, 12sp) di kanan.
- **Tengah:** rentang `startLabel → endLabel` (`paper`, 13.5sp).
- **Progress bar:** track `white 16%` / fill `chart` (light `#16A34A`, dark `#22C55E`),
  tinggi 6–8dp, radius penuh.
- **Kaki:** `%` (`paper`, 20sp bold) + `Sisa hari ini 8 halaman` (`muted`, 11sp).
- Teks `paper`/`muted` di atas permukaan gelap **selalu**, apapun `colorScheme` (permukaan
  ini gelap di kedua mode).

### 7.3 W3 Khatam Bareng — `systemMedium` (terang/flat)

- **Latar:** `surface` + border `edgeSoft` 1px (atau `.containerBackground`), radius 16.
- **Header:** nama grup (`ink`, 15sp semibold) + badge mode pill `edgeSoft`/`muted` 11sp.
- **Meta:** `5 anggota · sisa 12 hari` (`muted`, 12sp).
- **Progress kolektif:** track `edgeSoft`, fill `chart`.
- **Kaki:** `"3120 dari 6236 ayat"` (`muted`, 11sp) — **agregat saja**, tanpa nama/peringkat.

---

## 8. Deep Linking

**Status implementasi W1: widget tidak memakai `widgetURL`.** Ketukan membuka aplikasi di
layar default (splash → dashboard), yang memang tujuan satu-satunya saat ini. Ini disengaja:
aplikasi belum punya handler deep link, dan `qurafy://home/dashboard` dibaca go_router
sebagai rute tak dikenal sehingga memunculkan halaman error.

Karena itu `FlutterDeepLinkingEnabled = false` dipasang di `Info.plist` supaya URL apa pun
yang masih ter-cache di widget lama tidak diparse sebagai rute. Skema `qurafy` tetap
didaftarkan agar tap tetap membuka aplikasi.

Saat W2/W3/W6 membutuhkan tujuan spesifik, kerjakan handler-nya lebih dulu:
tambahkan `app_links` (butuh konfirmasi karena di luar tech stack) atau tangkap URL di
`AppDelegate` lalu teruskan lewat MethodChannel ke `GoRouter.go(...)`. Baru setelah handler
ada, `widgetURL` boleh dipasang kembali — dengan path yang cocok, mis. `qurafy:///khatam/reader`.

| Widget           | Tautan (saat handler siap)          | Rute                       |
| ---------------- | ----------------------------------- | -------------------------- |
| W1 Waktu sholat  | — (buka home)                       | `dashboardPath` via splash |
| W2 Target khatam | `qurafy:///home/plan`               | `planPath`                 |
| W3 Grup          | `qurafy:///khatam/groups/<groupId>` | `khatamGroupDetailPath`    |
| W6 Lanjut baca   | `qurafy:///khatam/reader`           | `khatamReaderPath`         |

---

## 9. Rencana Implementasi Bertahap

Urutan ini menaruh infrastruktur yang paling mahal di depan, dan widget yang paling murah
(W1) sebagai pembuktian pertama tanpa risiko backend.

### Phase A — Fondasi berbagi data + W1 Waktu Sholat

1. Aktifkan **App Group** di kedua target (Runner + ekstensi), id `group.app.qurafy.quran`.
2. Tambah `MethodChannel` baru (mis. `app.qurafy.quran/widgets`) + service Dart
   `WidgetDataService` yang menulis snapshot JSON ke `UserDefaults(suiteName:)`.
3. Runner menulis snapshot jadwal sholat (7 hari) setiap kali `PrayerTimeBloc` berhasil hitung
   - saat `AppLifecycleState.resumed`.
4. Tambah `PrayerWidget` (`StaticConfiguration`) di `QurafyWidgetsBundle`, baca snapshot,
   render `systemSmall` + `accessoryRectangular`/`accessoryInline`.
5. Deep link `qurafy://home/dashboard`.

### Phase B — W2 & W3 (butuh token, tetap snapshot)

1. Perluas `WidgetDataService` untuk menulis snapshot khatam & grup (dipicu: selesai baca,
   app resume, buka detail grup, login).
2. `KhatamProgressWidget` (permukaan gelap) + `GroupProgressWidget` (terang) di bundle.
3. `WidgetCenter.shared.reloadTimelines` setelah Runner menulis snapshot.
4. Deep link masing-masing.

### Phase C — Polish & gating

1. Preview widget (`#Preview`) + asset logo yang sudah dipakai Live Activity.
2. Verifikasi gating Free/Pro: W2 gratis; W3 menampilkan data agregat tanpa peringkat; tidak
   ada fitur Pro yang bocor lewat widget tanpa paywall.
3. Tangani keadaan kosong (belum login / belum ada plan / belum ada grup): tampilkan
   placeholder tenang `Belum ada rencana` + ajakan membuka app — bukan kartu kosong.

### Phase D — (opsional) interaktif & ayat harian

1. iOS 17 interaktif (`AppIntent`) untuk "Lanjut baca".
2. W5 ayat harian (teks Arab + bundle font + RTL).

---

## 10. Keputusan Teknis & yang Perlu Konfirmasi

Sebelum menulis kode, beberapa keputusan ini harus diputuskan (banyak di antaranya butuh
perubahan yang tidak bisa dibalik dengan mudah, seperti App Group / Keychain Sharing):

1. **Id App Group.** `group.app.qurafy.quran` diusulkan. Butuh sinkron dengan Apple Developer
   portal (App ID harus mengaktifkan capability App Groups). Ini blocker administratif,
   mirip Family Controls di `focus-mode-phase3-ios-native-guide.md`.
2. **Snapshot vs fetch mandiri.** Dokumen ini merekomendasikan snapshot (Runner menulis,
   widget membaca). Alternatif (widget fetch API sendiri dengan Keychain Sharing + port
   auth) jauh lebih kompleks — konfirmasi apakah diterima bahwa widget menampilkan data
   "terakhir app dibuka", bukan real-time.
3. **W1: snapshot vs port rumus ke Swift.** Rekomendasi mulai dari snapshot. Port ke Swift
   hanya kalau jadwal terbukti sering basi.
4. **Deep link: skema kustom vs Universal Link.** Pilih satu untuk semua widget.
5. **Widget mana yang dikerjakan dulu.** Rekomendasi urutan W1 → W2 → W3. W4/W5/W6 bersifat
   opsional dan tidak direncanakan di v1.
6. **Bundle id ekstensi.** Pastikan `app.qurafy.quran.QurafyWidgets` (pola saat ini) konsisten
   dengan App ID di portal; App Group hanya bisa dipakai bila id grup terdaftar di **kedua**
   App ID (Runner + ekstensi).
7. **Gating fitur.** Konfirmasi bahwa W2 (target harian) gratis dan tidak ada permukaan Pro
   yang muncul di widget tanpa paywall.
8. **Jumlah entri sholat di galeri.** Rekomendasi: 2 entri (`Ringkas` = varian C,
   `Lengkap` = varian A). Konfirmasi apakah mau lebih dari itu, atau cukup satu entri dengan
   opsi gaya lewat layar "Edit Widget".

---

## 11. Ringkasan Rekomendasi

- **Kerjakan W1 (waktu sholat) dulu** — on-device, tanpa login, tanpa backend, risiko paling
  kecil, dan membuktikan seluruh infrastruktur App Group + snapshot. W1 menampilkan **semua
  waktu sholat** di `systemMedium` (varian A/B/D) dan versi ringkas di `systemSmall` (varian C),
  dengan penanda aktif yang bergeser tepat lewat entri Timeline per batas waktu.
- **W2 (target khatam) dan W3 (grup)** adalah nilai produk tertinggi, bergantung pada
  infrastruktur berbagi data yang sama — kerjakan berurutan setelah W1 hijau.
- **Pakai snapshot, bukan fetch mandiri** di v1. Widget tampil "keadaan terakhir disegarkan",
  bukan live; itu keterbatasan platform yang harus diterima sejak desain, bukan ditemukan
  belakangan.
- **Satu widget = satu fokal point**, flat kecuali kartu Khatam yang gelap, putih–hitam–hijau,
  label sentence-case. Bahasa visual Qurafy diterjemahkan apa adanya ke SwiftUI — tidak ada
  gaya baru.
