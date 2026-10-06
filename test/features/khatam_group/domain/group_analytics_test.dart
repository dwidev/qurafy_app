import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/utils/date_formatters.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';

void main() {
  group('analyticsFor — rincian bacaan per anggota', () {
    test('tiap anggota punya detail; yang tanpa consent kosong & nol', () {
      final analytics = GroupDummyData.analyticsFor(GroupDummyData.estafetGroup);

      expect(analytics.memberDetails, isNotEmpty);
      for (final detail in analytics.memberDetails) {
        if (detail.member.hasConsent) {
          // Anggota dengan consent boleh punya 0 bacaan (belum dipegang),
          // tapi angkanya jujur — tidak pernah negatif.
          expect(detail.portionsDone, greaterThanOrEqualTo(0));
          expect(detail.versesRead, greaterThanOrEqualTo(0));
        } else {
          // Tanpa consent: tak ada satu bacaan pun yang bocor.
          expect(detail.isHidden, isTrue);
          expect(detail.readings, isEmpty);
          expect(detail.portionsDone, 0);
          expect(detail.portionsTaken, 0);
          expect(detail.versesRead, 0);
        }
      }
    });

    test('bacaan Estafet diambil dari papan giliran (surah & ayat nyata)', () {
      final analytics = GroupDummyData.analyticsFor(GroupDummyData.estafetGroup);

      final kamu = analytics.memberDetails.firstWhere(
        (d) => d.member.isMe,
      );
      expect(kamu.isHidden, isFalse);
      expect(kamu.readings, isNotEmpty);
      // Porsi berjalan "Kamu" di papan contoh: Al-Baqarah 41 – 60.
      final reading = kamu.readings.firstWhere(
        (r) => r.verseRange == 'Al-Baqarah 41 – 60',
      );
      expect(reading.startSurah, 2);
      expect(reading.startVerse, 41);
      expect(reading.endVerse, 60);
    });

    test('pemegang tersembunyi tak pernah bocor ke anggota mana pun', () {
      final analytics = GroupDummyData.analyticsFor(GroupDummyData.estafetGroup);

      // Papan contoh punya slot dengan isHidden: true (tanpa nama pemegang).
      // Rentang ayat slot itu tak boleh muncul di daftar bacaan siapa pun.
      const hiddenRange = 'Al-Baqarah 21 – 40';
      for (final detail in analytics.memberDetails) {
        for (final reading in detail.readings) {
          expect(reading.verseRange, isNot(hiddenRange));
        }
      }
    });

    test('totalVersesRead = jumlah ayat tuntas semua anggota', () {
      final analytics = GroupDummyData.analyticsFor(GroupDummyData.estafetGroup);

      final manual = analytics.memberDetails.fold<int>(
        0,
        (sum, d) => sum + d.versesRead,
      );
      expect(analytics.totalVersesRead, manual);
    });

    test('surahsTouched unik & urut menaik', () {
      final analytics = GroupDummyData.analyticsFor(GroupDummyData.estafetGroup);

      final list = analytics.surahsTouched;
      expect(list, equals([...list]..sort()));
      expect(list.toSet().length, list.length);
      // Estafet menyentuh Al-Baqarah (2) dan Ali Imran (3, dari porsi lintas).
      expect(list, contains(2));
    });

    test('data kaya: tiap anggota ber-consent punya bacaan, tak ada yang nol', () {
      final analytics = GroupDummyData.analyticsFor(GroupDummyData.estafetGroup);

      final visible = analytics.memberDetails.where((d) => !d.isHidden).toList();
      expect(visible, isNotEmpty);
      // Setiap anggota ber-consent memegang bacaan — bukan kartu kosong.
      for (final detail in visible) {
        expect(
          detail.readings,
          isNotEmpty,
          reason: '${detail.member.name} harus punya bacaan contoh',
        );
        expect(detail.readings.length, greaterThanOrEqualTo(3));
      }

      // Ikhtisar agregat tidak boleh nol.
      expect(analytics.totalVersesRead, greaterThan(0));
      expect(analytics.surahsTouched, isNotEmpty);
      expect(analytics.averagePortionsPerDay, greaterThan(0));

      // Bilah kontribusi ikut terisi (bukan bar nol).
      expect(analytics.contributions.any((c) => c.portionsDone > 0), isTrue);
    });

    test('grup Bersama tetap punya bacaan per anggota (porsi contoh)', () {
      final analytics = GroupDummyData.analyticsFor(GroupDummyData.bersamaGroup);

      final visible = analytics.memberDetails.where((d) => !d.isHidden);
      expect(visible, isNotEmpty);
      // Anggota ber-consent di mode Bersama juga tak kosong.
      for (final detail in visible) {
        expect(detail.readings, isNotEmpty);
      }
    });
  });

  group('formatRelativeDay', () {
    test('menyebut hari ini, kemarin, besok, dan selisih hari', () {
      final now = DateTime(2026, 9, 10, 15);
      expect(
        formatRelativeDay(DateTime(2026, 9, 10, 2), now: now),
        'Hari ini',
      );
      expect(
        formatRelativeDay(DateTime(2026, 9, 9), now: now),
        'Kemarin',
      );
      expect(
        formatRelativeDay(DateTime(2026, 9, 11), now: now),
        'Besok',
      );
      expect(
        formatRelativeDay(DateTime(2026, 9, 5), now: now),
        '5 hari lalu',
      );
      expect(
        formatRelativeDay(DateTime(2026, 9, 14), now: now),
        '4 hari lagi',
      );
    });
  });
}
