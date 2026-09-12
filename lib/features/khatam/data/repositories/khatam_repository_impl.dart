import 'dart:async';

import 'package:injectable/injectable.dart';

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

  // In-memory cache for active plan and overview
  ({
    KhatamPlan plan,
    KhatamSchedule? currentSchedule,
    KhatamOverview? overview,
  })?
  _cachedPlan;

  final Map<String, KhatamOverview> _cachedOverviews = {};

  KhatamRepositoryImpl(this._remoteDataSource);

  @override
  Stream<CompleteScheduleResult> get onScheduleCompleted =>
      _scheduleCompletedController.stream;

  @override
  Stream<String> get onPlanCancelled => _planCancelledController.stream;

  @override
  Stream<KhatamPlan> get onPlanUpdated => _planUpdatedController.stream;

  @override
  void clearCache() {
    _cachedPlan = null;
    _cachedOverviews.clear();
  }

  KhatamOverview _updateOverviewWithResult(
    KhatamOverview overview,
    CompleteScheduleResult result,
  ) {
    final updatedSchedules = overview.schedules.map((s) {
      if (s.id == result.scheduleId) {
        return s.copyWith(status: result.status);
      }
      return s;
    }).toList();

    final updatedToday = overview.todaySchedule?.id == result.scheduleId
        ? overview.todaySchedule?.copyWith(status: result.status)
        : overview.todaySchedule;

    final updatedConsistency = overview.consistency.map((c) {
      if (c.status == 'today' || c.status == 'pending') {
        return c.copyWith(status: 'completed');
      }
      return c;
    }).toList();

    return overview.copyWith(
      plan: overview.plan?.copyWith(
        status: result.isPlanCompleted ? 'completed' : overview.plan?.status,
      ),
      todaySchedule: updatedToday,
      schedules: updatedSchedules,
      consistency: updatedConsistency,
      exactDaysDone: result.progress.exactDaysDone,
      completedDays: result.progress.exactDaysDone,
      remainingDays: result.progress.daysRemaining,
      streakDays: result.progress.streak,
      progressPercentage: result.progress.percentCompleted,
    );
  }

  void _updateCachedDataOnComplete(CompleteScheduleResult result) {
    // 1. Update _cachedOverviews
    for (final entry in _cachedOverviews.entries.toList()) {
      _cachedOverviews[entry.key] = _updateOverviewWithResult(
        entry.value,
        result,
      );
    }

    // 2. Update _cachedPlan
    final current = _cachedPlan;
    if (current != null) {
      final updatedSchedule = current.currentSchedule?.id == result.scheduleId
          ? current.currentSchedule?.copyWith(status: result.status)
          : current.currentSchedule;

      final updatedOverview = _cachedOverviews.containsKey(current.plan.id)
          ? _cachedOverviews[current.plan.id]
          : _updateOverviewWithResult(current.overview!, result);

      _cachedPlan = (
        plan: current.plan,
        currentSchedule: updatedSchedule,
        overview: updatedOverview,
      );
    }
  }

  @override
  Future<
    ({
      KhatamPlan plan,
      KhatamSchedule? currentSchedule,
      KhatamOverview? overview,
    })?
  >
  getActivePlan({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedPlan != null) {
      return _cachedPlan;
    }

    final result = await _remoteDataSource.getActivePlan();
    if (result == null) {
      _cachedPlan = null;
      return null;
    }

    final overview = _cachedOverviews[result.plan.id];
    final activeData = (
      plan: result.plan,
      currentSchedule: result.currentSchedule,
      overview: overview,
    );
    _cachedPlan = activeData;
    return activeData;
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
    _cachedPlan = (
      plan: result.plan,
      currentSchedule: result.schedules.isNotEmpty
          ? result.schedules.first
          : null,
      overview: null,
    );
    _cachedOverviews.clear();

    _planUpdatedController.add(result.plan);
    return (plan: result.plan, schedules: result.schedules);
  }

  @override
  Future<KhatamOverview> getPlanOverview(
    String planId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedOverviews.containsKey(planId)) {
      return _cachedOverviews[planId]!;
    }

    final overview = await _remoteDataSource.getPlanOverview(planId);
    _cachedOverviews[planId] = overview;

    final cache = _cachedPlan;
    if (cache != null && cache.plan.id == planId) {
      _cachedPlan = (
        plan: overview.plan ?? cache.plan,
        currentSchedule: overview.todaySchedule ?? cache.currentSchedule,
        overview: overview,
      );
    }

    return overview;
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
    _updateCachedDataOnComplete(result);
    _scheduleCompletedController.add(result);
    return result;
  }

  @override
  Future<ReadingSession> createReadingSession(
    CreateReadingSessionParams params,
  ) {
    return _remoteDataSource.createReadingSession(params);
  }

  @override
  Future<List<ReadingSession>> getScheduleSessions(String scheduleId) {
    return _remoteDataSource.getScheduleSessions(scheduleId);
  }

  @override
  Future<KhatamPlan> regeneratePlan(String planId, String targetDate) async {
    final plan = await _remoteDataSource.regeneratePlan(planId, targetDate);
    clearCache();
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
