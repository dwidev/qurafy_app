import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/reader/reading_session_draft.dart';

void main() {
  group('ReadingSessionDraft', () {
    test(
      'computeElapsedSeconds returns accumulatedSeconds when startedAt is null',
      () {
        const draft = ReadingSessionDraft(
          kind: ReadingSessionKind.physical,
          key: 's-1',
          accumulatedSeconds: 45,
          isPlaying: false,
        );

        expect(draft.computeElapsedSeconds(), 45);
      },
    );

    test('computeElapsedSeconds returns accumulatedSeconds when isPlaying is false even with startedAt', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final draft = ReadingSessionDraft(
        kind: ReadingSessionKind.physical,
        key: 's-1',
        startedAtMillis: now - 30000,
        accumulatedSeconds: 20,
        isPlaying: false,
      );

      expect(draft.computeElapsedSeconds(), 20);
    });

    test('computeElapsedSeconds calculates live delta when playing', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final draft = ReadingSessionDraft(
        kind: ReadingSessionKind.physical,
        key: 's-1',
        startedAtMillis: now - 15000, // 15 seconds ago
        accumulatedSeconds: 10,
        isPlaying: true,
      );

      final elapsed = draft.computeElapsedSeconds();
      // Should be roughly 10 + 15 = 25 seconds (allow 1s tolerance)
      expect(elapsed, inInclusiveRange(24, 26));
    });

    test('copyWith updates fields correctly', () {
      const draft = ReadingSessionDraft(
        kind: ReadingSessionKind.physical,
        key: 's-1',
        startedAtMillis: 1000,
        accumulatedSeconds: 10,
        isPlaying: true,
        isFocusMode: false,
      );

      final updated = draft.copyWith(accumulatedSeconds: 25, isFocusMode: true);

      expect(updated.accumulatedSeconds, 25);
      expect(updated.isFocusMode, true);
      expect(updated.key, 's-1');
      expect(updated.startedAtMillis, 1000);
      expect(updated.isPlaying, true);
      expect(updated.kind, ReadingSessionKind.physical);
    });
  });
}
