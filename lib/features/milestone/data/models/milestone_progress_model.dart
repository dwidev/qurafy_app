import '../../domain/entities/milestone_progress.dart';

class MilestoneProgressModel extends MilestoneProgress {
  const MilestoneProgressModel({
    super.juzCompleted,
    super.completedJuz,
    super.schedulesCompleted,
    super.khatamCount,
    super.longestStreakDays,
    super.specialUnlocked,
  });

  factory MilestoneProgressModel.fromJson(Map<String, dynamic> json) {
    final rawJuz = json['completedJuz'] as List<dynamic>? ?? const [];
    final rawSpecial = json['specialUnlocked'] as List<dynamic>? ?? const [];

    return MilestoneProgressModel(
      juzCompleted: (json['juzCompleted'] as num?)?.toInt() ?? 0,
      completedJuz: rawJuz
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(growable: false),
      schedulesCompleted: (json['schedulesCompleted'] as num?)?.toInt() ?? 0,
      khatamCount: (json['khatamCount'] as num?)?.toInt() ?? 0,
      longestStreakDays: (json['longestStreakDays'] as num?)?.toInt() ?? 0,
      specialUnlocked: rawSpecial
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => SpecialMilestone(
              code: e['code'] as String? ?? '',
              unlockedAt: DateTime.tryParse(e['unlockedAt'] as String? ?? ''),
            ),
          )
          .where((e) => e.code.isNotEmpty)
          .toList(growable: false),
    );
  }
}
