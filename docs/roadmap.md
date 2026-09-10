# Qurafy — Clean Architecture & BLoC Implementation Roadmap

Roadmap implementasi modular bertahap (Clean Architecture + BLoC + Injectable DI + Multi-Environment + BaseUseCase Error Handling + Firebase Auth + Crashlytics & Alice Monitoring + API Integration + Native Flavors) mengacu pada `docs/api-contract.md`, `docs/prd-mvp.md`, `docs/flutter-tech-stack.md`, dan `docs/design-system.md`.

---

## 1. Roadmap Overview

```
Phase 0: Setup & Dependencies (BLoC, Injectable, Dio, Fpdart) [COMPLETED]
   │
Phase 1: Core Foundation & Multi-Env (Network, Error, Storage, DI, Base UseCase) [COMPLETED]
   │
Phase 1.1: Centralized BaseUseCase Error Handling (`processCall` Template Pattern) [COMPLETED]
   │
Phase 1.2: Crashlytics & Alice HTTP Inspector Monitoring [COMPLETED]
   │
Phase 2: Auth Feature — API Contract & BLoC Skeleton [COMPLETED]
   │
Phase 2.1: Firebase SDK & Native Google Sign-In Integration [COMPLETED]
   │
Phase 3: Quran Content Feature (Surah, Juz, Verses Proxy) [COMPLETED]
   │
Phase 4: Khatam Feature (Plan, Daily Schedule, Complete, Regenerate)
   │
Phase 5: User Settings Feature (Theme, Font, Reader Mode)
   │
Phase 6: Code Generation, Testing & Quality Assurance
   │
Phase 7: Native Platform Flavors Setup (Android & iOS UAT / PROD + Firebase per Flavor) [COMPLETED]
```

---

## 2. Phased Breakdown

### Phase 0: Dependencies & Environment Setup [COMPLETED]
- [x] Update `pubspec.yaml` dengan dependensi inti (BLoC, Injectable, Dio, Fpdart, Storage).
- [x] `flutter pub get` berhasil resolve 95+ packages.
- [x] `analysis_options.yaml` & formatting check.

### Phase 1: Core Foundation & Multi-Environment [COMPLETED]
Membangun infrastruktur bersama di `lib/core/`:
- [x] **Environment Config:** `core/constants/api_endpoints.dart` & `core/constants/app_env.dart` (Compile-time injection).
- [x] **Error Handling:** `core/error/failures.dart` dan `core/error/exceptions.dart`.
- [x] **Base UseCase:** `core/usecase/usecase.dart` (`abstract class UseCase<T, Params>`).
- [x] **Secure Storage:** `core/storage/secure_storage_service.dart` (Token storage).
- [x] **Network Client:** `core/network/dio_client.dart` + interceptors.
- [x] **Dependency Injection (Injectable):** `core/di/register_module.dart`, `core/di/injection.dart`.
- [x] **Bootstrap:** Inisialisasi async di `lib/main.dart` dengan Firebase initialization.

### Phase 1.1: Centralized BaseUseCase Error Handling (`processCall`) [COMPLETED]
- [x] `lib/core/usecase/usecase.dart`: Template method `call(Params params)` mengeksekusi `processCall(params)` di dalam blok `try ... catch` dengan global exception mapping.
- [x] `AuthRepository` & `AuthRepositoryImpl`: Return tipe murni `Future<T>` tanpa boilerplate `Either` manual.
- [x] Auth UseCases: Meng-override `@protected Future<T> processCall(Params params)`.

### Phase 1.2: Crashlytics & Alice HTTP Inspector Monitoring [COMPLETED]
- [x] Pasang `firebase_crashlytics`, `alice`, `alice_dio`.
- [x] `lib/main.dart`: Pasang listener fatal error `FlutterError.onError` dan `PlatformDispatcher.instance.onError`.
- [x] `lib/core/usecase/usecase.dart`: Catat non-fatal error ke Firebase Crashlytics & Alice secara terpusat.
- [x] `lib/core/monitoring/alice_service.dart`: Inisialisasi kondisional Alice khusus UAT & Dev (`!isProd`).
- [x] `lib/core/network/dio_client.dart`: Attach Alice Dio Interceptor di urutan pertama.
- [x] `lib/core/router/app_router.dart`: Pasang Alice `navigatorKey` ke `GoRouter`.

### Phase 2: Authentication Feature — Contract & BLoC [COMPLETED]
- [x] Entity: `User`, `AuthToken`
- [x] Models: `UserModel`, `AuthTokenModel`
- [x] Remote & Local DataSources
- [x] `AuthBloc` & `LoginPage`

### Phase 2.1: Firebase SDK & Native Google Sign-In Integration [COMPLETED]
- [x] `firebase_core`, `firebase_auth`, `google_sign_in` terpasang.
- [x] `FirebaseAuthRemoteDataSource` implementasi perolehan `idToken`.
- [x] Integrasi transparan di `AuthRepositoryImpl.signInWithGoogle()`.
- [x] Loading modal `QfLoadingDialog` dengan animasi huruf Iqra.

