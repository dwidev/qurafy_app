import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';

import '../entities/complete_schedule_result.dart';
import '../entities/khatam_overview.dart';
import '../entities/khatam_plan.dart';
import '../entities/khatam_schedule.dart';
import '../entities/khatam_schedules_pagination.dart';
import '../entities/reading_position.dart';
import '../entities/reading_session.dart';
import '../entities/schedule_reflection.dart';

class CreatePlanParams {
  final String name;
  final String startDate; // YYYY-MM-DD
  final String targetDate; // YYYY-MM-DD
  final ReadingPosition startPosition;
  final String startSource;

  const CreatePlanParams({
    required this.name,
    required this.startDate,
    required this.targetDate,
    required this.startPosition,
    this.startSource = 'manual',
  });
}

class CompleteScheduleParams {
  final String scheduleId;
  final ReadingPosition endPosition;
  final String endedAt; // ISO 8601
  final int durationSeconds;
  final String? requestId;
  final ScheduleReflection? reflection;

  const CompleteScheduleParams({
    required this.scheduleId,
    required this.endPosition,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    this.reflection,
  });
}

class CreateReadingSessionParams {
  final String scheduleId;
  final ReadingPosition startPosition;
  final ReadingPosition endPosition;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final String? requestId;

  const CreateReadingSessionParams({
    required this.scheduleId,
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
  });
}

abstract class KhatamRepository {
  Stream<CompleteScheduleResult> get onScheduleCompleted;
  Stream<String> get onPlanCancelled;
  Stream<KhatamPlan> get onPlanUpdated;
  Stream<ReadingSession> get onSessionCreated;

  Future<
    ({
      KhatamPlan plan,
      KhatamSchedule? currentSchedule,
      KhatamProgress? progress,
    })?
  >
  getActivePlan({bool forceRefresh = false});
  Future<KhatamSchedule?> getTodaySchedule();
  Future<({KhatamPlan plan, List<KhatamSchedule> schedules})> createPlan(
    CreatePlanParams params,
  );
  Future<KhatamOverview> getPlanOverview({String? planId});
  Future<KhatamSchedulesPagination> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
    String status = 'all',
  });
  Future<CompleteScheduleResult> completeSchedule(
    CompleteScheduleParams params,
  );
  Future<ReadingSession> createReadingSession(
    CreateReadingSessionParams params,
  );
  Future<List<ReadingSession>> getScheduleSessions(String scheduleId);
  Future<KhatamPlan> regeneratePlan(String planId, String targetDate);
  Future<void> cancelPlan(String planId);
  void clearCache();
}
