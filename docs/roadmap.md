# Qurafy — Clean Architecture & BLoC Implementation Roadmap

Roadmap implementasi modular bertahap (Clean Architecture + BLoC + Injectable DI + Multi-Environment + API Integration + Native Flavors) mengacu pada `docs/api-contract.md`, `docs/prd-mvp.md`, `docs/flutter-tech-stack.md`, dan `docs/design-system.md`.

---

## 1. Roadmap Overview

```
Phase 0: Setup & Dependencies (BLoC, Injectable, Dio, Fpdart) [COMPLETED]
   │
Phase 1: Core Foundation & Multi-Env (Network, Error, Storage, DI Injectable, Base UseCase) [COMPLETED]
   │
Phase 2: Auth Feature (Google Sign-In, Token Lifecycle, Auth Guard)
   │
Phase 3: Quran Content Feature (Surah, Juz, Verses Proxy)
   │
Phase 4: Khatam Feature (Plan, Daily Schedule, Complete, Regenerate)
   │
Phase 5: User Settings Feature (Theme, Font, Reader Mode)
   │
Phase 6: Code Generation, Testing & Quality Assurance
   │
Phase 7: Native Platform Flavors Setup (Android & iOS UAT / PROD)
```

---

## 2. Phased Breakdown

### Phase 0: Dependencies & Environment Setup [COMPLETED]
- [x] Update `pubspec.yaml` dengan dependensi inti (BLoC, Injectable, Dio, Fpdart, Storage).
- [x] `flutter pub get` berhasil resolve 95+ packages.
- [x] `analysis_options.yaml` & formatting check.

### Phase 1: Core Foundation & Multi-Environment [COMPLETED]
Membangun infrastruktur bersama di `lib/core/`:
- [x] **Environment Config:** `core/constants/api_endpoints.dart` (UAT: `https://api.uat.qurafy.my.id`, PROD: TBD via `--dart-define=ENV=...`).
- [x] **Error Handling:** `core/error/failures.dart` dan `core/error/exceptions.dart`.
- [x] **Base UseCase:** `core/usecase/usecase.dart` (`abstract class UseCase<T, Params>`).
- [x] **Secure Storage:** `core/storage/secure_storage_service.dart` (Token storage).
- [x] **Network Client:**
  - `core/network/dio_client.dart`
  - `core/network/auth_interceptor.dart` (Client Auth Headers + Bearer Token injection + Auto-Refresh logic).
  - `core/network/error_interceptor.dart` (Mapping HTTP status ke `ServerException`).
- [x] **Dependency Injection (Injectable):**
  - `core/di/register_module.dart` (Module provider untuk Dio, Storage, SharedPreferences).
  - `core/di/injection.dart` (`@InjectableInit`).
  - Generate `injection.config.dart` via `build_runner`.
- [x] **Bootstrap:** Inisialisasi async di `lib/main.dart`.

### Phase 2: Authentication Feature (`/api/v1/auth`)
- **Domain Layer (`features/auth/domain/`):**
  - Entity: `User`, `AuthToken`
  - Repository Contract: `AuthRepository`
  - UseCases: `GoogleSignInUseCase` (@injectable), `LogoutUseCase` (@injectable), `GetAuthStatusUseCase` (@injectable)
- **Data Layer (`features/auth/data/`):**
  - Models: `UserModel`, `AuthTokenModel`.
  - DataSources: `AuthRemoteDataSource` (@lazySingleton), `AuthLocalDataSource` (@lazySingleton).
  - Repository Impl: `AuthRepositoryImpl` (@LazySingleton(as: AuthRepository)).
- **Presentation Layer (`features/auth/presentation/`):**
  - BLoC: `AuthBloc` (@injectable).
  - Screen: `features/auth/presentation/pages/login_page.dart`.
  - Registered route: `/login` di `core/router/app_router.dart` dengan redirect guard.

### Phase 3: Quran Content Feature (`/api/v1/quran`)
- **Domain Layer (`features/quran/domain/`):**
  - Entities: `Surah`, `Verse`, `Juz`, `ReadingPosition`
  - Repository Contract: `QuranRepository`
  - UseCases: `GetSurahsUseCase`, `GetChapterVersesUseCase`, `GetJuzVersesUseCase`, `GetScheduleVersesUseCase`
- **Data Layer (`features/quran/data/`):**
  - Models: `SurahModel`, `VerseModel`, `JuzModel`.
  - DataSources: `QuranRemoteDataSource` (@lazySingleton).
  - Repository Impl: `QuranRepositoryImpl` (@LazySingleton(as: QuranRepository)).
