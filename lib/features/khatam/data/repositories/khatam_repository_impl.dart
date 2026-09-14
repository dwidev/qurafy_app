import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';

import '../../domain/entities/complete_schedule_result.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/reading_session.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../datasources/khatam_remote_data_source.dart';

@LazySingleton(as: KhatamRepository)
class KhatamRepositoryImpl implements KhatamRepository {
  final KhatamRemoteDataSource _remoteDataSource;

  final StreamController<CompleteScheduleResult> _scheduleCompletedController =
      StreamController<CompleteScheduleResult>.broadcast();
  final StreamController<String> _planCancelledController =
      StreamController<String>.broadcast();
  final StreamController<KhatamPlan> _planUpdatedController =
      StreamController<KhatamPlan>.broadcast();
  final StreamController<ReadingSession> _sessionCreatedController =
      StreamController<ReadingSession>.broadcast();

  // In-memory cache for active planId
  String? _cachedActivePlanId;

  KhatamRepositoryImpl(this._remoteDataSource);

  @override
  Stream<CompleteScheduleResult> get onScheduleCompleted =>
      _scheduleCompletedController.stream;

  @override
  Stream<String> get onPlanCancelled => _planCancelledController.stream;

  @override
  Stream<KhatamPlan> get onPlanUpdated => _planUpdatedController.stream;

  @override
  Stream<ReadingSession> get onSessionCreated =>
      _sessionCreatedController.stream;

  @override
  void clearCache() {
    _cachedActivePlanId = null;
  }

  @override
  Future<
    ({
      KhatamPlan plan,
      KhatamSchedule? currentSchedule,
      KhatamProgress? progress,
    })?
  >
  getActivePlan({bool forceRefresh = false}) async {
    final result = await _remoteDataSource.getActivePlan();
    if (result == null) {
      _cachedActivePlanId = null;
      return null;
    }

    _cachedActivePlanId = result.plan.id;

    return (
      plan: result.plan,
      currentSchedule: result.currentSchedule,
      progress: result.progress,
    );
  }

  @override
  Future<KhatamSchedule?> getTodaySchedule() {
    return _remoteDataSource.getTodaySchedule();
  }

  @override
  Future<({KhatamPlan plan, List<KhatamSchedule> schedules})> createPlan(
    CreatePlanParams params,
  ) async {
    final result = await _remoteDataSource.createPlan(params);
    _cachedActivePlanId = result.plan.id;
    _planUpdatedController.add(result.plan);
    return (plan: result.plan, schedules: result.schedules);
  }

  @override
  Future<KhatamOverview> getPlanOverview({String? planId}) async {
    String? targetId = planId ?? _cachedActivePlanId;

    if (targetId == null || targetId.isEmpty) {
      final active = await getActivePlan();
      targetId = active?.plan.id;
    }

    if (targetId == null || targetId.isEmpty) {
      throw Exception('Tidak ada target khatam aktif yang ditemukan.');
    }

    _cachedActivePlanId = targetId;
    return _remoteDataSource.getPlanOverview(targetId);
  }

  @override
  Future<List<KhatamSchedule>> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
  }) {
    return _remoteDataSource.getPlanSchedules(planId, page: page, limit: limit);
  }

  @override
  Future<CompleteScheduleResult> completeSchedule(
    CompleteScheduleParams params,
  ) async {
    final result = await _remoteDataSource.completeSchedule(params);
    _scheduleCompletedController.add(result);
    return result;
  }

  @override
  Future<ReadingSession> createReadingSession(
    CreateReadingSessionParams params,
  ) async {
    final result = await _remoteDataSource.createReadingSession(params);
    _sessionCreatedController.add(result);
    return result;
  }

  @override
  Future<List<ReadingSession>> getScheduleSessions(String scheduleId) {
    return _remoteDataSource.getScheduleSessions(scheduleId);
  }

  @override
  Future<KhatamPlan> regeneratePlan(String planId, String targetDate) async {
    final plan = await _remoteDataSource.regeneratePlan(planId, targetDate);
    _cachedActivePlanId = plan.id;
    _planUpdatedController.add(plan);
    return plan;
  }

  @override
  Future<void> cancelPlan(String planId) async {
    await _remoteDataSource.cancelPlan(planId);
    clearCache();
    _planCancelledController.add(planId);
  }
}
