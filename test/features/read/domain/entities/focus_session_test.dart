import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/read/domain/entities/focus_session.dart';

void main() {
  group('FocusSession', () {
    test('computeElapsedSeconds returns accumulatedSeconds when paused', () {
      const session = FocusSession(
        scheduleId: 's-1',
        startedAtMillis: 0,
        accumulatedSeconds: 45,
        isPlaying: false,
      );

      expect(session.computeElapsedSeconds(), 45);
    });

    test('computeElapsedSeconds returns accumulatedSeconds when isPlaying is false even with startedAt', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final session = FocusSession(
        scheduleId: 's-1',
        startedAtMillis: now - 30000,
        accumulatedSeconds: 20,
        isPlaying: false,
      );

      expect(session.computeElapsedSeconds(), 20);
    });

    test('computeElapsedSeconds calculates live delta when playing', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final session = FocusSession(
        scheduleId: 's-1',
        startedAtMillis: now - 15000, // 15 seconds ago
        accumulatedSeconds: 10,
        isPlaying: true,
      );

      final elapsed = session.computeElapsedSeconds();
      // Should be roughly 10 + 15 = 25 seconds (allow 1s tolerance)
      expect(elapsed, inInclusiveRange(24, 26));
    });

    test('copyWith updates fields correctly', () {
      const session = FocusSession(
        scheduleId: 's-1',
        startedAtMillis: 1000,
        accumulatedSeconds: 10,
        isPlaying: true,
        isFocusMode: false,
      );

      final updated = session.copyWith(
        accumulatedSeconds: 25,
        isFocusMode: true,
      );

      expect(updated.accumulatedSeconds, 25);
      expect(updated.isFocusMode, true);
      expect(updated.scheduleId, 's-1');
      expect(updated.startedAtMillis, 1000);
      expect(updated.isPlaying, true);
    });
  });
}
