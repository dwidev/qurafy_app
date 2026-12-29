import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_pause.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_summary.dart';
import 'package:qurafy_app/features/haid/presentation/services/haid_notification_center.dart';
import 'package:qurafy_app/features/haid/domain/usecases/end_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/create_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/delete_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/get_haid_periods_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/get_haid_summary_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/update_haid_period_use_case.dart';
import 'package:qurafy_app/features/haid/domain/usecases/activate_haid_tracker_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/get_settings_use_case.dart';
import 'package:qurafy_app/features/settings/domain/usecases/update_settings_use_case.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_cubit.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_state.dart';

import '../fake_haid_repository.dart';

class _MockHaidNotificationCenter extends Mock
    implements HaidNotificationCenter {}

void main() {
  late FakeHaidRepository repository;
  late _MockHaidNotificationCenter notificationCenter;
  late HaidCubit cubit;

  setUp(() {
    repository = FakeHaidRepository();
    notificationCenter = _MockHaidNotificationCenter();
    when(() => notificationCenter.endedEarly(language: any(named: 'language')))
        .thenAnswer((_) async {});
    cubit = HaidCubit(
      GetHaidPeriodsUseCase(repository),
      GetHaidSummaryUseCase(repository),
      CreateHaidPeriodUseCase(repository),
      UpdateHaidPeriodUseCase(repository),
      DeleteHaidPeriodUseCase(repository),
      ActivateHaidTrackerUseCase(
        GetSettingsUseCase(FakeHaidSettingsRepository()),
        UpdateSettingsUseCase(FakeHaidSettingsRepository()),
        CreateHaidPeriodUseCase(repository),
      ),
      EndHaidPeriodUseCase(repository),
      notificationCenter,
    );
  });

  tearDown(() => cubit.close());

  group('HaidCubit load', () {
    test('default mati dan startToday tidak memanggil API', () async {
      final started = await cubit.startToday();

      expect(started, isFalse);
      expect(cubit.state.enabled, isFalse);
      expect(cubit.state.isActive, isFalse);
      expect(repository.events, isEmpty);
    });

    test('load tidak memanggil API saat tracker belum aktif', () async {
      await cubit.load();
      expect(repository.events, isEmpty);
    });

    test('memetakan periode dan prediksi dari summary server', () async {
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);
      repository.seedCompleted(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
      repository.seedCompleted(DateTime(2026, 12, 1), DateTime(2026, 12, 5));
      repository.summary = HaidSummary(
        completedPeriods: 2,
        averageCycleDays: 30,
        averagePeriodDays: 5,
        predictedStartFrom: DateTime(2026, 12, 31),
        predictedStartTo: DateTime(2027, 1, 4),
      );

      await cubit.load();

      expect(cubit.state.status, HaidStatus.ready);
      expect(cubit.state.errorMessage, isNull);
      expect(cubit.state.averageCycleDays, 30);
      expect(cubit.state.averagePeriodDays, 5);
      expect(cubit.state.predictedNextStart, DateTime(2026, 12, 31));
      expect(cubit.state.history, hasLength(2));
      expect(repository.events, ['getPeriods', 'getSummary']);
    });

    test(
      'kegagalan API menghasilkan error tanpa data lokal lalu retry',
      () async {
        cubit.applySettings(enabled: true, quranNoticeEnabled: true);
        repository.fail = true;

        await cubit.load();

        expect(cubit.state.status, HaidStatus.failure);
        expect(cubit.state.errorMessage, isNotNull);
        expect(cubit.state.periods, isEmpty);

        final started = await cubit.startToday();
        expect(started, isFalse);
        expect(cubit.state.isActive, isFalse);
        expect(cubit.state.errorMessage, isNotNull);

        repository.fail = false;
        repository.seedCompleted(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
        await cubit.retry();

        expect(cubit.state.status, HaidStatus.ready);
        expect(cubit.state.errorMessage, isNull);
        expect(cubit.state.history, hasLength(1));
      },
    );
  });

  group('HaidCubit mutations', () {
    test('startToday membuat periode lewat API lalu memuat ulang', () async {
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);

      final started = await cubit.startToday();

      expect(started, isTrue);
      expect(cubit.state.isActive, isTrue);
      expect(cubit.state.shouldShowQuranNotice, isTrue);
      expect(repository.events, ['create', 'getPeriods', 'getSummary']);
      expect(repository.periods.single.endedOn, isNull);
    });

    test('endHaid menutup periode lewat API, memuat ulang, dan memberi notifikasi saat lebih cepat dari H', () async {
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);
      await cubit.startToday();
      repository.events.clear();

      final ended = await cubit.endHaid(
        HaidPlanAdjustment.shift,
        language: 'id',
      );

      expect(ended, isTrue);
      expect(cubit.state.isActive, isFalse);
      expect(cubit.state.history, hasLength(1));
      expect(cubit.state.history.single.days, 1);
      expect(repository.events, ['end', 'getPeriods', 'getSummary']);
      expect(repository.periods.single.endedOn, isNotNull);
      expect(repository.lastPlanAdjustment, HaidPlanAdjustment.shift);
      expect(repository.lastResumeOn, HaidResumeOn.tomorrow);
      verify(() => notificationCenter.endedEarly(language: 'id')).called(1);
    });

    test('endHaid meneruskan pilihan tetap target awal', () async {
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);
      await cubit.startToday();

      await cubit.endHaid(
        HaidPlanAdjustment.keep,
        resumeOn: HaidResumeOn.today,
        language: 'id',
      );

      expect(repository.lastPlanAdjustment, HaidPlanAdjustment.keep);
      expect(repository.lastResumeOn, HaidResumeOn.today);
      verify(() => notificationCenter.endedEarly(language: 'id')).called(1);
    });

    test(
      'endHaid tidak menampilkan notifikasi bila tidak lebih cepat dari H',
      () async {
        repository.seedActive(
          DateTime.now().subtract(const Duration(days: 10)),
        );
        cubit.applySettings(
          enabled: true,
          quranNoticeEnabled: true,
          periodLengthDays: 6,
        );
        await cubit.load();

        await cubit.endHaid(HaidPlanAdjustment.keep, language: 'id');

        verifyNever(
          () => notificationCenter.endedEarly(language: any(named: 'language')),
        );
      },
    );

    test('updateCycle dan deleteCycle memanggil API lalu reload', () async {
      repository.seedCompleted(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);
      await cubit.load();
      final cycle = cubit.state.history.single;
      repository.events.clear();

      final updated = await cubit.updateCycle(
        cycle,
        start: DateTime(2026, 11, 2),
        end: DateTime(2026, 11, 6),
      );

      expect(updated, isTrue);
      expect(repository.events, ['update', 'getPeriods', 'getSummary']);
      expect(cubit.state.history.single.startedOn, DateTime(2026, 11, 2));
      expect(cubit.state.history.single.endedOn, DateTime(2026, 11, 6));

      repository.events.clear();
      final deleted = await cubit.deleteCycle(cubit.state.history.single);

      expect(deleted, isTrue);
      expect(repository.events, ['delete', 'getPeriods', 'getSummary']);
      expect(cubit.state.history, isEmpty);
    });

    test('mutasi gagal tidak mengubah data dan menyimpan error', () async {
      repository.seedCompleted(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);
      await cubit.load();
      final before = cubit.state.periods;
      repository.fail = true;

      final deleted = await cubit.deleteCycle(cubit.state.history.single);

      expect(deleted, isFalse);
      expect(cubit.state.status, HaidStatus.failure);
      expect(cubit.state.errorMessage, isNotNull);
      expect(cubit.state.periods, before);
    });
  });

  group('HaidCubit flags dan notice', () {
    test(
      'notice tetap aktif selama haid berjalan dan bisa dimatikan',
      () async {
        cubit.applySettings(enabled: true, quranNoticeEnabled: true);
        await cubit.startToday();

        expect(cubit.state.shouldShowQuranNotice, isTrue);

        cubit.setQuranNoticeEnabled(false);
        expect(cubit.state.shouldShowQuranNotice, isFalse);

        cubit.setQuranNoticeEnabled(true);
        expect(cubit.state.shouldShowQuranNotice, isTrue);
      },
    );

    test('notice tidak tampil saat tracker mati', () async {
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);
      await cubit.startToday();

      cubit.applySettings(enabled: false, quranNoticeEnabled: true);

      expect(cubit.state.shouldShowQuranNotice, isFalse);
    });

    test(
      'prompt muncul saat prediksi tiba dan hilang setelah dijawab',
      () async {
        final today = DateTime.now();
        repository.summary = HaidSummary(
          predictedStartFrom: DateTime(today.year, today.month, today.day),
        );
        cubit.applySettings(enabled: true, quranNoticeEnabled: true);
        await cubit.load();

        expect(cubit.state.isPromptDue, isTrue);
        cubit.dismissPrompt();
        expect(cubit.state.isPromptDue, isFalse);
      },
    );

    test('configureFromOnboarding membuat periode selesai di API', () async {
      final lastStart = DateTime.now().subtract(const Duration(days: 14));

      final saved = await cubit.configureFromOnboarding(
        periodDays: 6,
        cycleDays: 28,
        lastStart: lastStart,
      );

      expect(saved, isTrue);
      expect(repository.periods, hasLength(1));
      expect(repository.periods.single.endedOn, isNotNull);
      expect(cubit.state.enabled, isTrue);
      expect(cubit.state.periodLengthDays, 6);
    });

    test('reset mengabaikan respons load yang masih berjalan', () async {
      repository.seedCompleted(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
      cubit.applySettings(enabled: true, quranNoticeEnabled: true);
      repository.getPeriodsGate = Completer<void>();
      final loading = cubit.load();

      cubit.reset();
      repository.getPeriodsGate!.complete();
      await loading;

      expect(cubit.state.status, HaidStatus.initial);
      expect(cubit.state.periods, isEmpty);
    });

    test('reset mengosongkan seluruh state saat logout', () async {
      cubit.applySettings(enabled: true, quranNoticeEnabled: false);
      await cubit.startToday();

      cubit.reset();

      expect(cubit.state.status, HaidStatus.initial);
      expect(cubit.state.enabled, isFalse);
      expect(cubit.state.periods, isEmpty);
      expect(cubit.state.quranNoticeEnabled, isTrue);
    });
  });
}
