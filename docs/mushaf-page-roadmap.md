# Roadmap Implementasi: Quran Mushaf Page (Madani 15 Baris)

Dokumen ini merinci tahapan implementasi integrasi data dan UI reader mushaf Al-Qur'an 15 baris per halaman standar Madinah berdasarkan spesifikasi API Contract di `docs/api-contract.md` (§2.10: `GET /api/v1/quran/pages/{page}`).

---

## 1. Ringkasan Fitur & Kontrak API

- **Endpoint:** `GET /api/v1/quran/pages/{page}`
- **Rentang Halaman:** 1 s.d. 604
- **Karakteristik Respon:**
  - `pageNumber`, `totalPages` (604), `juzNumber`
  - `surahsOnPage[]`: Daftar surah pada halaman tersebut (id, nama latin, nama arab, nama terjemahan, startVerse, endVerse)
  - `lines[]`: Tepat 15 baris per halaman normal
  - `words[]`: Array kata per baris yang memuat:
    - `text`: Teks Arab per kata dari `text_imlaei` (sinkron dengan `quran.verses.words[].textImlaei`). Digunakan sebagai teks utama yang dirender.
    - `charType`: `"word"` atau `"end"` (penanda akhir ayat).
    - `ayahNumber`: Nomor ayat numerik (hanya ada bila `charType == "end"`).
    - `positionInLine`: Nomor urut kata dalam satu baris (1..n berurutan).
    - `positionInVerse`: Urutan kata dalam ayat (1..n).
    - `codeV1`: Glyph kode QCF V1 opsional (diabaikan, fokus penuh pada `text`).

---

## 2. Tahapan Implementasi (Phased Tasks)

### Fase 1: API Endpoint & Remote Data Source
- [ ] Daftarkan path endpoint di `lib/core/constants/api_endpoints.dart`:
  ```dart
  static String quranMushafPage(int page) => '/api/v1/quran/pages/$page';
  ```
- [ ] Tambahkan method pada `QuranRemoteDataSource` (`lib/features/quran/data/datasources/quran_remote_data_source.dart`):
  ```dart
  Future<MushafPageModel> getMushafPage(int page);
  ```
- [ ] Implementasikan panggilan HTTP via `DioClient` dengan penanganan error `MUSHAF_PAGE_NOT_FOUND` dan `INVALID_REQUEST`.

---

### Fase 2: Data Models, Mappers, & Entities (Clean Architecture)
- [ ] Buat Pure Dart Entities di `lib/features/quran/domain/entities/mushaf/`:
  - `mushaf_page.dart`
  - `mushaf_line.dart`
  - `mushaf_word.dart`
  - `surah_on_page.dart`
- [ ] Buat DTO Models di `lib/features/quran/data/models/mushaf/`:
  - `mushaf_page_model.dart`
  - `mushaf_line_model.dart`
  - `mushaf_word_model.dart`
  - `surah_on_page_model.dart`
- [ ] Tambahkan fungsi pemetaan `toDomain()` dari Model ke Entity.
- [ ] Tambahkan method di abstract `QuranRepository` & implementasinya di `QuranRepositoryImpl`:
  ```dart
  Future<Either<Failure, MushafPage>> getMushafPage(int page);
  ```

---

### Fase 3: Domain Use Case & Boundary Validation
- [ ] Buat `@injectable class GetMushafPageUseCase` di `lib/features/quran/domain/usecases/`:
  - Validasi parameter halaman: `page >= 1 && page <= 604` (kembalikan `ValidationFailure` jika di luar rentang).
  - Panggil `_repository.getMushafPage(page)`.

---

### Fase 4: State Management (BLoC / Cubit) & In-Memory Preload
- [ ] Buat `MushafPageCubit` (atau `MushafPageBloc`) di `lib/features/quran/presentation/bloc/mushaf/`:
  - State:
    - `MushafPageInitial`
    - `MushafPageLoading`
    - `MushafPageLoaded`: Menyimpan data halaman aktif serta map buffer in-memory (`Map<int, MushafPage> _pagesCache`).
    - `MushafPageError(Failure failure)`
  - Fitur Preload:
    - Saat halaman $P$ aktif, auto fetch halaman $P-1$ dan $P+1$ di background untuk memastikan navigasi swipe instan tanpa delay loading.

---

### Fase 5: Integrasi UI Presentation (`QfMushafView`)
- [ ] Sambungkan `QfMushafView` ke `MushafPageCubit` menggunakan `BlocBuilder` / `BlocConsumer`.
- [ ] Hapus ketergantungan pada file dummy asset `assets/quran/dummy-page-3.json`.
- [ ] Sinkronkan `PageView.builder` (mode `reverse: true` RTL) dengan nomor halaman aktif di Cubit.
- [ ] Render baris teks langsung menggunakan `word.text` (`text_imlaei`) dengan font Naskh yang rapi (`Scheherazade New` / `Noto Naskh Arabic`).
- [ ] Tampilkan penanda akhir ayat (`_ModernAyahBadge`) dan roset angka ayat sesuai data `words`.

---

### Fase 6: Testing, Code Quality & Verifikasi
- [ ] Unit Test Model: Deserialisasi JSON respons endpoint §2.10.
- [ ] Unit Test UseCase: `GetMushafPageUseCase` (kondisi sukses, gagal network, dan batas luar 1–604).
- [ ] Unit Test Cubit: `MushafPageCubit` (siklus load, caching, dan preloading halaman tetangga).
- [ ] Jalankan code formatting & static analysis:
  ```bash
  dart format lib test
  flutter analyze
  flutter test test/features/quran/
  ```

---

## 3. Checklist Aturan Proyek (AGENTS.md)
- [ ] Arsitektur Bersih: Domain layer tidak mengimpor Flutter / Dio.
- [ ] Injeksi Ketergantungan: Gunakan Injectable (`@injectable`, `@lazySingleton`) dan jalankan `build_runner`.
- [ ] TextStyle Type Safety: Pastikan seluruh `fontSize` bernilai `double` eksplisit dengan desimal (mis. `14.0`).
- [ ] Komentar Kode: Tidak ada inline comment di dalam tubuh fungsi/metode.
- [ ] Warna & Desain: Patuhi `docs/design-system.md` (paper, ink, accent, border halus).
