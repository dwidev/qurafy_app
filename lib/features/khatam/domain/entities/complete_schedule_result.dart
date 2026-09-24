import 'package:equatable/equatable.dart';

import 'khatam_progress.dart';
import 'schedule_reflection.dart';

class CompleteScheduleResult extends Equatable {
  final String scheduleId;
  final String status;
  final bool isPlanCompleted;
  final KhatamProgress progress;
  final ScheduleReflection? reflection;

  const CompleteScheduleResult({
    required this.scheduleId,
    required this.status,
    required this.isPlanCompleted,
    required this.progress,
    this.reflection,
  });

  @override
  List<Object?> get props => [
    scheduleId,
    status,
    isPlanCompleted,
    progress,
    reflection,
  ];
}
