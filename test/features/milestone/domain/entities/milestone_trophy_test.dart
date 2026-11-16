import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';

void main() {
  group('MilestoneTrophyNarrative', () {
    test('resolve uses override description when provided', () {
      const trophy = MilestoneTrophy(
        target: 10,
        tier: TrophyTier.rare,
        label: '10',
        title: '10 juz',
        description: 'Bawaan',
      );

      final result = MilestoneTrophyNarrative.resolve(
        trophy,
        overrideDescription: 'Kustom override',
      );

      expect(result, 'Kustom override');
    });

    test('resolve falls back to trophy description if no override', () {
      const trophy = MilestoneTrophy(
        target: 2026,
        tier: TrophyTier.mythic,
        label: '2026',
        title: 'Perintis 2026',
        description: 'Lencana kehormatan pembaca awal.',
        isSpecial: true,
      );

      final result = MilestoneTrophyNarrative.resolve(trophy);

      expect(result, 'Lencana kehormatan pembaca awal.');
    });

    test('resolve handles standard juz title template', () {
      const trophy = MilestoneTrophy(
        target: 10,
        tier: TrophyTier.rare,
        label: '10',
        title: '10 juz',
      );

      final result = MilestoneTrophyNarrative.resolve(trophy);

      expect(result, 'Berhasil menuntaskan pembacaan 10 juz Al-Qur\'an.');
    });

    test('resolve handles khatam ordinal and plain khatam', () {
      const khatamOrdinal = MilestoneTrophy(
        target: 2,
        tier: TrophyTier.rare,
        label: 'Ke-2',
        title: 'Khatam ke-2',
      );
      const khatamPlain = MilestoneTrophy(
        target: 30,
        tier: TrophyTier.legendary,
        label: 'Khatam',
        title: 'Khatam',
      );

      expect(
        MilestoneTrophyNarrative.resolve(khatamOrdinal),
        'Dedikasi menuntaskan Khatam ke-2 30 juz Al-Qur\'an bersama Qurafy.',
      );
      expect(
        MilestoneTrophyNarrative.resolve(khatamPlain),
        'Menuntaskan seluruh 30 juz Al-Qur\'an dengan istiqamah.',
      );
    });
  });

  test('semua lencana streak punya kode stabil dan unik', () {
    final codes = kStreakTrophies.map((t) => t.code).toList();

    expect(codes, everyElement(isNotNull));
    expect(codes.toSet().length, kStreakTrophies.length);
    expect(codes, [
      'streak_10',
      'streak_20',
      'streak_30',
      'streak_40',
      'streak_50',
      'streak_75',
      'streak_100',
    ]);
  });

  test('koleksi langka memuat lencana Ramadan 2027 berbentuk ketupat', () {
    final ramadan = kSpecialTrophies.firstWhere(
      (t) => t.title == 'Ramadan 2027',
    );

    expect(ramadan.isSpecial, isTrue);
    expect(ramadan.tier, TrophyTier.rare);
    expect(ramadan.shape, TrophyShape.ketupat);
    expect(ramadan.label, '1448 H');
    expect(ramadan.description, isNotEmpty);
  });
}
