import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/milestone/data/models/milestone_overlay_model.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';

void main() {
  group('MilestoneOverlayModel', () {
    test('parses the overlay block from a session response', () {
      final overlay = MilestoneOverlayModel.tryFromJson({
        'newlyUnlocked': ['streak_10', 'unknown_code'],
        'juzCompleted': 6,
        'schedulesCompleted': 12,
        'khatamCount': 1,
        'longestStreakDays': 30,
      });

      expect(overlay, isNotNull);
      expect(overlay!.newlyUnlocked, ['streak_10', 'unknown_code']);
      expect(overlay.hasUnlocked, isTrue);
      expect(overlay.juzCompleted, 6);
      expect(overlay.schedulesCompleted, 12);
      expect(overlay.khatamCount, 1);
      expect(overlay.longestStreakDays, 30);
    });

    test('missing block is null, not an empty overlay', () {
      expect(MilestoneOverlayModel.tryFromJson(null), isNull);
    });
  });

  group('milestoneTrophyByCode', () {
    test('resolves codes used by newlyUnlocked', () {
      expect(milestoneTrophyByCode('juz_1')?.title, '1 juz');
      expect(milestoneTrophyByCode('activity_1')?.title, '1 jadwal');
      expect(milestoneTrophyByCode('khatam_1')?.title, 'Khatam ke-1');
      expect(milestoneTrophyByCode('streak_10')?.title, '10 hari streak');
      expect(milestoneTrophyByCode('dawn_guard')?.isSpecial, isTrue);
    });

    test('unknown code is ignored so a newer server badge cannot crash', () {
      expect(milestoneTrophyByCode('future_badge'), isNull);
    });
  });
}
