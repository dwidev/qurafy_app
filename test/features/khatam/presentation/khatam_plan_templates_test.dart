import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/domain/utils/khatam_plan_calculator.dart';
import 'package:qurafy_app/features/khatam/presentation/utils/khatam_plan_templates.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Template bawaan harus jujur: ia menjanjikan tempo lewat namanya, dan
/// ringkasan di barisnya harus cocok dengan yang benar-benar dihitung form.
void main() {
  group('KhatamPlanTemplate', () {
    test('semua template membaca 30 juz penuh dari Juz 1', () {
      for (final t in KhatamPlanTemplate.all) {
        final summary = KhatamPlanCalculator.calculateSummary(
          startMode: KhatamStartMode.juz,
          totalDays: t.durationDays,
          selectedJuz: 1,
        );
        // Dari Juz 1 berarti sisa bacaan = seluruh mushaf.
        expect(summary.remainingPages, KhatamPlanCalculator.defaultTotalPages);
      }
    });

    test('durasi, judul, dan nama saran masuk akal', () {
      for (final t in KhatamPlanTemplate.all) {
        expect(t.durationDays, greaterThan(0));
        expect(t.title.trim(), isNotEmpty);
        expect(t.suggestedName.trim(), isNotEmpty);
        expect(t.description.trim(), isNotEmpty);
      }
    });

    test('tempo berbeda antar template — bukan durasi yang sama', () {
      final durations = KhatamPlanTemplate.all
          .map((t) => t.durationDays)
          .toSet();
      expect(durations.length, KhatamPlanTemplate.all.length);
    });

    test('durasi berjenjang menaik, bukan angka acak', () {
      final durations = KhatamPlanTemplate.all
          .map((t) => t.durationDays)
          .toList();
      for (var i = 1; i < durations.length; i++) {
        expect(
          durations[i],
          greaterThan(durations[i - 1]),
          reason:
              'Template ke-$i (${durations[i]} hari) tidak lebih panjang '
              'dari sebelumnya (${durations[i - 1]} hari).',
        );
      }
    });

    test(
      'subtitle menyebut durasi dan porsi harian yang dihitung form',
      () async {
        final l10n = await AppLocalizations.delegate.load(const Locale('en'));
        for (final t in KhatamPlanTemplate.all) {
          final subtitle = t.subtitleFor(l10n);
          expect(subtitle, contains('${t.durationDays} days'));
          expect(subtitle, contains('pages a day'));
        }
      },
    );

    test('nama tidak menjanjikan tempo yang tidak bisa dipenuhi', () {
      // Pelajaran dari "One Day One Ayat": 30 juz dalam 365 hari sebenarnya
      // ~17 ayat/hari, bukan 1 ayat/hari. Pastikan tidak ada template yang
      // memakai klaim "satu/one ... ayat" padahal porsinya bukan itu.
      for (final t in KhatamPlanTemplate.all) {
        final claimsOneVersePerDay =
            t.title.toLowerCase().contains('one day') ||
            t.title.toLowerCase().contains('1 ayat') ||
            t.title.toLowerCase().contains('satu ayat');
        expect(
          claimsOneVersePerDay,
          isFalse,
          reason:
              'Template "${t.title}" mengklaim 1 ayat/hari, padahal '
              '30 juz/${t.durationDays} hari bukan 1 ayat per hari.',
        );
      }
    });
  });
}
