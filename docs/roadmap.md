# Qurafy — Clean Architecture & BLoC Implementation Roadmap

Roadmap implementasi modular bertahap (Clean Architecture + BLoC + Injectable DI + API Integration) mengacu pada `docs/api-contract.md`, `docs/prd-mvp.md`, `docs/flutter-tech-stack.md`, dan `docs/design-system.md`.

---

## 1. Roadmap Overview

```
Phase 0: Setup & Dependencies (BLoC, Injectable, Dio, Fpdart)
   │
Phase 1: Core Foundation (Network, Error, Storage, DI Injectable, Base UseCase)
   │
Phase 2: Auth Feature (Google Sign-In, Token Lifecycle, Auth Guard)
   │
Phase 3: Quran Content Feature (Surah, Juz, Verses Proxy)
   │
Phase 4: Khatam Feature (Plan, Daily Schedule, Complete, Regenerate)
   │
Phase 5: User Settings Feature (Theme, Font, Reader Mode)
   │
Phase 6: Integration, Testing & Code Generation
```

---

## 2. Phased Breakdown

### Phase 0: Dependencies & Environment Setup
- [ ] Update `pubspec.yaml` dengan dependensi inti:
  - **Dependencies:**
    - `flutter_bloc: ^8.1.3`
    - `bloc: ^8.1.2`
    - `equatable: ^2.0.5`
    - `injectable: ^2.4.1`
    - `get_it: ^7.6.0`
    - `dio: ^5.4.0`
    - `fpdart: ^1.1.0`
    - `flutter_secure_storage: ^9.0.0`
    - `shared_preferences: ^2.2.2`
  - **Dev Dependencies:**
    - `injectable_generator: ^2.6.1`
    - `build_runner: ^2.4.8`
    - `bloc_test: ^9.1.5`
    - `mocktail: ^1.0.3`
- [ ] Verifikasi `analysis_options.yaml` dan format rules.

### Phase 1: Core Foundation Layer
Membangun infrastruktur bersama di `lib/core/`:
- [ ] **Error Handling:** `core/error/failures.dart` dan `core/error/exceptions.dart`.
- [ ] **Base UseCase:** `core/usecase/usecase.dart` (`abstract class UseCase<Type, Params>`).
- [ ] **Secure Storage:** `core/storage/secure_storage_service.dart` (Token storage).
- [ ] **Network Client:**
  - `core/network/api_client.dart` / `dio_client.dart`
  - `core/network/auth_interceptor.dart` (Client Auth Headers + Bearer Token injection + Auto-Refresh logic).
  - `core/network/error_interceptor.dart` (Mapping HTTP status ke `ServerException`).
- [ ] **Dependency Injection (Injectable):**
  - `core/di/register_module.dart` (Module provider untuk Dio, Storage, SharedPreferences).
  - `core/di/injection.dart` (`@InjectableInit`).
  - Generate `injection.config.dart` via `build_runner`.
- [ ] **Router Guard:** `core/router/app_router.dart` (Redirect logic berbasis status auth).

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
  - Registered route: `/login`.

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

---

## 3. Checklist Aturan & Batasan Arsitektur
- [x] Domain layer murni Dart (tanpa import Flutter, Dio, atau HTTP).
- [x] 1 Screen = 1 File di bawah `features/<feature>/presentation/pages/`.
- [x] Semua Screen terdaftar di `core/router/app_router.dart` menggunakan `go_router`.
- [x] State management konsisten menggunakan `BLoC` (Event -> State).
- [x] Dependency injection otomatis dengan `injectable` & `get_it`.
- [x] Widget primitive global ber-prefix `Qf*` di `core/widgets/`.
- [x] Tidak ada cross-feature widget import.

