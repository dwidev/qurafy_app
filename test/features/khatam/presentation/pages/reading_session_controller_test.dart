import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/reading_session_controller.dart';

const _alFatihahStart = Position(
  page: 1,
  surah: 1,
  verse: 1,
  juz: 1,
  surahNameId: 'Al-Fatihah',
  surahNameArabic: 'الفاتحة',
);

const _alFatihahV2 = Position(
  page: 1,
  surah: 1,
  verse: 2,
  juz: 1,
  surahNameId: 'Al-Fatihah',
  surahNameArabic: 'الفاتحة',
);

const _alFatihahV5 = Position(
  page: 1,
  surah: 1,
  verse: 5,
  juz: 1,
  surahNameId: 'Al-Fatihah',
  surahNameArabic: 'الفاتحة',
);

void main() {
  group('ReadingSessionController Validations', () {
    test('isEligibleToSave is false when position stays on the same verse', () {
      final controller = ReadingSessionController(
        onSave: _noopSave,
        scheduleId: 'sch-1',
        startPosition: _alFatihahStart,
        initialSessionCount: 5,
      );

      // Same verse, progress fraction > 0.05
      controller.updatePosition(_alFatihahStart, 0.5);

      expect(controller.hasProgress, isFalse);
      expect(controller.isEligibleToSave, isFalse);
    });

    testWidgets(
      'isEligibleToSave is true after 1 minute when position advances',
      (tester) async {
        final controller = ReadingSessionController(
          onSave: _noopSave,
          scheduleId: 'sch-1',
          startPosition: _alFatihahStart,
          initialSessionCount: 5,
        );

        controller.start(_alFatihahStart, 0.0);
        controller.updatePosition(_alFatihahV2, 0.1);

        // Di bawah 1 menit belum boleh disimpan.
        expect(controller.isEligibleToSave, isFalse);

        await tester.pump(const Duration(seconds: 60));
        expect(controller.hasProgress, isTrue);
        expect(controller.isEligibleToSave, isTrue);
        controller.dispose();
      },
    );

    testWidgets('isEligibleToSave stays false below 1 minute', (tester) async {
      final controller = ReadingSessionController(
        onSave: _noopSave,
        scheduleId: 'sch-1',
        startPosition: _alFatihahStart,
        initialSessionCount: 5,
      );

      controller.start(_alFatihahStart, 0.0);
      controller.updatePosition(_alFatihahV2, 0.1);
      await tester.pump(const Duration(seconds: 59));

      expect(controller.isEligibleToSave, isFalse);
      controller.dispose();
    });

    testWidgets('allows save when sessionCount < 30 and verse changed', (
      tester,
    ) async {
      final calls = <_SaveCall>[];
      final controller = ReadingSessionController(
        onSave:
            ({
              required startPosition,
              required endPosition,
              required startedAt,
              required endedAt,
              required durationSeconds,
            }) {
              calls.add(
                _SaveCall(
                  startPosition,
                  endPosition,
                  startedAt,
                  endedAt,
                  durationSeconds,
                ),
              );
              return Future<void>.value();
            },
        scheduleId: 'sch-1',
        startPosition: _alFatihahStart,
        initialSessionCount: 29,
      );

      expect(controller.isSessionLimitReached, isFalse);
      controller.start(_alFatihahStart, 0.0);
      controller.updatePosition(_alFatihahV5, 0.1);

      // Timer sesi baru bertambah setelah satu detik berjalan.
      await tester.pump(const Duration(seconds: 61));

      expect(controller.isEligibleToSave, isTrue);

      controller.saveSilently(force: true);

      expect(calls, hasLength(1));
      expect(controller.sessionCount, 30);
      expect(controller.isSessionLimitReached, isTrue);
      controller.dispose();
    });

    test('blocks save when sessionCount reaches 30', () {
      final calls = <_SaveCall>[];
      final controller = ReadingSessionController(
        onSave:
            ({
              required startPosition,
              required endPosition,
              required startedAt,
              required endedAt,
              required durationSeconds,
            }) {
              calls.add(
                _SaveCall(
                  startPosition,
                  endPosition,
                  startedAt,
                  endedAt,
                  durationSeconds,
                ),
              );
              return Future<void>.value();
            },
        scheduleId: 'sch-1',
        startPosition: _alFatihahStart,
        initialSessionCount: 30,
      );

      expect(controller.isSessionLimitReached, isTrue);
      controller.updatePosition(_alFatihahV5, 0.1);
      expect(controller.isEligibleToSave, isFalse);

      controller.saveSilently(force: true);

      expect(calls, isEmpty);
      expect(controller.sessionCount, 30);
    });
  });
}

class _SaveCall {
  final Position startPosition;
  final Position endPosition;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;

  _SaveCall(
    this.startPosition,
    this.endPosition,
    this.startedAt,
    this.endedAt,
    this.durationSeconds,
  );
}

Future<void> _noopSave({
  required Position startPosition,
  required Position endPosition,
  required DateTime startedAt,
  required DateTime endedAt,
  required int durationSeconds,
}) async {}
