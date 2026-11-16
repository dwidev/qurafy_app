import '../../domain/entities/milestone_overlay.dart';

class MilestoneOverlayModel extends MilestoneOverlay {
  const MilestoneOverlayModel({
    super.newlyUnlocked,
    super.juzCompleted,
    super.schedulesCompleted,
    super.khatamCount,
    super.longestStreakDays,
  });

  /// `null` bila blok tidak dikirim (mis. domain milestone belum terpasang di
  /// server), sehingga pemanggil bisa membedakan "tidak ada kabar" dari
  /// "tidak ada lencana baru".
  static MilestoneOverlayModel? tryFromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;

    return MilestoneOverlayModel(
      newlyUnlocked: (json['newlyUnlocked'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      juzCompleted: (json['juzCompleted'] as num?)?.toInt() ?? 0,
      schedulesCompleted: (json['schedulesCompleted'] as num?)?.toInt() ?? 0,
      khatamCount: (json['khatamCount'] as num?)?.toInt() ?? 0,
      longestStreakDays: (json['longestStreakDays'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'newlyUnlocked': newlyUnlocked,
      'juzCompleted': juzCompleted,
      'schedulesCompleted': schedulesCompleted,
      'khatamCount': khatamCount,
      'longestStreakDays': longestStreakDays,
    };
  }
}
