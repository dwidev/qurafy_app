import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
        title: 'Perintis Qurafy',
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

  test('semua 48 lencana punya kode stabil dan unik', () {
    final all = [
      ...kJuzTrophies,
      ...kActivityTrophies,
      ...kKhatamTrophies,
      ...kStreakTrophies,
      ...kSpecialTrophies,
    ];
    final codes = all.map((t) => t.code).toList();

    expect(all.length, 48);
    expect(kAllTrophies.length, 48);
    expect(codes, everyElement(isNotNull));
    expect(codes.toSet().length, all.length);
    expect(kJuzTrophies.last.code, 'juz_30');
    expect(kActivityTrophies.last.code, 'activity_1000');
    expect(kKhatamTrophies.last.code, 'khatam_10');
    expect(kStreakTrophies.last.code, 'streak_100');
    expect(
      kSpecialTrophies.map((t) => t.code),
      containsAll([
        'pioneer_qurafy',
        'ramadan_khatam_2027',
        'dawn_guard',
        'night_guard',
        'ramadan_presence_2027',
        'supporter_qurafy',
        'first_pro_member',
      ]),
    );
  });

  test(
    'katalog khatam lengkap dari ke-1 sampai ke-10 berurutan bernuansa emas',
    () {
      expect(kKhatamTrophies.length, 10);

      for (var i = 0; i < 10; i++) {
        final n = i + 1;
        final trophy = kKhatamTrophies[i];

        expect(trophy.target, n);
        expect(trophy.code, 'khatam_$n');
        expect(trophy.label, 'Ke-$n');
        expect(trophy.title, 'Khatam ke-$n');
        expect(trophy.tier, TrophyTier.legendary);
        expect(trophy.shape, TrophyShape.khatamCrown);
        expect(trophy.crownCount, n);
        expect(milestoneTrophyByCode('khatam_$n'), same(trophy));
      }
    },
  );

  test('koleksi langka memuat lencana eksklusif Anggota Pro berbentuk sovereign emas', () {
    final proMember = kSpecialTrophies.firstWhere(
      (t) => t.code == 'first_pro_member',
    );

    expect(proMember.isSpecial, isTrue);
    expect(proMember.label, 'Pro');
    expect(proMember.title, 'Anggota Pro');
    expect(proMember.tier, TrophyTier.legendary);
    expect(proMember.shape, TrophyShape.sovereign);
    expect(proMember.icon, LucideIcons.crown);
    expect(proMember.description, isNotEmpty);
  });

  test('koleksi langka memuat lencana Pendukung Qurafy berbentuk permata emas dengan ikon hati-tangan', () {
    final supporter = kSpecialTrophies.firstWhere(
      (t) => t.code == 'supporter_qurafy',
    );

    expect(supporter.isSpecial, isTrue);
    expect(supporter.label, 'Pendukung');
    expect(supporter.title, 'Pendukung Qurafy');
    expect(supporter.tier, TrophyTier.legendary);
    expect(supporter.shape, TrophyShape.supporterGem);
    expect(supporter.icon, LucideIcons.heartHandshake);
    expect(supporter.description, isNotEmpty);
  });

  test('koleksi langka memuat bentuk custom unik untuk Perintis, Penjaga Fajar, dan Penjaga Malam', () {
    final pioneer = milestoneTrophyByCode('pioneer_qurafy')!;
    final dawn = milestoneTrophyByCode('dawn_guard')!;
    final night = milestoneTrophyByCode('night_guard')!;

    expect(pioneer.isSpecial, isTrue);
    expect(pioneer.tier, TrophyTier.mythic);
    expect(pioneer.shape, TrophyShape.pioneerMedallion);
    expect(pioneer.imageAsset, 'assets/logo.png');
    expect(pioneer.title, 'Perintis Qurafy');

    expect(dawn.isSpecial, isTrue);
    expect(dawn.tier, TrophyTier.epic);
    expect(dawn.shape, TrophyShape.dawnHorizon);
    expect(dawn.title, 'Penjaga Fajar');

    expect(night.isSpecial, isTrue);
    expect(night.tier, TrophyTier.epic);
    expect(night.shape, TrophyShape.nightLantern);
    expect(night.title, 'Penjaga Malam');
  });

  test('koleksi langka memuat lencana Ramadan 1448 H berbentuk ketupat', () {
    final ramadan = kSpecialTrophies.firstWhere(
      (t) => t.title == 'Ramadan 1448 H',
    );

    expect(ramadan.isSpecial, isTrue);
    expect(ramadan.tier, TrophyTier.rare);
    expect(ramadan.shape, TrophyShape.ketupat);
    expect(ramadan.label, '1448 H');
    expect(ramadan.description, isNot(contains('2027')));
  });

  test('koleksi langka memuat lencana Khatam Ramadan 1448 H berbentuk ketupat emas', () {
    final khatamRamadan = kSpecialTrophies.firstWhere(
      (t) => t.code == 'ramadan_khatam_2027',
    );

    expect(khatamRamadan.isSpecial, isTrue);
    expect(khatamRamadan.tier, TrophyTier.legendary);
    expect(khatamRamadan.shape, TrophyShape.ketupatKhatam);
    expect(khatamRamadan.label, '1448 H');
    expect(khatamRamadan.title, 'Khatam Ramadan 1448 H');
    expect(khatamRamadan.description, isNot(contains('2027')));
  });

  test('sortedByTier menaruh lencana tertinggi lebih dulu', () {
    final sorted = [
      milestoneTrophyByCode('streak_10')!,
      milestoneTrophyByCode('juz_30')!,
      milestoneTrophyByCode('juz_5')!,
      milestoneTrophyByCode('juz_20')!,
    ].sortedByTier();

    expect(sorted.map((t) => t.code), [
      'juz_30',
      'juz_20',
      'streak_10',
      'juz_5',
    ]);
  });

  test('katalog juz lengkap 7 tingkat memakai bentuk khas juz yang unik', () {
    const expectedTargets = [1, 5, 10, 15, 20, 25, 30];
    expect(kJuzTrophies.length, expectedTargets.length);

    for (var i = 0; i < expectedTargets.length; i++) {
      final target = expectedTargets[i];
      final trophy = kJuzTrophies[i];

      expect(trophy.target, target);
      expect(trophy.code, 'juz_$target');
      expect(trophy.shape, TrophyShape.juz);
      expect(trophy.juzLevel, i + 1);
      expect(milestoneTrophyByCode('juz_$target'), same(trophy));
    }

    final juz30 = kJuzTrophies.last;
    expect(juz30.label, '30 juz');
    expect(juz30.title, 'Khatam 30 juz');
    expect(
      MilestoneTrophyNarrative.resolve(juz30),
      'Menuntaskan seluruh 30 juz Al-Qur\'an dengan istiqamah.',
    );
  });

  test('katalog activity lengkap 17 tingkat memakai bentuk khas activity yang unik', () {
    const expectedTargets = [
      1,
      10,
      25,
      50,
      75,
      100,
      150,
      200,
      250,
      300,
      400,
      500,
      600,
      700,
      800,
      900,
      1000,
    ];
    expect(kActivityTrophies.length, expectedTargets.length);

    for (var i = 0; i < expectedTargets.length; i++) {
      final target = expectedTargets[i];
      final trophy = kActivityTrophies[i];

      expect(trophy.target, target);
      expect(trophy.code, 'activity_$target');
      expect(trophy.label, '$target');
      expect(trophy.title, '$target jadwal');
      expect(trophy.shape, TrophyShape.activity);
      expect(trophy.activityLevel, i + 1);
      expect(milestoneTrophyByCode('activity_$target'), same(trophy));
    }

    final activity1000 = kActivityTrophies.last;
    expect(activity1000.tier, TrophyTier.legendary);
    expect(activity1000.shape, TrophyShape.activity);
    expect(activity1000.shape, isNot(TrophyShape.tripleCrown));
    expect(activity1000.activityLevel, 17);
    expect(
      MilestoneTrophyNarrative.resolve(activity1000),
      'Dedikasi menuntaskan 1000 jadwal tilawah harian bersama Qurafy.',
    );
  });

  test('katalog streak lengkap 7 tingkat memakai streakLevel unik 1..7 dan puncak streakRadiant', () {
    const expectedTargets = [10, 20, 30, 40, 50, 75, 100];
    const expectedShapes = [
      TrophyShape.shield,
      TrophyShape.octagon,
      TrophyShape.octagon,
      TrophyShape.rosette,
      TrophyShape.rosette,
      TrophyShape.star,
      TrophyShape.streakRadiant,
    ];
    expect(kStreakTrophies.length, expectedTargets.length);

    for (var i = 0; i < expectedTargets.length; i++) {
      final target = expectedTargets[i];
      final trophy = kStreakTrophies[i];

      expect(trophy.target, target);
      expect(trophy.code, 'streak_$target');
      expect(trophy.label, '$target');
      expect(trophy.title, '$target hari streak');
      expect(trophy.shape, expectedShapes[i]);
      expect(trophy.streakLevel, i + 1);
      expect(milestoneTrophyByCode('streak_$target'), same(trophy));
    }

    expect(
      milestoneTrophyByCode('streak_20')!.streakLevel,
      isNot(milestoneTrophyByCode('streak_30')!.streakLevel),
    );
    expect(
      milestoneTrophyByCode('streak_40')!.streakLevel,
      isNot(milestoneTrophyByCode('streak_50')!.streakLevel),
    );

    final streak100 = kStreakTrophies.last;
    expect(streak100.tier, TrophyTier.legendary);
    expect(streak100.shape, TrophyShape.streakRadiant);
    expect(streak100.shape, isNot(TrophyShape.tripleCrown));
    expect(streak100.streakLevel, 7);
    expect(
      MilestoneTrophyNarrative.resolve(streak100),
      'Konsisten menjaga rutinitas membaca Al-Qur\'an selama 100 hari streak.',
    );
  });
}