- **Presentation Layer (`features/quran/presentation/`):**
  - BLoCs: `QuranListBloc` (@injectable), `QuranReaderBloc` (@injectable).
  - Screens: `surah_list_page.dart`, `reader_page.dart`.
  - Routes: `/surah`, `/reader`.

### Phase 4: Khatam Plan Tracker Feature (`/api/v1/tracker/khatam`)
- **Domain Layer (`features/khatam/domain/`):**
  - Entities: `KhatamPlan`, `KhatamSchedule`, `KhatamOverview`, `ReadingPosition`
  - Repository Contract: `KhatamRepository`
  - UseCases:
    - `GetActiveKhatamPlanUseCase` (@injectable)
    - `GetTodayScheduleUseCase` (@injectable)
    - `CreateKhatamPlanUseCase` (@injectable)
    - `CompleteTodayScheduleUseCase` (@injectable)
    - `RegeneratePlanUseCase` (@injectable)
    - `CancelPlanUseCase` (@injectable)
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
  - UseCases: `GetSettingsUseCase` (@injectable), `UpdateSettingsUseCase` (@injectable)
- **Data Layer (`features/settings/data/`):**
  - Models: `UserSettingsModel`.
  - DataSources: `SettingsRemoteDataSource` (@lazySingleton) + `SettingsLocalDataSource` (@lazySingleton).
  - Repository Impl: `SettingsRepositoryImpl` (@LazySingleton(as: SettingsRepository)).
- **Presentation Layer (`features/settings/presentation/`):**
  - BLoC: `SettingsBloc` (@injectable).
  - Screen: `settings_page.dart` (Route: `/settings`).

### Phase 6: Code Generation, Testing & Quality Assurance
- [ ] Run `dart run build_runner build --delete-conflicting-outputs` untuk generate DI graph.
- [ ] Unit test domain logic: `test/features/khatam/domain/khatam_business_rules_test.dart`.
- [ ] BLoC stream tests via `bloc_test`: `test/features/khatam/presentation/khatam_bloc_test.dart`.
- [ ] Repository implementation unit tests dengan `mocktail`.
- [ ] Lint & Format check: `dart format .` & `flutter analyze`.

### Phase 7: Native Platform Flavors Setup (Android & iOS)
Konfigurasi environment native tingkat OS untuk pemisahan environment UAT dan PROD:
- **Android Flavors (`android/app/build.gradle`):**
  - [ ] Tambahkan `flavorDimensions "default"` dan konfigurasi product flavors:
    - `uat`: `applicationIdSuffix ".uat"`, `resValue "string", "app_name", "Qurafy UAT"`
    - `prod`: `resValue "string", "app_name", "Qurafy"`
  - [ ] Setup folder `android/app/src/uat/` dan `android/app/src/prod/` untuk asset/icon terpisah dan file `google-services.json`.
- **iOS Schemes & Configurations (Xcode):**
  - [ ] Konfigurasi Build Configurations: `Debug-uat`, `Release-uat`, `Debug-prod`, `Release-prod`.
  - [ ] Konfigurasi Xcode Schemes: `uat` dan `prod`.
  - [ ] Pemisahan Bundle Identifier: `com.qurafy.app.uat` (UAT) vs `com.qurafy.app` (PROD).
  - [ ] Run Script Build Phase untuk copy file `GoogleService-Info.plist` sesuai `${CONFIGURATION}` aktif.
- **Build & Run Script Reference:**
  - `flutter run --flavor uat -t lib/main.dart --dart-define=ENV=uat`
  - `flutter run --flavor prod -t lib/main.dart --dart-define=ENV=prod`
  - `flutter build appbundle --flavor prod --dart-define=ENV=prod`
  - `flutter build ipa --flavor prod --dart-define=ENV=prod`

---

## 3. Checklist Aturan & Batasan Arsitektur
- [x] Multi-environment configuration (UAT & PROD).
- [x] Domain layer murni Dart (tanpa import Flutter, Dio, atau HTTP).
- [x] 1 Screen = 1 File di bawah `features/<feature>/presentation/pages/`.
- [x] Semua Screen terdaftar di `core/router/app_router.dart` menggunakan `go_router`.
- [x] State management konsisten menggunakan `BLoC` (Event -> State).
- [x] Dependency injection otomatis dengan `injectable` & `get_it`.
- [x] Widget primitive global ber-prefix `Qf*` di `core/widgets/`.
- [x] Tidak ada cross-feature widget import.

