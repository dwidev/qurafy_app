# Analytics Feature Implementation Roadmap (Flutter Client)

**Referensi wire contract:** `docs/api-contract.md` §8. **Policy tier:** `docs/qurafy-subscription-strategy.md` §2. **Target backend:** `docs/backend-subscription-next-features-spec.md` §§5.3, 8.  
**Status:** historical analytics Pro dan yearly calendar analytics adalah target; backend entitlement/yearly response belum diverifikasi. Active-plan progress tetap Free.  
**Target File UI:** `lib/features/analytics/presentation/pages/analytics_page.dart`  
**Arsitektur:** Clean Architecture per-feature (`features/analytics/`) · BLoC + Injectable DI

---

## 1. File Structure Checklist

```
lib/features/analytics/
  ├── domain/
  │   ├── entities/
  │   │   ├── analytics_data.dart            # Root aggregate entity
  │   │   ├── analytics_summary.dart         # Total all-time & streak
  │   │   ├── analytics_speed_insight.dart   # Kecepatan baca & prime time
  │   │   ├── analytics_comparison.dart      # Perbandingan mingguan & bulanan
  │   │   ├── daily_stat_item.dart           # Rollup metrik harian
  │   │   ├── recent_session_item.dart       # Log sesi baca terakhir
  │   │   └── completed_plan_item.dart       # Riwayat khatam plan selesai
  │   ├── repositories/
  │   │   └── analytics_repository.dart      # Abstract contract
  │   └── usecases/
  │       └── get_analytics_usecase.dart     # Either<Failure, AnalyticsData>
  ├── data/
  │   ├── datasources/
  │   │   └── analytics_remote_datasource.dart # HTTP client (Dio)
  │   ├── models/
  │   │   ├── analytics_response_model.dart  # JSON mapper sesuai api-contract.md
  │   │   ├── analytics_summary_model.dart
  │   │   ├── analytics_speed_insight_model.dart
  │   │   ├── analytics_comparison_model.dart
  │   │   ├── daily_stat_model.dart
  │   │   ├── recent_session_model.dart
  │   │   └── completed_plan_model.dart
  │   └── repositories/
  │       └── analytics_repository_impl.dart # Impl with error handler
  └── presentation/
      ├── bloc/
      │   ├── analytics_bloc.dart            # @injectable Bloc
      │   ├── analytics_event.dart           # LoadAnalyticsEvent, RefreshAnalyticsEvent
      │   └── analytics_state.dart           # Initial, Loading, Success, Failure
      ├── pages/
      │   └── analytics_page.dart            # Wire BLoC to Weekly, Monthly, All-Time views
      └── widgets/                           # Update existing widgets to consume domain entities
```

---

## 2. Phase-by-Phase Roadmap

### Phase 1: Domain Layer (Pure Dart)
- [ ] Buat entitas domain dengan `Equatable`:
  - `AnalyticsSummary`
  - `AnalyticsSpeedInsight` & `TimeDistribution`
  - `AnalyticsComparison` & `PeriodComparisonMetric`
  - `DailyStatItem`
  - `RecentSessionItem` & `VersePosition`
  - `CompletedPlanItem`
  - `AnalyticsData` (Entity aggregate utama)
- [ ] Buat interface `AnalyticsRepository` di `domain/repositories/analytics_repository.dart`.
- [ ] Buat `GetAnalyticsUseCase` (`@injectable`) dengan parameter optional `days` dan `recentLimit`.

---

### Phase 2: Data Layer & API Integration
- [ ] Buat Model DTO (`fromJson`) di `data/models/` sesuai payload `docs/api-contract.md` §6.1.
- [ ] Buat `AnalyticsRemoteDataSource` (`@lazySingleton`) memanggil `GET /api/v1/analytics`.
- [ ] Implementasikan `AnalyticsRepositoryImpl` (`@LazySingleton(as: AnalyticsRepository)`) dengan `fpdart` `Either<Failure, AnalyticsData>`.
- [ ] Jalankan `flutter pub run build_runner build --delete-conflicting-outputs` untuk registrasi DI GetIt.

---

### Phase 3: Presentation Layer (BLoC & State Management)
- [ ] Buat `AnalyticsBloc`, `AnalyticsEvent`, `AnalyticsState` di `presentation/bloc/`.
- [ ] Handle state `AnalyticsLoading`, `AnalyticsSuccess`, `AnalyticsFailure`.
- [ ] Sediakan getter / extension helpers pada entity untuk parsing UI:
  - Format durasi jam/menit (misal: `"4.3 Jam"`, `"+15%"`).
  - Mapper 7 hari terakhir ke `DailyReadingPoint` (Bar Chart).
  - Mapper `dailyStats` ke status tanggal kalender (`completed`, `today`, `missed`, `upcoming`).
  - Mapper `dailyStats` ke `MonthWeekStat` (Breakdown 4 minggu).
  - Mapper `comparison` ke `WeeklyMetricComparison`.

---

### Phase 4: UI Refactoring & Data Binding (`AnalyticsPage`)
- [ ] Refactor `AnalyticsPage` dari mock hardcoded data ke `BlocBuilder<AnalyticsBloc, AnalyticsState>`.
- [ ] Sediakan state `Loading` (shimmer/skeleton) dan `Failure` (error widget + retry button).
- [ ] Integrasikan pull-to-refresh (`RefreshIndicator`) untuk fetch data terbaru.
- [ ] Hubungkan komponen:
  - **Tab Minggu Ini**: `AnalyticsHeroCard`, `ReadingBarChart`, `WeeklyComparisonCard`, `ReadingSpeedInsightCard`, `ReadingHistoryTile`.
  - **Tab Bulan Ini**: `AnalyticsHeroCard`, `QurafyConsistencyCalendar`, `MonthlyBreakdownCard`, `ReadingSpeedInsightCard`.
  - **Tab Sepanjang Waktu**: `AnalyticsHeroCard`, `AllTimeKhatamJourneyCard`, `ReadingSpeedInsightCard`.

---

### Phase 5: Pro gating, yearly analytics, and verification
- [ ] Historical analytics hanya dimuat untuk Pro setelah server enforcement `ANALYTICS_PRO_REQUIRED` aktif; jangan hanya mengandalkan UI gate.
- [ ] Active-plan progress tetap dapat dimuat Free dari endpoint plan aktif/overview.
- [ ] Tambahkan yearly calendar endpoint/model pada kontrak sebelum membuat UI yearly: `year`, timezone, `periodStart/periodEnd`, 12 month buckets, dan `isAvailable`/nullable metrics untuk bulan mendatang.
- [ ] Pastikan error/entitlement loading state tidak menyamarkan error jaringan sebagai Free atau Pro.
- [ ] Jalankan `dart format lib test`.
- [ ] Jalankan unit test / mock repository test jika diperlukan.
- [ ] Pastikan tidak ada analyzer error / lint warning (`flutter analyze`).
