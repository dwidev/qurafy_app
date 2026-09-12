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

  const KhatamRepositoryImpl(this._remoteDataSource);

  @override
  Stream<CompleteScheduleResult> get onScheduleCompleted =>
      _remoteDataSource.onScheduleCompleted;

  @override
  Stream<String> get onPlanCancelled => _remoteDataSource.onPlanCancelled;

  @override
  Stream<KhatamPlan> get onPlanUpdated => _remoteDataSource.onPlanUpdated;

  @override
  Future<
    ({
      KhatamPlan plan,
      KhatamSchedule? currentSchedule,
      KhatamOverview? overview,
    })?
  >
  getActivePlan({bool forceRefresh = false}) {
    return _remoteDataSource.getActivePlan(forceRefresh: forceRefresh);
  }

  @override
  Future<KhatamSchedule?> getTodaySchedule() {
    return _remoteDataSource.getTodaySchedule();
  }

  @override
  Future<({KhatamPlan plan, List<KhatamSchedule> schedules})> createPlan(
    CreatePlanParams params,
  ) {
    return _remoteDataSource.createPlan(params);
  }

  @override
  Future<KhatamOverview> getPlanOverview(
    String planId, {
    bool forceRefresh = false,
  }) {
    return _remoteDataSource.getPlanOverview(
      planId,
      forceRefresh: forceRefresh,
    );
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
  ) {
    return _remoteDataSource.completeSchedule(params);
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
  Future<KhatamPlan> regeneratePlan(String planId, String targetDate) {
    return _remoteDataSource.regeneratePlan(planId, targetDate);
  }

  @override
  Future<void> cancelPlan(String planId) {
    return _remoteDataSource.cancelPlan(planId);
  }

  @override
  void clearCache() {
    _remoteDataSource.clearCache();
  }
}
