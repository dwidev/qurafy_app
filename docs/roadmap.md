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
Phase 4: Khatam Feature (Plan, Daily Schedule, Complete, Regenerate) [COMPLETED]
   │
Phase 5: User Settings Feature (Theme, Font, Reader Mode)
   │
Phase 6: Code Generation, Testing & Quality Assurance
   │
Phase 7: Native Platform Flavors Setup (Android & iOS UAT / PROD + Firebase per Flavor) [COMPLETED]
   │
Phase 8: Subscription & Qurafy Pro — Entitlement, Gate Engine, IAP (dari docs/subscription-feature.md)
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
  - [x] Shimmer Skeleton Loading: `QfShimmer`, `QfSurahTileSkeleton`, `QfVerseCardSkeleton`.

### Phase 4: Khatam Plan Tracker Feature (`/api/v1/tracker/khatam`) [COMPLETED]
- **Domain Layer (`features/khatam/domain/`):**
  - [x] Entities: `KhatamPlan`, `KhatamSchedule`, `KhatamOverview`, `ReadingPosition`
  - [x] Repository Contract: `KhatamRepository` (Return `Future<T>`)
  - [x] UseCases:
    - `GetActiveKhatamPlanUseCase`
    - `GetTodayScheduleUseCase`
    - `CreateKhatamPlanUseCase` (Validasi hard boundary & 1 active plan)
    - `CompleteScheduleUseCase`
    - `RegeneratePlanUseCase`
    - `CancelPlanUseCase`
  - [x] Unit Testing: `test/features/khatam/domain/khatam_business_rules_test.dart` (Semua tes lulus).
- **Data Layer (`features/khatam/data/`):**
  - [x] Models: `KhatamPlanModel`, `KhatamScheduleModel`, `KhatamOverviewModel`, `ReadingPositionModel`.
  - [x] DataSources: `KhatamRemoteDataSourceImpl` (@lazySingleton).
  - [x] Repository Impl: `KhatamRepositoryImpl` (@LazySingleton(as: KhatamRepository)).
- **Presentation Layer (`features/khatam/presentation/`):**
  - [x] BLoCs: `KhatamPlanBloc`, `TodayScheduleBloc`.
  - [x] Screens: `khatam_plan_page.dart` & `home_page.dart` terhubung ke stream BLoC aktif.
  - [x] Bottom Sheets: `create_plan_sheet.dart`, `regenerate_confirm_sheet.dart`.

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
- [x] DI graph registration via `build_runner`.
- [x] Unit test domain logic: `test/features/khatam/domain/khatam_business_rules_test.dart`.
- [x] Lint & Format check: `dart format .` & `flutter analyze`.

> **Catatan 2026-09-28:** butir BLoC stream tests dihapus dari daftar ini atas permintaan user — dikerjakan belakangan, bukan bagian dari penyelesaian fase ini.

### Phase 7: Native Platform Flavors Setup (Android & iOS) [COMPLETED]
- [x] Android Flavors: `uat` dan `prod` di `android/app/build.gradle.kts`.
- [x] iOS Schemes & Build Configurations: `Debug-uat`, `Release-uat`, `Debug-prod`, `Release-prod`.
- [x] Pemisahan `google-services.json` dan `GoogleService-Info.plist` per environment flavor.

### Phase 8: Subscription & Qurafy Pro (sumber: `docs/subscription-feature.md`)

#### Phase 8.1: Fondasi Entitlement & Client-Side Gate Engine
- **Domain Layer (`features/subscription/domain/`):**
  - [ ] Entities: `Entitlement` (`tier`, `status`, `expiresAt`, `cancelAtPeriodEnd`, `features`), `hasFeature(key)` / `isPro`
  - [ ] Repository Contract: `SubscriptionRepository` (`getEntitlements()`, `refresh()`)
  - [ ] UseCase: `GetEntitlementsUseCase` (override `processCall`, return `Future<T>`)
- **Data Layer (`features/subscription/data/`):**
  - [ ] Models: `EntitlementsModel` (+ `SubscriptionTier` / `SubscriptionStatus` enum, `freeDefault` fallback, parsing field `data.*`, `expiresAt`, `cancelAtPeriodEnd`, `features`)
  - [ ] Constants: `FeatureKeys` di `core/constants/feature_keys.dart` (`analytics_history`, `archive_export`, `archive_share`, `reminder_weekend`, `reminder_behind`, `reminder_custom_send_hour`, `unlimited_pause`, `group_khatam_host`, `weekly_recap`, `background_audio`, `share_card_styles`, `pro_badge`, `priority_feature_review`) — tanpa `unlimited_recovery` (Smart Recovery gratis untuk semua, `api-contract.md` §3.6/§9.1.1)
  - [ ] DataSource: `SubscriptionRemoteDataSource` (`GET /api/v1/me/entitlements`) — pure HTTP I/O, tanpa cache/stream
  - [ ] Repository Impl: `SubscriptionRepositoryImpl` (@LazySingleton(as: SubscriptionRepository))
- **Presentation Layer (`features/subscription/presentation/`):**
  - [ ] Global `EntitlementCubit/Bloc` di root app — refresh saat: login/token refresh sukses, app resume dari background, restore/checkout selesai
  - [ ] UI reusable: `ProBadge`, `ProGateModal` / `PaywallBottomSheet` (tanpa copy ancaman kehilangan data — MR-21), `ProFeatureWrapper` (gembok jika `hasFeature(key)` false)
