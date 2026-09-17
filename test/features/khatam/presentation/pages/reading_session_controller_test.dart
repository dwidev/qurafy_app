import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/reading_session_controller.dart';

class MockTodayScheduleBloc extends Mock implements TodayScheduleBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      CreateReadingSessionParams(
        scheduleId: 'sch-1',
        startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
        endPosition: const ReadingPosition(page: 1, surah: 1, verse: 5),
        startedAt: DateTime.now(),
        endedAt: DateTime.now(),
        durationSeconds: 100,
      ),
    );
    registerFallbackValue(
      SaveReadingSessionEvent(
        CreateReadingSessionParams(
          scheduleId: 'sch-1',
          startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
          endPosition: const ReadingPosition(page: 1, surah: 1, verse: 5),
          startedAt: DateTime.now(),
          endedAt: DateTime.now(),
          durationSeconds: 100,
        ),
      ),
    );
  });

  group('ReadingSessionController Validations', () {
    late MockTodayScheduleBloc mockBloc;

    setUp(() {
      mockBloc = MockTodayScheduleBloc();
    });

    test('isEligibleToSave is false when position stays on the same verse', () {
      final controller = ReadingSessionController(
        todayScheduleBloc: mockBloc,
        scheduleId: 'sch-1',
        startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
        initialSessionCount: 5,
      );

      // Same verse, progress fraction > 0.05
      controller.updatePosition(
        const ReadingPosition(page: 1, surah: 1, verse: 1),
        0.5,
      );

      expect(controller.hasProgress, isFalse);
      expect(controller.isEligibleToSave, isFalse);
    });

    test(
      'isEligibleToSave is true when position advances to a different verse',
      () {
        final controller = ReadingSessionController(
          todayScheduleBloc: mockBloc,
          scheduleId: 'sch-1',
          startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
          initialSessionCount: 5,
        );

        controller.updatePosition(
          const ReadingPosition(page: 1, surah: 1, verse: 2),
          0.1,
        );

        expect(controller.hasProgress, isTrue);
        expect(controller.isEligibleToSave, isTrue);
      },
    );

    test('allows save when sessionCount < 30 and verse changed', () {
      final controller = ReadingSessionController(
        todayScheduleBloc: mockBloc,
        scheduleId: 'sch-1',
        startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
        initialSessionCount: 29,
      );

      expect(controller.isSessionLimitReached, isFalse);
      controller.updatePosition(
        const ReadingPosition(page: 1, surah: 1, verse: 5),
        0.1,
      );
      expect(controller.isEligibleToSave, isTrue);

      controller.saveSilently(force: true);

      verify(() => mockBloc.add(any<SaveReadingSessionEvent>())).called(1);
      expect(controller.sessionCount, 30);
      expect(controller.isSessionLimitReached, isTrue);
    });

    test('blocks save when sessionCount reaches 30', () {
      final controller = ReadingSessionController(
        todayScheduleBloc: mockBloc,
        scheduleId: 'sch-1',
        startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
        initialSessionCount: 30,
      );

      expect(controller.isSessionLimitReached, isTrue);
      controller.updatePosition(
        const ReadingPosition(page: 1, surah: 1, verse: 5),
        0.1,
      );
      expect(controller.isEligibleToSave, isFalse);

      controller.saveSilently(force: true);

      verifyNever(() => mockBloc.add(any<SaveReadingSessionEvent>()));
      expect(controller.sessionCount, 30);
    });
  });
}
