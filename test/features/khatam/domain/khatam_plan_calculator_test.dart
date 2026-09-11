import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/domain/utils/khatam_plan_calculator.dart';

void main() {
  group('KhatamPlanCalculator', () {
    test('calculateSummary with Juz mode (Juz 1, 30 days)', () {
      final result = KhatamPlanCalculator.calculateSummary(
        startMode: KhatamStartMode.juz,
        totalDays: 30,
        selectedJuz: 1,
      );

      expect(result.remainingPages, 604);
      expect(result.remainingVerses, 6236);
      expect(result.pagesPerDay, closeTo(20.13, 0.05));
      expect(result.versesPerDay, 208);
      expect(result.description, contains('Juz 1 sampai 30'));
      expect(result.description, contains('30 hari'));
      expect(result.description, contains('20.1 halaman per hari'));
      expect(result.description, contains('208 ayat/hari'));
    });

    test('calculateSummary with SurahAyat mode (Al-Baqarah:142, 30 days)', () {
      final result = KhatamPlanCalculator.calculateSummary(
        startMode: KhatamStartMode.surahAyat,
        totalDays: 30,
        selectedSurah: 2,
        selectedVerse: 142,
      );

      // Surah 1 (7 verses) + Surah 2 (141 verses before) = 148 verses before
      expect(result.remainingVerses, 6236 - 148);
      expect(
        result.description,
        contains('QS. Al-Baqarah [2]:142 sampai akhir'),
      );
      expect(result.description, contains('30 hari'));
    });

    test('calculateSummary with Halaman mode (Page 10, 30 days)', () {
      final result = KhatamPlanCalculator.calculateSummary(
        startMode: KhatamStartMode.halaman,
        totalDays: 30,
        selectedPage: 10,
      );

      expect(result.remainingPages, 604 - 10 + 1); // 595
      expect(result.description, contains('Halaman 10 sampai 604'));
      expect(result.description, contains('30 hari'));
    });

    test('getJuzForPage returns correct juz', () {
      expect(KhatamPlanCalculator.getJuzForPage(1), 1);
      expect(KhatamPlanCalculator.getJuzForPage(22), 2);
      expect(KhatamPlanCalculator.getJuzForPage(582), 30);
    });

    test('getJuzStartPage returns correct starting page', () {
      expect(KhatamPlanCalculator.getJuzStartPage(1), 1);
      expect(KhatamPlanCalculator.getJuzStartPage(2), 22);
      expect(KhatamPlanCalculator.getJuzStartPage(30), 582);
    });
  });
}
