import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/haid/domain/haid_preview_store.dart';

import '../fake_haid_periods_api.dart';

void main() {
  final store = HaidPreviewStore.instance;
  late FakeHaidPeriodsApi api;

  setUp(() {
    store.resetForTest();
    api = FakeHaidPeriodsApi();
    store.apiOverride = api;
  });

  tearDown(store.resetForTest);

  group('HaidPreviewStore gender gating', () {
    test('default mati sampai fitur diaktifkan', () async {
      expect(store.haidEnabled, isFalse);
      expect(store.isActive, isFalse);

      await store.startToday();

      expect(store.isActive, isFalse);
      expect(store.isPromptDue, isFalse);
      expect(api.periods, isEmpty);
    });

    test(
      'aktif hanya setelah haidEnabled true dan API mengonfirmasi',
      () async {
        store.setHaidEnabled(true);
        await store.startToday();

        expect(store.isActive, isTrue);
        expect(api.periods, hasLength(1));
        expect(store.shouldShowQuranNotice, isTrue);
      },
    );
  });

  group('HaidPreviewStore API state', () {
    test(
      'refresh memetakan prediksi dan rata-rata dari summary server',
      () async {
        store.setHaidEnabled(true);
        api.seedCompleted(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
        api.seedCompleted(DateTime(2026, 12, 1), DateTime(2026, 12, 5));
        api.summary = {
          'averageCycleDays': 30,
          'averagePeriodDays': 5,
          'predictedStartFrom': '2026-12-31',
          'predictedStartTo': '2027-01-04',
        };

        await store.refresh();

        expect(store.errorMessage, isNull);
        expect(store.averageCycleDays, 30);
        expect(store.averagePeriodDays, 5);
        expect(store.predictedNextStart, DateTime(2026, 12, 31));
        expect(store.history, hasLength(2));
      },
    );

    test('tanpa summary tidak menghitung prediksi lokal', () async {
      store.setHaidEnabled(true);
      api.seedCompleted(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
      api.seedCompleted(DateTime(2026, 12, 1), DateTime(2026, 12, 5));

      await store.refresh();

      expect(store.predictedNextStart, isNull);
      expect(store.isPromptDue, isFalse);
    });

    test(
      'kegagalan API menampilkan error dan tidak memakai data lokal',
      () async {
        store.setHaidEnabled(true);
        api.fail = true;

        await store.refresh();

        expect(store.errorMessage, isNotNull);
        expect(store.history, isEmpty);
        expect(store.isActive, isFalse);

        await store.startToday();

        expect(store.isActive, isFalse);
        expect(store.errorMessage, isNotNull);
        expect(api.periods, isEmpty);
      },
    );

    test('selesai haid menutup periode lewat API lalu muat ulang', () async {
      store.setHaidEnabled(true);
      await store.startToday();
      final active = api.periods.single;
      expect(active['endedOn'], isNull);

      await store.endToday();

      expect(store.isActive, isFalse);
      expect(store.history, hasLength(1));
      expect(api.periods.single['endedOn'], isNotNull);
    });
  });

  group('HaidPreviewStore Quran notice', () {
    test('tampil sekali per siklus dan bisa dimatikan', () async {
      store.setHaidEnabled(true);
      await store.startToday();

      expect(store.shouldShowQuranNotice, isTrue);
      store.markQuranNoticeShown();
      expect(store.shouldShowQuranNotice, isFalse);

      store.setQuranNoticeEnabled(false);
      expect(store.shouldShowQuranNotice, isFalse);
    });

    test('tidak tampil saat tracker mati', () async {
      store.setHaidEnabled(true);
      await store.startToday();
      store.setHaidEnabled(false);

      expect(store.shouldShowQuranNotice, isFalse);
    });
  });
}
