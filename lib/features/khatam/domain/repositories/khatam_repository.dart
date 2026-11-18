import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';

import '../entities/complete_schedule_result.dart';
import '../entities/khatam_archive_detail.dart';
import '../entities/khatam_archive_pagination.dart';
import '../entities/khatam_archive_share_summary.dart';
import '../entities/khatam_overview.dart';
import '../entities/khatam_plan.dart';
import '../entities/khatam_schedule.dart';
import '../entities/khatam_schedule_share_summary.dart';
import '../entities/khatam_schedules_pagination.dart';
import '../entities/pause_reason.dart';
import '../entities/pause_result.dart';
import '../entities/plan_created_notification.dart';
import '../../../quran/domain/entities/position.dart';
import '../entities/reading_session.dart';
import '../entities/reading_source.dart';
import '../entities/resume_result.dart';
import '../entities/schedule_reflection.dart';

class CreatePlanParams {
  final String name;
  final String startDate; // YYYY-MM-DD
  final String targetDate; // YYYY-MM-DD
  final Position startPosition;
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
  final Position endPosition;
  final String endedAt; // ISO 8601
  final int durationSeconds;
  final String? requestId;
  final ScheduleReflection? reflection;

  /// `app` bila bacaan tercatat dari aplikasi, `physical` bila dari mushaf
  /// fisik dan aplikasi hanya mencatat timer (`docs/api-contract.md` §3.12).
  final ReadingSource readingSource;

  const CompleteScheduleParams({
    required this.scheduleId,
    required this.endPosition,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    this.reflection,
    this.readingSource = ReadingSource.app,
  });
}

class CreateReadingSessionParams {
  final String scheduleId;
  final Position startPosition;
  final Position endPosition;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final String? requestId;

  /// `app` atau `physical` (`docs/api-contract.md` §3.10).
  final ReadingSource readingSource;

  const CreateReadingSessionParams({
    required this.scheduleId,
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    this.readingSource = ReadingSource.app,
  });
}

class PausePlanParams {
  final String planId;

  /// Tanggal selesai jeda (inklusif). Dikirim ke server sebagai `YYYY-MM-DD`.
  final DateTime endDate;

  /// Alasan menjeda. Opsional; [reasonNote] hanya sah bila [reason] terisi.
  final PauseReason? reason;
  final String? reasonNote;

  /// Satu id untuk seluruh percobaan aksi yang sama, supaya retry tidak
  /// memakan kuota jeda dua kali.
  final String? requestId;

  const PausePlanParams({
    required this.planId,
    required this.endDate,
    this.reason,
    this.reasonNote,
    this.requestId,
  });
}

class ResumePlanParams {
  final String planId;
  final String? requestId;

  const ResumePlanParams({required this.planId, this.requestId});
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
  Future<
    ({
      KhatamPlan plan,
      List<KhatamSchedule> schedules,
      PlanCreatedNotification? firstPlanNotification,
    })
  >
  createPlan(CreatePlanParams params);
  Future<KhatamOverview> getPlanOverview({String? planId});
  Future<KhatamSchedulesPagination> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
    String status = 'all',
    String? from,
  });
  Future<CompleteScheduleResult> completeSchedule(
    CompleteScheduleParams params,
  );
  Future<ReadingSession> createReadingSession(
    CreateReadingSessionParams params,
  );
  Future<List<ReadingSession>> getScheduleSessions(String scheduleId);
  Future<KhatamPlan> regeneratePlan(
    String planId,
    String targetDate,
    String operation,
  );
  Future<PauseResult> pausePlan(PausePlanParams params);
  Future<ResumeResult> resumePlan(ResumePlanParams params);
  Future<void> cancelPlan(String planId);
  Future<KhatamArchivePagination> getKhatamArchives({
    required int page,
    int limit = 10,
  });
  Future<KhatamArchiveDetail> getKhatamArchive(String planId);
  Future<List<int>> exportKhatamArchives();
  Future<KhatamArchiveShareSummary> getKhatamArchiveShareSummary(String planId);

  /// `GET /tracker/khatam/schedules/:id/share` — ringkasan satu jadwal untuk
  /// kartu bagikan (§3.19).
  Future<KhatamScheduleShareSummary> getScheduleShareSummary(String scheduleId);

  void clearCache();
}
