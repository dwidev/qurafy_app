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

  // In-memory cache for active plan and overview
  ({
    KhatamPlan plan,
    KhatamSchedule? currentSchedule,
    KhatamOverview? overview,
    KhatamProgress? progress,
  })?
  _cachedActivePlan;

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
    _cachedActivePlan = null;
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

    final today = overview.todaySchedule;
    final updatedToday = (today != null && today.id == result.scheduleId)
        ? today.copyWith(status: result.status)
        : today;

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
      progressPercentage: result.progress.percentCompleted.toDouble(),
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

    // 2. Update _cachedActivePlan
    final current = _cachedActivePlan;
    if (current != null) {
      final currentSched = current.currentSchedule;
      final updatedSchedule = currentSched?.id == result.scheduleId
          ? currentSched?.copyWith(status: result.status)
          : currentSched;

      final currentOverview = current.overview;
      final updatedOverview = _cachedOverviews.containsKey(current.plan.id)
          ? _cachedOverviews[current.plan.id]
          : (currentOverview != null
                ? _updateOverviewWithResult(currentOverview, result)
                : null);

      _cachedActivePlan = (
        plan: current.plan,
        currentSchedule: updatedSchedule,
        overview: updatedOverview,
        progress: result.progress,
      );
    }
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
    final cached = _cachedActivePlan;
    if (!forceRefresh && cached != null) {
      return (
        plan: cached.plan,
        currentSchedule: cached.currentSchedule,
        progress: cached.progress,
      );
    }

    final result = await _remoteDataSource.getActivePlan();
    if (result == null) {
      _cachedActivePlan = null;
      return null;
    }

    _cachedActivePlan = (
      plan: result.plan,
      currentSchedule: result.currentSchedule,
      overview: null,
      progress: result.progress,
    );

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
    _planUpdatedController.add(result.plan);
    return (plan: result.plan, schedules: result.schedules);
  }

  @override
  Future<KhatamOverview> getPlanOverview(
    String planId, {
    bool forceRefresh = false,
  }) async {
    final cached = _cachedOverviews[planId];
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final overview = await _remoteDataSource.getPlanOverview(planId);
    _cachedOverviews[planId] = overview;

    final current = _cachedActivePlan;
    if (current != null && current.plan.id == planId) {
      _cachedActivePlan = (
        plan: overview.plan ?? current.plan,
        currentSchedule: overview.todaySchedule ?? current.currentSchedule,
        overview: overview,
        progress: current.progress,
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
    final result = _remoteDataSource.createReadingSession(params);
    return result;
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
