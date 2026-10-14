import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/home/presentation/widgets/prayer_widget.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';

/// Uji pemilihan warna teks sapaan dan bentuk gradient header.
///
/// Mengunci regresi "ganti tema malah begini" (teks tenggelam di mode gelap)
/// sekaligus "patahan gradient putih" (puncak terang di tengah gradient yang
/// membuat arah gradien berbalik tepat di belakang teks).
void main() {
  // endColor mode terang (light) dan mode gelap (paper) dari delegate.
  const lightEnd = Color(0xFFFAFAFA);
  const darkEnd = Color(0xFF0A0A0A);

  group('PrayerVisuals.greetingOnDarkBackdrop', () {
    test('mode terang: semua preset latar terang → teks gelap', () {
      // Palet mode terang mencerah ke #FAFAFA, jadi di posisi sapaan latarnya
      // terang untuk keenam preset → teks gelap.
      for (final prayer in PrayerType.values) {
        expect(
          PrayerVisuals.greetingOnDarkBackdrop(prayer, lightEnd),
          isFalse,
          reason:
              'Preset ${prayer.name} seharusnya berlatar terang di mode terang',
        );
      }
    });

    test('mode gelap: semua preset butuh teks terang', () {
      // Palet mode gelap meredup ke paper (#0A0A0A), jadi di posisi sapaan
      // latarnya gelap untuk keenam preset → teks terang.
      for (final prayer in PrayerType.values) {
        expect(
          PrayerVisuals.greetingOnDarkBackdrop(prayer, darkEnd),
          isTrue,
          reason:
              'Preset ${prayer.name} seharusnya berlatar gelap di mode gelap',
        );
      }
    });
  });

  group('bentuk gradient', () {
    // Sampling warna gradient pada fraksi t memakai daftar stop.
    Color sample(LinearGradient g, double t) {
      final colors = g.colors;
      final stops = g.stops!;
      final clamped = t.clamp(stops.first, stops.last);
      for (var i = 0; i < stops.length - 1; i++) {
        if (clamped <= stops[i + 1]) {
          final span = stops[i + 1] - stops[i];
          final local = span <= 0 ? 0.0 : (clamped - stops[i]) / span;
          return Color.lerp(colors[i], colors[i + 1], local)!;
        }
      }
      return colors.last;
    }

    test('tidak ada puncak/patahan: arah luminance searah di tiap mode', () {
      // Seam ("patahan") muncul saat arah gradien berbalik di tengah — jadi
      // cukup pastikan tiap sample bergerak searah dari atas ke bawah. Di mode
      // gelap arahnya menurun (ke paper), di mode terang menaik (ke #FAFAFA).
      for (final (mode, end, expectDown) in <(String, Color, bool)>[
        ('gelap', darkEnd, true),
        ('terang', lightEnd, false),
      ]) {
        for (final prayer in PrayerType.values) {
          final gradient =
              PrayerVisuals.getGradient(prayer, end) as LinearGradient;
          var previous = sample(gradient, 0).computeLuminance();
          for (var i = 1; i <= 40; i++) {
            final lum = sample(gradient, i / 40).computeLuminance();
            // Toleransi kecil untuk pembulatan warna 8-bit.
            final ok = expectDown
                ? lum <= previous + 0.01
                : lum >= previous - 0.01;
            expect(
              ok,
              isTrue,
              reason:
                  'Gradient ${prayer.name} (mode $mode) berbalik arah di '
                  'fraksi ${i / 40} — itu patahan. previous=$previous lum=$lum',
            );
            previous = lum;
          }
        }
      }
    });

    test(
      'mulus saat transisi tema: tiap stop ikut ter-lerp dengan endColor',
      () {
        // Regresi "dari terang ke gelap jadi patah": dulu palette dipilih per
        // mode lewat ambang, jadi warnanya melompat di tengah transisi
        // AnimatedTheme. Sekarang tiap stop = lerp(warnaTanda, endColor, w),
        // sehingga endColor yang dianimasikan menggeser gradient mulus.
        const from = Color(0xFFFAFAFA); // mode terang
        const to = Color(0xFF0A0A0A); // mode gelap
        for (final prayer in PrayerType.values) {
          var previousTop = PrayerVisuals.getGradient(
            prayer,
            from,
          ).colors.first;
          for (var i = 1; i <= 20; i++) {
            final end = Color.lerp(from, to, i / 20)!;
            final top = PrayerVisuals.getGradient(prayer, end).colors.first;
            final delta =
                (top.r - previousTop.r).abs() +
                (top.g - previousTop.g).abs() +
                (top.b - previousTop.b).abs();
            // Tiap langkah 5% transisi hanya boleh menggeser warna sedikit;
            // lompatan besar = patahan.
            expect(
              delta,
              lessThan(0.15),
              reason:
                  'Gradient ${prayer.name} melompat (delta=$delta) di langkah '
                  '${i / 20} transisi tema',
            );
            previousTop = top;
          }
        }
      },
    );
  });
}
