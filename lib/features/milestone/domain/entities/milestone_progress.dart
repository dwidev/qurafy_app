import 'package:equatable/equatable.dart';

/// Snapshot milestone seumur hidup dari `GET /api/v1/milestones` (§13.2).
///
/// Backend hanya mengirim angka progres dan kode koleksi langka; katalog,
/// judul, tier, dan bentuk lencana tetap milik aplikasi.
class MilestoneProgress extends Equatable {
  final int juzCompleted;
  final List<int> completedJuz;
  final int schedulesCompleted;
  final int khatamCount;

  /// Rekor hari streak, bukan streak saat ini (contract §13.2).
  final int longestStreakDays;
  final List<SpecialMilestone> specialUnlocked;

  const MilestoneProgress({
    this.juzCompleted = 0,
    this.completedJuz = const [],
    this.schedulesCompleted = 0,
    this.khatamCount = 0,
    this.longestStreakDays = 0,
    this.specialUnlocked = const [],
  });

  Set<String> get unlockedSpecialCodes => {
    for (final special in specialUnlocked) special.code,
  };

  @override
  List<Object?> get props => [
    juzCompleted,
    completedJuz,
    schedulesCompleted,
    khatamCount,
    longestStreakDays,
    specialUnlocked,
  ];
}

/// Satu lencana koleksi langka yang sudah terbuka permanen.
class SpecialMilestone extends Equatable {
  final String code;
  final DateTime? unlockedAt;

  const SpecialMilestone({required this.code, this.unlockedAt});

  @override
  List<Object?> get props => [code, unlockedAt];
}