- **Core:**
  - [ ] Dio error interceptor tangkap 422 Pro sentinels (`ANALYTICS_PRO_REQUIRED`, `ARCHIVE_EXPORT_PRO_REQUIRED`, `ARCHIVE_SHARE_PRO_REQUIRED`, `REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED`, `WEEKLY_RECAP_PRO_REQUIRED`, `GROUP_KHATAM_HOST_PRO_REQUIRED`) → picu `PaywallBottomSheet` kontekstual, tanpa crash/error teknis mentah

#### Phase 8.2: Penyesuaian Fitur Eksisting (Server-Gated Enhancements)
- [x] **Smart Recovery** (`POST /plans/:id/regenerate`): kirim field `operation` (`smart_recovery` vs `target_change`); **gratis tanpa kuota untuk semua paket** — tidak ada gating Free/Pro (`api-contract.md` §3.6). `smartRecoveryCount`/`lastSmartRecoveryAt` hanya telemetri. Mode Jeda Free = 5 hari/jeda, 2x/rencana, total 10 hari (§3.13)
- [x] **Mode Jeda** (`/plans/:id/pause`): kuota Free 5 hari/jeda, 2x/rencana, total pergeseran 10 hari; Pro tanpa kuota produk
- [ ] **Arsip Khatam**: list & detail tetap Free; tombol Ekspor CSV (`GET /plans/archive/export`) berikon Pro → `ProGateModal` + tangani `422 ARCHIVE_EXPORT_PRO_REQUIRED`; Share Summary (`GET /plans/:id/archive/share`) hanya jika `hasFeature(archiveShare)`
- [ ] **Pengingat** (`/reminders`): `sendHourIsCustom` → Free pakai jam default server, ubah jam picu paywall Pro; kunci toggle `weekend` & `behind` untuk Free via `availableInTier`/`requiresPro`; `quietHours` tetap Free & Pro
- [ ] **Analytics retrospektif** (`GET /api/v1/analytics`): dashboard home/active plan tetap Free; tab riwayat Free tampilkan _Paywall Placeholder View_ (bukan layar kosong/error 422)

#### Phase 8.3: Fitur Baru — Analytics Tahunan & Rekap Mingguan (Pro)
- [ ] **Yearly Analytics** (`GET /api/v1/analytics/yearly?year=YYYY` + header `X-Timezone` IANA): year picker tanpa tahun depan; parse `totals` + array `months` tepat 12 elemen; `isAvailable == false` → kartu abu-abu upcoming, metrik `null` bukan 0/missed
- [ ] **Weekly Recap banner** (`GET /api/v1/recaps/weekly?weekStart=Senin`): fetch Senin pagi waktu lokal jika `hasFeature(weeklyRecap)`; render status harian (`completed`/`paused`/`missed`/`today`/`upcoming`); `isEmpty` → banner ramah; simpan `weekStart` dilihat di SharedPreferences agar tidak spam

#### Phase 8.4: Integrasi Store & Pembelian (IAP)
- [ ] Tambah dependency IAP (di luar tech-stack saat ini — perlu konfirmasi §8 AGENTS.md): Google Play Billing + StoreKit (atau RevenueCat)
- [ ] Layar Paywall / katalog 3 paket (Tahunan best value + trial 7 hari, Bulanan, Lifetime founder) — 1 screen = 1 file + `GoRoute`
- [ ] Alur beli: IAP native → receipt/webhook ke backend → `entitlementCubit.refresh()` → `GET /me/entitlements` → akses Pro seketika
- [ ] Tombol Restore Purchases di paywall + pengaturan akun → `restorePurchases()` lalu refresh entitlements
- [ ] Garis merah MR: mushaf/audio/qari tidak dipaywall; downgrade tidak hapus catatan & tidak paksa resume pause; recap mingguan tanpa leaderboard/pembanding

### Phase 9: Quran Cache Manager (in-memory, TTL 1 jam) — sumber: `docs/quran-cache-manager.md`

Cache in-memory seluruh response API Quran (`/api/v1/quran`) selama 1 jam per
sesi app. Referensi desain & konvensi key ada di `docs/quran-cache-manager.md`.

- **Service (`core/services/`):**
  - [x] `QuranCacheManager` (`@lazySingleton`) — `get<T>(key)`, `put<T>(key, value)`, `clear()`, TTL 1 jam, murni Dart.
- **Base repository (`features/quran/data/repositories/`):**
  - [x] `QuranRepositoryBase` — `implements QuranRepository`, inject `QuranRemoteDataSource` + `QuranCacheManager`, helper `cached<T>(key, fetch)`.
  - [x] `QuranRepositoryImpl` → `extends QuranRepositoryBase`, bungkus tiap method read-only dengan `cached(...)` + key sesuai konvensi (`quran:verse:chapter:{ch}:page:{page}:recitation:{rec}`, dst).
  - [x] `getChapters()` pertahankan fallback offline lokal; cache **hanya** hasil remote sukses.
- **Pembersihan cache BLoC:**
  - [x] `MushafPageCubit` — hapus peta `_cache` lokal; `getCachedPage` kini membaca cache repository lewat `GetCachedMushafPageUseCase`.
  - [x] `QfMushafShell` — render halaman dari cache sinkron (`getCachedPage`), `playAyah` baca cache halaman aktif.
- **Quality:**
  - [ ] Unit test `QuranCacheManager` (ditunda atas permintaan user).
  - [x] `dart format lib test` → `flutter analyze` (nol warning).
- **Tidak diubah:** domain, usecases, datasource, route.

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

