import 'package:equatable/equatable.dart';

import 'khatam_progress.dart';

class CompleteScheduleResult extends Equatable {
  final String scheduleId;
  final String status;
  final bool isPlanCompleted;
  final KhatamProgress progress;

  const CompleteScheduleResult({
    required this.scheduleId,
    required this.status,
    required this.isPlanCompleted,
    required this.progress,
  });

  @override
  List<Object?> get props => [scheduleId, status, isPlanCompleted, progress];
}