### Phase 3: Quran Content Feature (`/api/v1/quran`) [COMPLETED]
- **Domain Layer (`features/quran/domain/`):**
  - [x] Entities: `Surah`, `Verse`, `Juz`
  - [x] Repository Contract: `QuranRepository` (Return `Future<T>`)
  - [x] UseCases: `GetChaptersUseCase`, `GetChapterVersesUseCase`, `GetJuzVersesUseCase`, `GetScheduleVersesUseCase`, `GetJuzListUseCase` (Override `processCall`)
- **Data Layer (`features/quran/data/`):**
  - [x] Models: `SurahModel`, `VerseModel`, `JuzModel` (JSON serialization & HTML cleaning).
  - [x] DataSources: `QuranRemoteDataSourceImpl` (`DioClient` proxy).
  - [x] Repository Impl: `QuranRepositoryImpl` (dengan fallback offline data).
- **Presentation Layer (`features/quran/presentation/`):**
  - [x] BLoCs: `SurahListBloc`, `ReaderBloc`.
  - [x] Screens: `SurahPage` & `ReaderPage` terhubung penuh ke BLoC stream.
  - [x] DI: Ter-registrasi di `injection.config.dart`.

### Phase 4: Khatam Plan Tracker Feature (`/api/v1/tracker/khatam`)
- **Domain Layer (`features/khatam/domain/`):**
  - Entities: `KhatamPlan`, `KhatamSchedule`, `KhatamOverview`, `ReadingPosition`
  - Repository Contract: `KhatamRepository` (Return `Future<T>`)
  - UseCases:
    - `GetActiveKhatamPlanUseCase`
    - `GetTodayScheduleUseCase`
    - `CreateKhatamPlanUseCase`
    - `CompleteTodayScheduleUseCase`
    - `RegeneratePlanUseCase`
    - `CancelPlanUseCase`
- **Data Layer (`features/khatam/data/`):**
  - Models: `KhatamPlanModel`, `KhatamScheduleModel`, `KhatamOverviewModel`, `ReadingPositionModel`.
  - DataSources: `KhatamRemoteDataSource` (@lazySingleton).
  - Repository Impl: `KhatamRepositoryImpl` (@LazySingleton(as: KhatamRepository)).
- **Presentation Layer (`features/khatam/presentation/`):**
  - BLoCs: `KhatamBloc` (@injectable), `TodayScheduleBloc` (@injectable), `PlanActionBloc` (@injectable).
  - Screens:
    - `khatam_plan_page.dart` (Route: `/khatam`)
    - `create_plan_page.dart` (Route: `/khatam/create`)
    - `plan_detail_page.dart` (Route: `/khatam/detail/:id`)
  - Widgets: `today_schedule_card.dart`, `plan_timeline_list.dart`, `consistency_heatmap.dart`, `regenerate_confirm_sheet.dart`.

### Phase 5: User Settings Feature (`/api/v1/settings`)
- **Domain Layer (`features/settings/domain/`):**
  - Entity: `UserSettings`
  - Repository Contract: `SettingsRepository`
  - UseCases: `GetSettingsUseCase`, `UpdateSettingsUseCase`
- **Data Layer (`features/settings/data/`):**
  - Models: `UserSettingsModel`.
  - DataSources: `SettingsRemoteDataSource` + `SettingsLocalDataSource`.
  - Repository Impl: `SettingsRepositoryImpl`.
- **Presentation Layer (`features/settings/presentation/`):**
  - BLoC: `SettingsBloc` (@injectable).
  - Screen: `settings_page.dart` (Route: `/settings`).

### Phase 6: Code Generation, Testing & Quality Assurance
- [ ] Run `dart run build_runner build --delete-conflicting-outputs` untuk generate DI graph.
- [ ] Unit test domain logic: `test/features/khatam/domain/khatam_business_rules_test.dart`.
- [ ] BLoC stream tests via `bloc_test`: `test/features/khatam/presentation/khatam_bloc_test.dart`.
- [ ] Repository implementation unit tests dengan `mocktail`.
- [ ] Lint & Format check: `dart format .` & `flutter analyze`.

### Phase 7: Native Platform Flavors Setup (Android & iOS) [COMPLETED]
- [x] Android Flavors: `uat` dan `prod` di `android/app/build.gradle.kts`.
- [x] iOS Schemes & Build Configurations: `Debug-uat`, `Release-uat`, `Debug-prod`, `Release-prod`.
- [x] Pemisahan `google-services.json` dan `GoogleService-Info.plist` per environment flavor.

---

## 3. Checklist Aturan & Batasan Arsitektur
- [x] Native flavors folder & config setup (Android & iOS).
- [x] Crashlytics fatal/non-fatal error capture & Alice HTTP Inspector (UAT/Dev only).
- [x] Centralized error handling via `BaseUseCase.processCall()`.
- [x] Multi-environment configuration (UAT & PROD).
- [x] Domain layer murni Dart (tanpa import Flutter, Dio, atau Firebase SDK).
- [x] 1 Screen = 1 File di bawah `features/<feature>/presentation/pages/`.
- [x] Semua Screen terdaftar di `core/router/app_router.dart` menggunakan `go_router`.
- [x] State management konsisten menggunakan `BLoC` (Event -> State).
- [x] Dependency injection otomatis dengan `injectable` & `get_it`.
- [x] Widget primitive global ber-prefix `Qf*` di `core/widgets/`.
- [x] Tidak ada cross-feature widget import.

