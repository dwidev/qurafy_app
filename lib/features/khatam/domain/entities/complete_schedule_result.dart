import 'package:equatable/equatable.dart';

import '../../../milestone/domain/entities/milestone_overlay.dart';
import 'khatam_progress.dart';
import 'schedule_reflection.dart';

class CompleteScheduleResult extends Equatable {
  final String scheduleId;
  final String status;
  final bool isPlanCompleted;
  final KhatamProgress progress;
  final ScheduleReflection? reflection;

  /// Lencana yang baru terbuka karena jadwal ini tuntas (contract §3.12,
  /// §13.3). `null` bila server tidak mengirim blok `milestone`.
  final MilestoneOverlay? milestone;

  const CompleteScheduleResult({
    required this.scheduleId,
    required this.status,
    required this.isPlanCompleted,
    required this.progress,
    this.reflection,
    this.milestone,
  });

  @override
  List<Object?> get props => [
    scheduleId,
    status,
    isPlanCompleted,
    progress,
    reflection,
    milestone,
  ];
}
