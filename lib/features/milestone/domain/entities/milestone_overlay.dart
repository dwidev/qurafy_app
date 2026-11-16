import 'package:equatable/equatable.dart';

/// Blok `milestone` pada response sesi khatam personal.
///
/// Acuan: `docs/api-contract.md` §3.10, §3.12, dan §13.3. `newlyUnlocked`
/// hanya memuat kode lencana yang terbuka **karena aksi ini**; replay
/// `requestId` mengirim array kosong sehingga overlay tidak tampil dua kali.
class MilestoneOverlay extends Equatable {
  final List<String> newlyUnlocked;
  final int juzCompleted;
  final int schedulesCompleted;
  final int khatamCount;
  final int longestStreakDays;

  const MilestoneOverlay({
    this.newlyUnlocked = const [],
    this.juzCompleted = 0,
    this.schedulesCompleted = 0,
    this.khatamCount = 0,
    this.longestStreakDays = 0,
  });

  bool get hasUnlocked => newlyUnlocked.isNotEmpty;

  @override
  List<Object?> get props => [
    newlyUnlocked,
    juzCompleted,
    schedulesCompleted,
    khatamCount,
    longestStreakDays,
  ];
}
