# Qurafy — API Contract Migration Roadmap (Strict CamelCase & Standard Response Envelope)

Dokumen ini menjadi acuan tunggal migrasi API client dan data model Qurafy App sesuai dengan standarisasi backend pada `docs/api-contract.md`.

---

## 1. Aturan Wajib (Non-Negotiable Serialization Rules)

1. **Strict CamelCase Parsing (No Loose Fallback Keys):**
   - Parsing `fromJson` pada model wajib langsung mengakses key `camelCase` persis sesuai API Contract.
   - **DILARANG** menggunakan fallback operator `??` ke snake_case atau legacy keys.
   - Contoh DILARANG: `json['verse_number'] ?? json['verseNumber']`
   - Contoh WAJIB: `json['verseNumber'] as int? ?? 1`
2. **Standard Response Structure Unwrapping:**
   - Format non-paginated: `{"code": "200", "message": "success", "data": <Object | Array>}`.
   - Format paginated: `{"code": "200", "message": "success", "data": [...], "pagination": {...}}`.
   - `RemoteDataSource` mengekstrak `response.data['data']` langsung sesuai tipenya tanpa asumsi key ganda.
3. **Pure Domain & Zero Leakage:**
   - Semua perataan struktur payload diselesaikan di lapisan Data (`models/` dan `datasources/`).
   - Domain layer (`entities/`, `usecases/`) tetap murni Dart dan bersih dari kontrak HTTP.

---

## 2. Status Migrasi Endpoint & Models

| Endpoint | Status BE | Model Terkait | Status Model Mobile | Catatan Kunci API |
| :--- | :--- | :--- | :--- | :--- |
| `GET /api/v1/quran/chapters` | Standard `data: [...]` | `SurahModel` | [MIGRATED] | `nameArabic`, `nameSimple`, `revelationPlace`, `versesCount`, `translatedName` |
| `GET /api/v1/quran/verses/by_chapter/:chapter` | Standard paginated | `VersePageModel`, `VerseModel` | [MIGRATED] | `data: [...]`, `pagination: {page, limit, totalItems, totalPages, hasNextPage}` |
| `GET /api/v1/quran/juz/:juz/verses` | Standard array | `VerseModel` | [MIGRATED] | `data: [...]` |
| `GET /api/v1/quran/schedule/:scheduleId/verses` | Standard object | `ScheduleVersesModel`, `NextVerseModel` | [MIGRATED] | `data: {scheduleId, totalVerses, verses: [...], nextVerse: {...}}` |
| `GET /api/v1/quran/recitations` | Standard array | `ReciterModel` | [MIGRATED] | `reciterName`, `style`, `translatedName`, `sampleAudioUrl` |
| `GET /api/v1/quran/recitations/:reciterId/by_chapter/:chapter` | Standard object | `ChapterAudioModel` | [MIGRATED] | `audioUrl`, `fileSize`, `format` |
| `GET /api/v1/quran/recitations/:reciterId/by_ayah/:verseKey` | Standard array | `VerseAudioFileModel` | [MIGRATED] | `verseKey`, `url`, `segments` |
| `GET /api/v1/tracker/khatam/active` | Standard object | `KhatamPlanModel`, `KhatamScheduleModel`, `KhatamProgressModel` | [MIGRATED] | `plan`, `currentSchedule`, `progress` |
| `GET /api/v1/tracker/khatam/today` | Standard object | `KhatamScheduleModel` | [MIGRATED] | `id`, `planId`, `dayNumber`, `scheduledDate`, `startPosition`, `endPosition` |
| `POST /api/v1/tracker/khatam` | Standard object | `KhatamPlanModel`, `KhatamScheduleModel` | [MIGRATED] | `data: {plan: {...}, schedules: [...]}` |
| `GET /api/v1/tracker/khatam/:planId/overview` | Standard object | `KhatamOverviewModel` | [MIGRATED] | `plan`, `progress`, `today`, `schedules`, `consistency` |
| `GET /api/v1/tracker/khatam/:planId/schedules` | Standard paginated | `KhatamScheduleModel` | [MIGRATED] | `data: [...]`, `pagination: {...}` |
| `POST /api/v1/tracker/khatam/schedule/:scheduleId/complete` | Standard object | `CompleteScheduleResultModel` | [MIGRATED] | `scheduleId`, `status`, `isPlanCompleted`, `progress` |
| `POST /api/v1/tracker/khatam/schedule/:scheduleId/sessions` | Standard object | `ReadingSessionModel` | [MIGRATED] | `id`, `scheduleId`, `sessionNumber`, `durationSeconds` |
| `GET /api/v1/tracker/khatam/schedule/:scheduleId/sessions` | Standard object | `ReadingSessionModel` | [MIGRATED] | `data: {sessions: [...]}` |
| `POST /api/v1/tracker/khatam/:planId/regenerate` | Standard object | `KhatamPlanModel` | [MIGRATED] | `data: {plan: {...}}` |
| `POST /api/v1/tracker/khatam/:planId/cancel` | Standard object | N/A | [MIGRATED] | `{"code":"200","message":"success"}` |
| `GET /api/v1/settings` | Standard object | `UserSettingsModel` | [MIGRATED] | `userId`, `theme`, `readerMode`, `arabicFontFamily`, `arabicFontSize`, `recitationId` |

---

## 3. Tahapan Eksekusi & Validasi

### Fase 1: Refactoring Data Models (Strict Mapping)
- [x] Refactor `SurahModel` (`nameArabic`, `nameSimple`, `revelationPlace`, `versesCount`).
- [x] Refactor `VerseModel`, `VerseAudioModel`, `TranslationItemModel`, `WordItemModel`.
- [x] Refactor `VersePageModel` (Pagination: `page`, `limit`, `totalItems`, `totalPages`, `hasNextPage`).
- [x] Refactor `ScheduleVersesModel` & `NextVerseModel`.
- [x] Refactor `ReciterModel` (`reciterName`, `sampleAudioUrl`).
- [x] Refactor `JuzModel` & `QuranMetadataModel`.
- [x] Refactor `UserSettingsModel` (`arabicFontSize`, `arabicFontFamily`, `recitationId`, `readerMode`).
- [x] Refactor `KhatamScheduleModel`, `KhatamOverviewModel`, `KhatamPlanModel`, `ReadingSessionModel`.

### Fase 2: Refactoring DataSources (Envelope Unwrapping)
- [x] Update `QuranRemoteDataSourceImpl`:
  - `getChapters()`: Parse `raw['data']` langsung sebagai `List<dynamic>`.
  - `getRecitations()`: Parse `raw['data']` langsung sebagai `List<dynamic>`.
  - `getChapterVerses()`: Parse `raw` dengan struktur `data` & `pagination`.
  - `getJuzVerses()`: Parse `raw['data']` langsung sebagai `List<dynamic>`.
  - `getScheduleVerses()`: Parse `raw['data']` sebagai `Map<String, dynamic>`.
- [x] Update `KhatamRemoteDataSourceImpl`:
  - `getPlanSchedules()`: Parse paginated `raw['data']` langsung sebagai list.
  - `getScheduleSessions()`: Parse session list dari response envelope.

### Fase 3: Testing & Quality Assurance
- [x] Update Unit Test Mock JSON: `test/features/quran/data/models/verse_page_model_test.dart`, `schedule_verses_model_test.dart`, `verse_audio_model_test.dart`.
- [x] Verifikasi Domain Business Rules: `flutter test test/features/khatam/domain/`.
- [x] Eksekusi Full Test Suite: `flutter test` (77 unit & widget tests lulus).
- [x] Linter & Formatting Check: `dart format .` & `flutter analyze`.
