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

    test(
      'isEligibleToSave is true when position advances to a different verse',
      () {
        final controller = ReadingSessionController(
          onSave: _noopSave,
          scheduleId: 'sch-1',
          startPosition: _alFatihahStart,
          initialSessionCount: 5,
        );

        controller.updatePosition(_alFatihahV2, 0.1);

        expect(controller.hasProgress, isTrue);
        expect(controller.isEligibleToSave, isTrue);
      },
    );

    test('allows save when sessionCount < 30 and verse changed', () {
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
      controller.updatePosition(_alFatihahV5, 0.1);
      expect(controller.isEligibleToSave, isTrue);

      controller.saveSilently(force: true);

      expect(calls, hasLength(1));
      expect(controller.sessionCount, 30);
      expect(controller.isSessionLimitReached, isTrue);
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
