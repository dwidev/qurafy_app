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
    test('memecah menit server menjadi jam bulat + sisa menit', () {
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

    test('durasi sub-menit mengikuti pembulatan server menjadi "0 menit"', () {
      // Server membulatkan 29 detik menjadi `minutes: 0`, dan formatter
      // meneruskan angka itu apa adanya.
      expect(formatReadingDurationVerbose(_d(29)), '0 menit');
      expect(formatReadingDurationVerbose(_d(59)), '1 menit');
    });

    test(
      'memakai menit server apa adanya, termasuk saat membulatkan ke atas',
      () {
        // 3599 detik → server membulatkan menjadi `minutes: 60`, sehingga
        // pemecahan `minutes ~/ 60` menghasilkan "1 jam" (bukan "59 menit").
        // Ini konsekuensi memakai menit server sebagai sumber, bukan bug.
        expect(formatReadingDurationVerbose(_d(3599)), '1 jam');
        expect(formatReadingDurationVerbose(_d(3540)), '59 menit');
        expect(formatReadingDurationVerbose(_d(45059)), '12 jam 31 menit');
      },
    );
  });
}
