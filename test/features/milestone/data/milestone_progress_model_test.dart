import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/milestone/data/models/milestone_progress_model.dart';

void main() {
  test('MilestoneProgressModel parses GET /milestones payload', () {
    final progress = MilestoneProgressModel.fromJson({
      'juzCompleted': 8,
      'completedJuz': [1, 2, 3, 4, 5, 6, 7, 8],
      'schedulesCompleted': 42,
      'khatamCount': 1,
      'longestStreakDays': 30,
      'specialUnlocked': [
        {'code': 'pioneer_qurafy', 'unlockedAt': '2026-01-14T03:00:00Z'},
        {'code': 'dawn_guard'},
      ],
    });

    expect(progress.juzCompleted, 8);
    expect(progress.completedJuz, [1, 2, 3, 4, 5, 6, 7, 8]);
    expect(progress.schedulesCompleted, 42);
    expect(progress.khatamCount, 1);
    expect(progress.longestStreakDays, 30);
    expect(progress.unlockedSpecialCodes, {'pioneer_qurafy', 'dawn_guard'});
    expect(progress.specialUnlocked.first.unlockedAt, isNotNull);
  });

  test('payload tanpa koleksi langka tetap aman', () {
    final progress = MilestoneProgressModel.fromJson(const {});

    expect(progress.juzCompleted, 0);
    expect(progress.specialUnlocked, isEmpty);
    expect(progress.unlockedSpecialCodes, isEmpty);
  });
}
