import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_archive_summary.dart';

ReadingDuration _d(int seconds) => ReadingDuration(
  seconds: seconds,
  minutes: (seconds / 60).round(),
  hours: ((seconds / 60).round() / 60 * 10).round() / 10,
);

void main() {
  group('formatReadingDurationVerbose', () {
    test('memecah total detik menjadi jam bulat + sisa menit', () {
      // Bentuk ini tidak bisa diambil dari `hours` (1 desimal) maupun
      // `minutes` (sudah dibulatkan), jadi pemecahannya memakai `seconds`.
      expect(formatReadingDurationVerbose(_d(45000)), '12 jam 30 menit');
      expect(formatReadingDurationVerbose(_d(4500)), '1 jam 15 menit');
      expect(formatReadingDurationVerbose(_d(3600)), '1 jam');
      expect(formatReadingDurationVerbose(_d(90000)), '25 jam');
    });

    test('menit saja bila kurang dari satu jam', () {
      expect(formatReadingDurationVerbose(_d(1500)), '25 menit');
      expect(formatReadingDurationVerbose(_d(60)), '1 menit');
      expect(formatReadingDurationVerbose(_d(3540)), '59 menit');
    });

    test('durasi nol tampil "0 menit"', () {
      expect(formatReadingDurationVerbose(_d(0)), '0 menit');
      expect(formatReadingDurationVerbose(ReadingDuration.zero), '0 menit');
    });

    test('durasi sub-menit tidak diklaim nol', () {
      // Server membulatkan 29 detik menjadi 0 menit, tetapi pengguna tetap
      // membaca — "<1 menit" lebih jujur daripada "0 menit".
      expect(formatReadingDurationVerbose(_d(1)), '<1 menit');
      expect(formatReadingDurationVerbose(_d(29)), '<1 menit');
      expect(formatReadingDurationVerbose(_d(59)), '<1 menit');
    });

    test('sisa detik tidak menggeser jam: 45059s tetap 12 jam 30 menit', () {
      // `~/` membuang sisa detik, bukan membulatkannya menjadi satu menit
      // tambahan — konsisten dengan tampilan durasi lain di app.
      expect(formatReadingDurationVerbose(_d(45059)), '12 jam 30 menit');
      expect(formatReadingDurationVerbose(_d(3599)), '59 menit');
    });
  });
}
