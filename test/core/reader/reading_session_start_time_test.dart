import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/reader/reading_session_start_time.dart';

void main() {
  group('ReadingSessionStartTime.startedAtFrom', () {
    test('mundur sebesar durasi berjalan', () {
      final now = DateTime(2026, 9, 6, 10, 0, 0);

      final startedAt = ReadingSessionStartTime.startedAtFrom(
        now: now,
        secondsElapsed: 600,
      );

      expect(startedAt, DateTime(2026, 9, 6, 9, 50, 0));
    });

    test('durasi nol → mulai sama dengan selesai', () {
      final now = DateTime(2026, 9, 6, 10, 0, 0);

      final startedAt = ReadingSessionStartTime.startedAtFrom(
        now: now,
        secondsElapsed: 0,
      );

      expect(startedAt, now);
    });

    test('durasi negatif diperlakukan nol, bukan memundurkan jam', () {
      final now = DateTime(2026, 9, 6, 10, 0, 0);

      final startedAt = ReadingSessionStartTime.startedAtFrom(
        now: now,
        secondsElapsed: -120,
      );

      expect(startedAt, now);
      expect(startedAt.isAfter(now), isFalse);
    });

    group('jam perangkat mundur', () {
      // Sesi berjalan 10 menit (Timer monoton) sementara jam dinding mundur.
      // Jam dinding saat menyimpan: 08:10 → rekonstruksi naif = 08:00.
      // Acuan nyata dari pemanggil: "proses ini hidup sejak 08:05" — sesi tak
      // mungkin lebih tua dari itu.
      final now = DateTime(2026, 9, 6, 8, 10, 0);
      final processStartedAt = DateTime(2026, 9, 6, 8, 5, 0);

      test('tanpa earliestPossible: tergelincir 2 jam (perilaku lama)', () {
        final startedAt = ReadingSessionStartTime.startedAtFrom(
          now: now,
          secondsElapsed: 600,
        );

        // 08:00, bukan 10:00 — inilah yang mencatat sesi di hari yang salah.
        expect(startedAt, DateTime(2026, 9, 6, 8, 0, 0));
      });

      test('dengan earliestPossible: dijepit maju ke acuan proses', () {
        final startedAt = ReadingSessionStartTime.startedAtFrom(
          now: now,
          secondsElapsed: 600,
          earliestPossible: processStartedAt,
        );

        // 08:00 didorong maju ke 08:05 — tak lagi menjangkau jam yang salah.
        expect(startedAt, processStartedAt);
        expect(startedAt.isBefore(now), isTrue);
      });

      test('earliestPossible di masa depan: invariant <= now yang menang', () {
        final startedAt = ReadingSessionStartTime.startedAtFrom(
          now: now,
          secondsElapsed: 600,
          earliestPossible: now.add(const Duration(hours: 1)),
        );

        expect(startedAt, now);
        expect(startedAt.isAfter(now), isFalse);
      });

      test(
        'earliestPossible lebih tua dari rekonstruksi tidak mengubah apa pun',
        () {
          final startedAt = ReadingSessionStartTime.startedAtFrom(
            now: now,
            secondsElapsed: 600,
            earliestPossible: DateTime(2026, 9, 1),
          );

          expect(startedAt, DateTime(2026, 9, 6, 8, 0, 0));
        },
      );
    });

    test('selalu menghasilkan mulai <= selesai', () {
      final now = DateTime(2026, 9, 6, 10, 0, 0);

      for (final elapsed in [-9999, -1, 0, 1, 600, 86400, 999999]) {
        final startedAt = ReadingSessionStartTime.startedAtFrom(
          now: now,
          secondsElapsed: elapsed,
        );
        expect(
          startedAt.isAfter(now),
          isFalse,
          reason: 'secondsElapsed=$elapsed menghasilkan mulai di masa depan',
        );
      }
    });

    test('sesi lintas tengah malam tetap milik hari mulai', () {
      // Mulai 23:50, sesi 20 menit, disimpan 00:10. Sengaja TIDAK dirapikan
      // ke hari `endedAt`: `startedAt` yang menentukan `activityDate`.
      final endedAt = DateTime(2026, 9, 7, 0, 10, 0);

      final startedAt = ReadingSessionStartTime.startedAtFrom(
        now: endedAt,
        secondsElapsed: 1200,
      );

      expect(startedAt, DateTime(2026, 9, 6, 23, 50, 0));
      expect(startedAt.day, 6);
      expect(endedAt.day, 7);
    });

    test('mempertahankan zona waktu `now` (tidak dipaksa UTC)', () {
      final now = DateTime(2026, 9, 6, 10, 0, 0);

      final startedAt = ReadingSessionStartTime.startedAtFrom(
        now: now,
        secondsElapsed: 60,
      );

      expect(startedAt.isUtc, now.isUtc);
    });
  });

  group('ReadingSessionStartTime.build', () {
    test('meneruskan jam mulai yang sudah dijepit & endedAt = now', () {
      final now = DateTime(2026, 9, 6, 10, 0, 0);
      DateTime? seenStart;
      DateTime? seenEnd;

      // `assemble` sengaja melempar supaya kita bisa memeriksa argumennya
      // tanpa benar-benar merakit SaveContext.
      expect(
        () => ReadingSessionStartTime.build(
          now: now,
          secondsElapsed: 300,
          assemble: (startedAt, endedAt) {
            seenStart = startedAt;
            seenEnd = endedAt;
            throw const _AssembleStop();
          },
        ),
        throwsA(isA<_AssembleStop>()),
      );

      expect(seenStart, DateTime(2026, 9, 6, 9, 55, 0));
      expect(seenEnd, now);
    });

    test('jam mundur → argumen mulai dijepit ke earliestPossible', () {
      final now = DateTime(2026, 9, 6, 8, 10, 0);
      final floor = DateTime(2026, 9, 6, 8, 5, 0);
      DateTime? seenStart;

      expect(
        () => ReadingSessionStartTime.build(
          now: now,
          secondsElapsed: 600,
          earliestPossible: floor,
          assemble: (startedAt, endedAt) {
            seenStart = startedAt;
            throw const _AssembleStop();
          },
        ),
        throwsA(isA<_AssembleStop>()),
      );

      expect(seenStart, floor);
    });
  });
}

/// Dipakai untuk menangkap argumen [ReadingSessionStartTime.build] tanpa
/// benar-benar merakit objek.
class _AssembleStop implements Exception {
  const _AssembleStop();
}
