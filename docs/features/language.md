# Multi-Language (English & Bahasa Indonesia)

Status: **Draft — Rencana Implementasi.** Dokumen ini menjadi spesifikasi teknis,
latar belakang, solusi arsitektur, dan roadmap pengerjaan fitur dukungan
multi-bahasa (**English** dan **Bahasa Indonesia**) pada aplikasi Qurafy, dengan
**English (`en`) sebagai bahasa default**.

Terkait: `docs/prd-mvp.md`, `docs/design-system.md`,
`docs/flutter-clean-architecture.md`, `docs/flutter-tech-stack.md`,
`docs/api-contract.md`, `docs/notifications.md`.

---

## 1. Ringkasan Keputusan

| Keputusan | Nilai |
| --- | --- |
| Bahasa didukung (v1) | English (`en`) dan Bahasa Indonesia (`id`) |
| Bahasa default | **English (`en`)** — deterministik, fallback selalu ke `en` |
| Mesin lokalisasi | `flutter_localizations` (SDK) + `gen_l10n` (`.arb`), tanpa paket pihak ketiga baru |
| Sumber kebenaran key | `lib/l10n/app_en.arb` (template ARB) |
| State management | `LocaleCubit` (`@lazySingleton`, di-provide di akar `MyApp`) |
| Persistensi lokal | `QurafyPreferenceStore` (key `app_language`, sinkron in-memory via `SharedPreferences`) |
| Sinkronisasi server | Header `Accept-Language` via Dio interceptor; sinkronisasi field `language` di `PATCH /settings` bersifat opsional (fase lanjutan) |
| Penerapan perubahan | Real-time tanpa restart aplikasi |
| Ruang lingkup | UI aplikasi, format tanggal/angka, pesan error API, dan notifikasi lokal (terpisah dari bahasa terjemahan ayat Al-Qur'an) |

---

## 2. Latar Belakang

Qurafy dirancang sebagai aplikasi pendamping membaca Al-Qur'an dan pencapaian
Khatam yang sejak awal dibangun untuk kebutuhan SaaS modern. Pada fase
pengembangan awal, seluruh copywriting antarmuka aplikasi ditulis langsung dalam
Bahasa Indonesia untuk mempercepat iterasi produk.

Seiring berkembangnya produk menuju peluncuran lebih luas, Qurafy menargetkan
dua segmen pengguna sekaligus:
1. **Pengguna global (internasional)** yang menjadikan **Bahasa Inggris** sebagai
   bahasa utama aplikasi sehari-hari maupun bahasa standar di App Store / Play
   Store.
2. **Pengguna Indonesia** sebagai basis komunitas awal yang terbiasa dengan
   antarmuka Bahasa Indonesia yang hangat dan natural.

Menjadikan **English (`en`)** sebagai bahasa default sekaligus menyediakan opsi
**Bahasa Indonesia (`id`)** yang mudah diganti kapan saja memungkinkan Qurafy
siap ekspansi global tanpa mengorbankan kenyamanan pengguna lokal.

### Audit Fakta Kode Saat Ini

Berdasarkan kondisi codebase saat ini:

| Komponen | Lokasi | Kondisi Saat Ini |
| --- | --- | --- |
| Dependensi i18n | `pubspec.yaml` | `intl: ^0.20.3` sudah terpasang, namun `flutter_localizations` dan `generate: true` belum diaktifkan; `l10n.yaml` belum ada. |
| Bootstrap aplikasi | `lib/main.dart` | `initializeDateFormatting('id_ID', null)` di-hardcode; `MaterialApp.router` belum mengatur `locale`, `supportedLocales`, dan `localizationsDelegates`. |
| Penyimpanan lokal | `lib/core/storage/qurafy_preference_store.dart` | Sudah ada pintu tunggal `QurafyPreferenceStore` berbasis `SharedPreferences` (pembacaan sinkron in-memory). |
| Preferensi user | `lib/features/settings/domain/entities/user_settings.dart` | Belum memiliki properti `language` (hanya `theme`, `readerMode`, `arabicFontFamily`, `arabicFontSize`, `recitationId`, `showTranslation`, `showTransliteration`, `showTajweed`, `mushafTheme`). |
| Pesan error API | `lib/core/network/api_error_messages.dart` | Kamus `_byCode` berisi kalimat Bahasa Indonesia hardcoded. |
| Interceptor jaringan | `lib/core/network/` | Sudah ada `TimezoneInterceptor` (`X-Timezone`), belum ada `LanguageInterceptor` (`Accept-Language`). |
| Cakupan modul UI | `lib/features/` | Terdapat **30 folder fitur** (~945+ file `.dart`) dengan teks antarmuka Bahasa Indonesia yang masih hardcoded di widget/page/bloc. |
| Layanan latar & notifikasi | `lib/main.dart`, `lib/core/services/`, `prayer_time`, `habit_tracker` | Nama channel audio (`Pemutaran murottal`), notifikasi adzan, dan pengingat habit masih menggunakan string hardcoded. |

---

## 3. Permasalahan

1. **String UI tersebar dan hardcoded**
   Teks tombol, judul halaman, label form, dialog, snackbar, hingga empty state
   tertanam langsung sebagai literal string Bahasa Indonesia di 30 fitur dan
   `lib/core/widgets/`. Tanpa sistem lokalisasi terpusat, penambahan bahasa
   kedua tidak mungkin dilakukan secara terukur.
2. **Format tanggal, hari, dan waktu terkunci pada `id_ID`**
   Pemanggilan `initializeDateFormatting('id_ID', null)` di `main.dart` dan
   penggunaan `DateFormat(..., 'id_ID')` di berbagai layar (Khatam, Journey,
   Prayer Time, Weekly Recap) akan tetap menampilkan nama hari/bulan Indonesia
   meskipun bahasa aplikasi diubah ke Inggris.
3. **Pesan error dan komunikasi backend belum sadar bahasa**
   `api_error_messages.dart` hanya memetakan error code backend ke Bahasa
   Indonesia, dan klien Dio belum mengirim header `Accept-Language` sehingga
   server tidak mengetahui preferensi bahasa klien (penting untuk push
   notification maupun pesan dinamis server).
4. **Siklus hidup state bahasa berbeda dari `SettingsBloc`**
   `SettingsBloc` saat ini baru dimuat setelah pengguna login dan di-reset ke
   guest settings saat logout (`UseGuestSettingsEvent`). Sementara itu, bahasa
   harus sudah aktif sejak frame pertama (**Splash, Onboarding, Auth**) dan
   **tidak boleh ikut ter-reset** saat pengguna keluar dari akun.
5. **Notifikasi lokal tidak otomatis ikut berubah**
   Notifikasi terjadwal (waktu sholat/adzan, pengingat habit) menyimpan judul
   dan isi teks pada saat penjadwalan dilakukan. Jika pengguna mengganti bahasa,
   notifikasi yang sudah terjadwal akan tetap muncul dalam bahasa lama kecuali
   dijadwalkan ulang.
6. **Risiko inkonsistensi istilah Islami dan overflow tata letak**
   Panjang kata Bahasa Indonesia rata-rata 15–25% lebih panjang dibanding Bahasa
   Inggris (atau sebaliknya pada frasa tertentu), sehingga rawan memicu teks
   terpotong/overflow di chip, tab, tombol, dan kartu. Selain itu, istilah khas
   seperti *Khatam*, *Juz*, *Surah*, *Ayah*, *Murajaah*, dan *Adhan* perlu
   kesepakatan penulisan agar konsisten di seluruh layar.

---

## 4. Solusi & Arsitektur Teknis

### 4.1 Teknologi Lokalisasi: Official Flutter `gen_l10n` (ARB)

Menggunakan solusi resmi Flutter (`flutter_localizations` dari SDK + `gen_l10n`
berbasis file `.arb`):

- **Sesuai aturan dependensi (`AGENTS.md` §8)**: tidak menambah paket pihak
  ketiga baru; `flutter_localizations` adalah bagian dari Flutter SDK dan `intl`
  sudah terpasang di `pubspec.yaml`.
- **Compile-time type safety**: setiap key menghasilkan getter/method Dart di
  `AppLocalizations`, sehingga typo key langsung terdeteksi oleh `flutter analyze`.
- **Mendukung ICU MessageFormat**: plural (`{count, plural, =1{1 day} other{{count} days}}`),
  placeholder berparameter, serta format tanggal/angka.
- **Zero runtime JSON parsing**: kode Dart hasil generate ringan dan cepat saat
  render.

### 4.2 Konfigurasi & Struktur File

Konfigurasi di root proyek (`l10n.yaml`):

```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
output-class: AppLocalizations
output-dir: lib/l10n/generated
synthetic-package: false
untranslated-messages-file: l10n_untranslated.json
nullable-getter: false
```

> `template-arb-file: app_en.arb` menegaskan bahwa **English adalah bahasa
> default sekaligus sumber kebenaran seluruh key**. `untranslated-messages-file`
> dipakai untuk mendeteksi key yang belum diterjemahkan ke `app_id.arb` sebelum
> rilis.

Struktur folder yang ditambahkan:

```text
l10n.yaml
lib/
├── l10n/
│   ├── app_en.arb                        # Template & default (English)
│   ├── app_id.arb                        # Terjemahan (Bahasa Indonesia)
│   └── generated/                        # Hasil flutter gen-l10n (gitignore / generated)
│       ├── app_localizations.dart
│       ├── app_localizations_en.dart
│       └── app_localizations_id.dart
└── core/
    ├── localization/
    │   ├── app_language.dart             # Enum AppLanguage (en, id) + metadata locale
    │   ├── locale_cubit.dart             # @lazySingleton Cubit untuk state locale
    │   ├── locale_state.dart             # Equatable state
    │   └── date_format_helper.dart       # Helper DateFormat berbasis locale aktif
    └── network/
        └── language_interceptor.dart     # Dio interceptor pengirim Accept-Language
```

#### Konvensi Penamaan Key ARB

Agar mudah dirawat pada 30 modul fitur, semua key wajib mengikuti pola
`camelCase` berprefiks scope:

- Global / bersama: `common<Action/Label>` — contoh: `commonSave`, `commonCancel`,
  `commonRetry`, `commonLoading`, `commonClose`.
- Per fitur: `<feature><Screen/Context><Element>` — contoh:
  - `settingsTitle` → `"Settings"` / `"Pengaturan"`
  - `settingsLanguageTitle` → `"Language"` / `"Bahasa"`
  - `khatamCreateSubmitCta` → `"Create Khatam Plan"` / `"Buat Rencana Khatam"`
  - `khatamProgressDaysLeft` → `"{count, plural, =1{1 day left} other{{count} days left}}"`
- Error API: `errorCode<CodeName>` atau dipetakan melalui `api_error_messages.dart`
  yang membaca `AppLanguage`.

#### Akses Ringkas di Presentation Layer

Tambahkan getter pada `lib/core/extensions/context_extension.dart`:

```dart
AppLocalizations get l10n => AppLocalizations.of(context);
```

Sehingga widget cukup memanggil `context.l10n.settingsTitle` tanpa boilerplate
panjang.

---

### 4.3 Domain Model, State Management & Persistensi

#### 1. `AppLanguage` (`lib/core/localization/app_language.dart` — Pure Dart)

```dart
enum AppLanguage {
  en(code: 'en', intlLocale: 'en_US', nativeName: 'English'),
  id(code: 'id', intlLocale: 'id_ID', nativeName: 'Bahasa Indonesia');

  const AppLanguage({
    required this.code,
    required this.intlLocale,
    required this.nativeName,
  });

  final String code;
  final String intlLocale;
  final String nativeName;

  static const AppLanguage defaultLanguage = AppLanguage.en;

  static AppLanguage fromCode(String? code) {
    return switch (code?.toLowerCase()) {
      'id' || 'id_id' => AppLanguage.id,
      _ => defaultLanguage,
    };
  }
}
```

#### 2. `LocaleCubit` (`lib/core/localization/locale_cubit.dart`)

- Didaftarkan sebagai `@lazySingleton` melalui `injectable` + `get_it`.
- Membaca nilai awal secara **sinkron** dari `QurafyPreferenceStore` di
  constructor dengan key `app_language`. Jika belum ada nilai tersimpan, state
  awal otomatis `AppLanguage.en` (**English default**).
- Menyediakan method `setLanguage(AppLanguage language)`:
  1. Jika sama dengan state saat ini, abaikan (no-op).
  2. Emit state baru seketika (UI langsung berubah tanpa restart).
  3. Simpan ke `QurafyPreferenceStore.write<String>('app_language', language.code)`.
  4. Perbarui `Intl.defaultLocale = language.intlLocale`.
  5. Picu penjadwalan ulang notifikasi lokal (adzan & pengingat habit) agar
     teks notifikasi berikutnya menggunakan bahasa baru.
- **Terpisah dari `SettingsBloc`**:
  - Aktif sejak layar Splash, Onboarding, dan Login (sebelum token auth ada).
  - Tidak ikut ter-reset saat `AuthBloc` berpindah ke `Unauthenticated`.

#### 3. Integrasi di `lib/main.dart`

- Inisialisasi kedua data format tanggal sekaligus saat startup:
  ```dart
  await Future.wait([
    initializeDateFormatting('en_US', null),
    initializeDateFormatting('id_ID', null),
  ]);
  ```
- Daftarkan `BlocProvider.value(value: getIt<LocaleCubit>())` di `MultiBlocProvider`.
- Bungkus `MaterialApp.router` dengan `BlocBuilder<LocaleCubit, LocaleState>`
  (atau `context.select`) dan pasang:
  ```dart
  locale: Locale(localeState.language.code),
  supportedLocales: const [Locale('en'), Locale('id')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  localeResolutionCallback: (deviceLocale, supportedLocales) {
    return const Locale('en');
  },
  ```

> Karena `locale` di-pass secara eksplisit dari `LocaleCubit` (yang default-nya
> `AppLanguage.en`), aplikasi akan **selalu dibuka dalam Bahasa Inggris** bagi
> pengguna baru — tidak tergantung bahasa OS perangkat — sampai pengguna secara
> sadar menggantinya ke Bahasa Indonesia.

---

### 4.4 Networking & Pesan Error API

1. **`LanguageInterceptor` (`lib/core/network/language_interceptor.dart`)**
   Mengikuti pola `TimezoneInterceptor`, interceptor ini membaca
   `getIt<LocaleCubit>().state.language.code` dan menyisipkan header:
   ```text
   Accept-Language: en   # atau id
   ```
   pada setiap request Dio agar backend dapat menyesuaikan konten dinamis atau
   push notification di masa depan.

2. **Lokalisasi `api_error_messages.dart`**
   Refactor fungsi pemetaan error di `lib/core/network/api_error_messages.dart`
   agar menerima parameter `AppLanguage` (default `AppLanguage.en`) atau membaca
   locale aktif dari `LocaleCubit`. Setiap error code dari `docs/api-contract.md`
   memiliki kamus lengkap untuk `en` dan `id`, termasuk fallback per HTTP status
   code dan pesan error jaringan umum.

3. **Sinkronisasi Backend (Opsional — Fase Lanjutan)**
   Jika backend kelak mengirim push notification terjadwal (pengingat Khatam,
   undangan Khatam Bareng, milestone) dalam bahasa pilihan user, kontrak
   `GET /settings` dan `PATCH /settings` dapat diperluas dengan field
   `language: "en" | "id"`. Selama kontrak backend belum menambahkan field ini,
   preferensi bahasa dikelola sepenuhnya secara lokal + dikirim lewat header
   `Accept-Language`.

---

### 4.5 Batasan Ruang Lingkup: Bahasa UI vs Konten Al-Qur'an

Agar tidak terjadi kebingungan antara bahasa antarmuka dengan konten ibadah:

| Aspek | Mengikuti Bahasa UI (`en`/`id`)? | Catatan |
| --- | --- | --- |
| Teks UI, tombol, menu, dialog, onboarding | **Ya** | Sumber dari `AppLocalizations` (`.arb`). |
| Format tanggal, bulan, hari, angka | **Ya** | Menggunakan `Intl` dengan `en_US` / `id_ID`. |
| Pesan error validasi & API | **Ya** | Dari `AppLocalizations` dan `api_error_messages.dart`. |
| Notifikasi lokal (adzan, habit reminder) | **Ya** | Dijadwalkan ulang saat bahasa diganti. |
| Teks Arab Mushaf & font Arab | **Tidak** | Tetap teks Al-Qur'an asli. |
| Terjemahan ayat Al-Qur'an & Tafsir | **Independen** | Tetap diatur di preferensi baca Al-Qur'an (user boleh memakai UI English sambil membaca terjemahan Bahasa Indonesia, atau sebaliknya). |
| Nama Surah | **Transliterasi standar** | Tetap `Al-Fatihah`, `Al-Baqarah`, dst. (arti nama surah mengikuti bahasa UI bila ditampilkan). |

---

### 4.6 Desain UI & UX Pemilih Bahasa

Mengikuti `docs/design-system.md` (palet putih–hitam–hijau, label sentence-case,
ikon outline Lucide, tanpa warna baru):

1. **Lokasi Utama — `SettingsPage`**
   - Ditempatkan pada grup preferensi tampilan/umum, tepat di bawah baris **Tema / Theme**.
   - Ikon: `LucideIcons.languages`.
   - Label baris: `Language` (EN) / `Bahasa` (ID), menampilkan nilai aktif
     (`English` atau `Bahasa Indonesia`).
   - Interaksi picker mengikuti pola adaptif yang sudah dipakai `_showThemePicker`
     di `lib/features/settings/presentation/pages/settings_page.dart`:
     - **iOS**: `CupertinoActionSheet` dengan checkmark di opsi aktif.
     - **Android**: modal bottom sheet (`QfBottomSheet` / bottom sheet datar
       sesuai design system) dengan indikator pilihan aktif menggunakan warna
       `accent #16A34A`.
   - **Tampilkan pilihan dalam *endonym* (bahasa aslinya)**:
     - `English`
     - `Bahasa Indonesia`
     Sehingga pengguna yang salah memilih bahasa tetap bisa langsung mengenali
     bahasanya sendiri untuk kembali.

2. **Lokasi Sekunder (Opsional) — Onboarding / Login**
   - Tombol ringkas (chip/text button dengan ikon `LucideIcons.languages` + label
     `EN` / `ID`) di pojok kanan atas layar Onboarding dan Login, supaya pengguna
     Indonesia dapat langsung beralih ke Bahasa Indonesia sejak pertama kali
     membuka aplikasi.

---

### 4.7 Panduan Istilah (Glossary) EN ↔ ID

Menjaga konsistensi copywriting di seluruh fitur dan menghindari terjemahan
kaku:

| Konsep | English (Default) | Bahasa Indonesia |
| --- | --- | --- |
| Rencana Khatam | Khatam Plan | Rencana Khatam |
| Khatam Bareng | Group Khatam | Khatam Bareng |
| Mode Jeda | Pause Mode | Mode Jeda |
| Mode Fokus | Focus Mode | Mode Fokus |
| Jadwal hari ini | Today's schedule | Jadwal hari ini |
| Selesai / Terlewat | Completed / Missed | Selesai / Terlewat |
| Target harian | Daily target | Target harian |
| Rentetan hari | Streak | Streak |
| Pengaturan | Settings | Pengaturan |
| Waktu Sholat | Prayer Times | Waktu Sholat |
| Arah Kiblat | Qibla Direction | Arah Kiblat |
| Hafalan / Murajaah | Memorization (Hifz) / Review (Murajaah) | Hafalan / Murajaah |
| Istilah tetap | Juz, Surah, Ayah, Khatam, Adhan, Zikir, Zakat, Tafsir | Juz, Surah, Ayat, Khatam, Adzan, Zikir, Zakat, Tafsir |

---

## 5. Roadmap Pengerjaan

Implementasi dipecah menjadi **6 fase (Phase 0 – Phase 5)** agar perubahan
tetap atomic, aman di-review per PR, dan tidak mengganggu stabilitas fitur yang
sedang berjalan.

### Phase 0 — Fondasi & Infrastruktur i18n
**Target:** Mesin lokalisasi berjalan, default English aktif, dan unit test fondasi lulus.

- [ ] Tambahkan `flutter_localizations: sdk: flutter` dan `generate: true` di `pubspec.yaml`.
- [ ] Buat `l10n.yaml` di root proyek dengan `template-arb-file: app_en.arb`.
- [ ] Buat file awal `lib/l10n/app_en.arb` dan `lib/l10n/app_id.arb` (berisi key `common*` dan metadata dasar).
- [ ] Jalankan `flutter gen-l10n` dan pastikan `.gitignore` / aturan repo konsisten terhadap output `lib/l10n/generated/`.
- [ ] Buat `AppLanguage` (`lib/core/localization/app_language.dart`).
- [ ] Buat `LocaleCubit` & `LocaleState` (`@lazySingleton`) terhubung ke `QurafyPreferenceStore` (default `AppLanguage.en`).
- [ ] Jalankan `dart run build_runner build --delete-conflicting-outputs` untuk registrasi DI.
- [ ] Perbarui `lib/main.dart`:
  - `initializeDateFormatting('en_US', null)` dan `initializeDateFormatting('id_ID', null)`.
  - Daftarkan `LocaleCubit` di `MultiBlocProvider`.
  - Pasang `locale`, `supportedLocales`, `localizationsDelegates`, dan `localeResolutionCallback` di `MaterialApp.router`.
- [ ] Tambahkan getter `context.l10n` di `lib/core/extensions/context_extension.dart`.
- [ ] Buat helper `lib/core/localization/date_format_helper.dart`.
- [ ] Buat unit test `test/core/localization/locale_cubit_test.dart` (verifikasi default `en`, persistensi ke `QurafyPreferenceStore`, switching `en` ↔ `id`, dan fallback nilai korup ke `en`).

**Definition of Done Phase 0:** Aplikasi dapat build & run dengan `AppLocalizations` aktif, default locale adalah `en`, dan `flutter test test/core/localization/` lulus.

---

### Phase 1 — Pemilih Bahasa & Core Layer
**Target:** Pengguna sudah bisa mengganti bahasa dari Settings secara real-time, dan seluruh komponen shared (`core/`) sudah dwibahasa.

- [ ] Tambahkan baris menu **Language / Bahasa** pada `lib/features/settings/presentation/pages/settings_page.dart` beserta adaptive picker (`CupertinoActionSheet` iOS & modal bottom sheet Android).
- [ ] (Opsional) Tambahkan tombol quick-switch `EN / ID` di layar Onboarding & Auth.
- [ ] Tambahkan `LanguageInterceptor` di `lib/core/network/language_interceptor.dart` dan daftarkan di `DioClient`.
- [ ] Refactor `lib/core/network/api_error_messages.dart` agar mendukung `en` dan `id` untuk seluruh error code dari `docs/api-contract.md`.
- [ ] Migrasi string hardcoded pada `lib/core/widgets/` (dialog konfirmasi, loading dialog, tombol umum, empty/error state widget).
- [ ] Buat unit test untuk `api_error_messages.dart` (uji kedua bahasa) dan `LanguageInterceptor` (uji header `Accept-Language`).

**Definition of Done Phase 1:** Pergantian bahasa di `SettingsPage` langsung memperbarui UI secara real-time, tetap bertahan setelah restart app, tidak ter-reset saat logout, dan header `Accept-Language` terkirim pada request API.

---

### Phase 2 — Migrasi Alur Utama (P0 — Core User Journey)
**Target:** Seluruh alur inti MVP & pintu masuk aplikasi 100% tersedia dalam English dan Bahasa Indonesia.

Modul yang dimigrasi (urutan prioritas):
- [ ] `splash` (4 file)
- [ ] `onboarding` (15 file)
- [ ] `auth` (17 file)
- [ ] `home` & `dashboard` (24 file)
- [ ] `settings` (25 file — termasuk `reader_preferences_page.dart`, `bookmarks_page.dart`)
- [ ] `khatam` (137 file — buat rencana, jadwal harian, progres, smart recovery, mode jeda, arsip khatam)
- [ ] `quran`, `read`, `surah` (73 file — navigasi surah/juz, kontrol reader, label mode baca)

**Definition of Done Phase 2:** Pengguna baru dapat menyelesaikan seluruh alur Onboarding → Login → Home → Buat/Baca Khatam Plan → Reader → Settings sepenuhnya dalam Bahasa Inggris maupun Bahasa Indonesia tanpa ada teks yang tercampur.

---

### Phase 3 — Migrasi Fitur Ibadah & Pendukung (P1)
**Target:** Fitur harian ibadah, audio, dan legal terlokalisasi penuh.

Modul yang dimigrasi:
- [ ] `prayer_time` (29 file — jadwal sholat, pengaturan adzan, countdown)
- [ ] `qibla` (14 file — kalibrasi kompas, instruksi arah)
- [ ] `zikir` (7 file) & `zakat` (12 file)
- [ ] `tafsir` (16 file) & `saved_verses` (22 file)
- [ ] `reminders` (31 file) & `notification` (55 file)
- [ ] `media_player` (36 file — kontrol murottal, reciter picker, channel audio)
- [ ] `legal` (1 file — syarat ketentuan & kebijakan privasi sesuai bahasa bila tersedia)

**Definition of Done Phase 3:** Seluruh layar ibadah & pendukung bebas string hardcoded, termasuk format jam/tanggal sholat.

---

### Phase 4 — Migrasi Fitur Pro, Analitik & Sosial (P2)
**Target:** Seluruh fitur lanjutan dan monetisasi terlokalisasi penuh.

Modul yang dimigrasi:
- [ ] `khatam_group` (145 file — grup, undangan, leaderboard, progres anggota, regenerasi)
- [ ] `analytics` (53 file — grafik, label metrik, periode)
- [ ] `habit_tracker` (46 file)
- [ ] `hifz` (23 file — hafalan & murajaah)
- [ ] `journey` (16 file — kalender & riwayat)
- [ ] `focus_lock` (19 file — shield, izin OS, pesan gagal kunci aplikasi)
- [ ] `milestone` (21 file — katalog 43 lencana & layar pencapaian)
- [ ] `share_card` (92 file — template teks kartu bagikan)
- [ ] `weekly_recap` (14 file)
- [ ] `subscription` (25 file — paywall, perbandingan paket, entitlement banner)

**Definition of Done Phase 4:** 30/30 folder fitur di `lib/features/` telah menggunakan `AppLocalizations`.

---

### Phase 5 — Notifikasi Lokal, QA, Uji Layout & Guardrails
**Target:** Kualitas produksi terjamin di kedua bahasa dan aman dari regresi di pengembangan berikutnya.

- [ ] Hubungkan perubahan bahasa di `LocaleCubit` dengan penjadwalan ulang notifikasi lokal (`AdhanBloc` / `HabitReminderScheduler` / `ReminderNotificationPresenter`).
- [ ] Ganti semua `DateFormat(..., 'id_ID')` tersisa dengan `DateFormatHelper` berbasis locale aktif.
- [ ] Cek `l10n_untranslated.json` harus **kosong (0 key terlewat)** antara `app_en.arb` dan `app_id.arb`.
- [ ] Audit visual di layar kecil (mis. lebar 360dp / iPhone SE) untuk kedua bahasa guna memastikan tidak ada `RenderFlex overflow` atau teks terpotong pada tombol, tab, chip, dan kartu.
- [ ] Tambahkan widget test switching bahasa pada layar utama (`SettingsPage`, `HomePage`, `Khatam`).
- [ ] (Opsional) Tambahkan pengecekan di CI agar PR gagal jika `flutter gen-l10n` menghasilkan entry di `l10n_untranslated.json`.
- [ ] Jalankan `dart format lib test`, `flutter analyze`, dan `flutter test` hingga seluruhnya hijau.

---

## 6. Strategi Pengujian & Mitigasi Risiko

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Key baru ditambahkan di `app_en.arb` lupa diterjemahkan ke `app_id.arb` | Teks campur Inggris–Indonesia saat mode ID | Aktifkan `untranslated-messages-file: l10n_untranslated.json` dan periksa sebelum merge. |
| Teks Bahasa Indonesia / Inggris terlalu panjang di tombol atau kartu | UI overflow atau terpotong | Gunakan `maxLines` + `TextOverflow.ellipsis` / `Flexible`, dan uji visual di layar sempit (360dp) untuk kedua bahasa. |
| Format tanggal masih hardcoded `'id_ID'` | Nama hari/bulan Indonesia muncul di mode English | Grep rutin `DateFormat(` dan `'id_ID'` di seluruh `lib/`, wajibkan penggunaan `DateFormatHelper`. |
| Bahasa ter-reset ke default saat logout | Pengalaman pengguna Indonesia terganggu | Simpan state bahasa di `LocaleCubit` + `QurafyPreferenceStore`, terpisah dari `SettingsBloc` yang di-reset saat logout. |
| Notifikasi terjadwal memakai bahasa lama | User yang baru ganti ke EN masih menerima notif ID | Panggil ulang penjadwalan notifikasi lokal setiap kali `LocaleCubit.setLanguage` dieksekusi. |
| Skala migrasi besar (30 fitur) memicu konflik merge | PR raksasa sulit direview | Pecah pengerjaan per fase dan per fitur (1–2 fitur per PR) sesuai roadmap di §5. |

---

## 7. Pertanyaan Terbuka (Sebelum Mulai Implementasi)

Beberapa hal yang perlu dikonfirmasi sebelum eksekusi Phase 1–5:

1. **Sinkronisasi backend (`PATCH /settings`)**: Apakah backend perlu menyimpan
   field `language` (`en` / `id`) untuk kebutuhan push notification server dari
   sekarang, atau cukup lokal + header `Accept-Language` dulu pada rilis pertama?
2. **Akses ganti bahasa sebelum login**: Apakah tombol pilih bahasa juga perlu
   ditampilkan di layar **Onboarding / Login**, atau cukup di **Settings** saja?
3. **Default terjemahan ayat Al-Qur'an**: Saat pengguna baru memilih bahasa UI
   English (default), apakah terjemahan ayat Al-Qur'an di reader ikut default ke
   terjemahan Inggris, atau tetap independen mengikuti setting reader backend?
