import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';

import '../../domain/entities/complete_schedule_result.dart';
import '../../domain/entities/khatam_archive_detail.dart';
import '../../domain/entities/khatam_archive_pagination.dart';
import '../../domain/entities/khatam_archive_share_summary.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import '../../domain/entities/khatam_schedule_share_summary.dart';
import '../../domain/entities/khatam_schedules_pagination.dart';
import '../../domain/entities/pause_result.dart';
import '../../domain/entities/plan_created_notification.dart';
import '../../domain/entities/reading_session.dart';
import '../../domain/entities/resume_result.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../../domain/services/khatam_widget_data_service.dart';
import '../datasources/khatam_remote_data_source.dart';

@LazySingleton(as: KhatamRepository)
class KhatamRepositoryImpl implements KhatamRepository {
  /// ID rencana aktif terakhir, dipakai agar aksi berikutnya tidak perlu
  /// mencari rencana aktif lagi.
  static const String _activePlanIdKey = 'khatam:active-plan';

  final KhatamRemoteDataSource _remoteDataSource;
  final KhatamWidgetDataService _widgetData;
  final QurafyInMemoryCacheManager _cache;

  final _scheduleCompletedController =
      StreamController<CompleteScheduleResult>.broadcast();
  final _planCancelledController = StreamController<String>.broadcast();
  final _planUpdatedController = StreamController<KhatamPlan>.broadcast();
  final _sessionCreatedController =
      StreamController<ReadingSession>.broadcast();

  KhatamRepositoryImpl(this._remoteDataSource, this._widgetData, this._cache);

  String? get _cachedActivePlanId => _cache.get<String>(_activePlanIdKey);

  void _cacheActivePlanId(String? planId) {
    if (planId == null || planId.isEmpty) {
      _cache.remove(_activePlanIdKey);
    } else {
      _cache.put(_activePlanIdKey, planId);
    }
  }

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
      _cacheActivePlanId(null);
      return null;
    }

    _cacheActivePlanId(result.plan.id);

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
  Future<
    ({
      KhatamPlan plan,
      List<KhatamSchedule> schedules,
      PlanCreatedNotification? firstPlanNotification,
    })
  >
  createPlan(CreatePlanParams params) async {
    final result = await _remoteDataSource.createPlan(params);
    _cacheActivePlanId(result.plan.id);
    _planUpdatedController.add(result.plan);
    return (
      plan: result.plan,
      schedules: result.schedules,
      firstPlanNotification: result.firstPlanNotification,
    );
  }

  @override
  Future<KhatamOverview> getPlanOverview({String? planId}) async {
    String? targetId = planId ?? _cachedActivePlanId;

    if (targetId == null || targetId.isEmpty) {
      final active = await getActivePlan();
      targetId = active?.plan.id;
    }

    if (targetId == null || targetId.isEmpty) {
      throw const ServerException(
        message: 'No active khatam plan found.',
        code: 'KHATAM_PLAN_NOT_FOUND',
      );
    }

    _cacheActivePlanId(targetId);
    try {
      final overview = await _remoteDataSource.getPlanOverview(targetId);
      await _widgetData.sync(overview);
      return overview;
    } on ServerException catch (error) {
      // Plan id bisa usang (mis. dibatalkan di perangkat/perangkat lain).
      // Bersihkan cache supaya muat ulang berikutnya memakai plan aktif baru,
      // bukan mengulang 404 dengan id lama.
      if (error.code == 'KHATAM_PLAN_NOT_FOUND' ||
          error.code == 'KHATAM_NO_ACTIVE_PLAN') {
        _cacheActivePlanId(null);
      }
      rethrow;
    }
  }

  @override
  Future<KhatamSchedulesPagination> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
    String status = 'all',
    String? from,
  }) {
    return _remoteDataSource.getPlanSchedules(
      planId,
      page: page,
      limit: limit,
      status: status,
      from: from,
    );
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
  Future<KhatamPlan> regeneratePlan(
    String planId,
    String targetDate,
    String operation,
  ) async {
    final plan = await _remoteDataSource.regeneratePlan(
      planId,
      targetDate,
      operation,
    );
    _planUpdatedController.add(plan);
    return plan;
  }

  @override
  Future<PauseResult> pausePlan(PausePlanParams params) async {
    final result = await _remoteDataSource.pausePlan(params);
    _cacheActivePlanId(result.plan.id);

    // Rencana tetap `active` selama dijeda, jadi stream ini satu-satunya cara
    // layar lain (Home) tahu keadaannya berubah. Tanpa ini, kartu bacaan di
    // Home masih menawarkan mulai membaca padahal sedang dijeda.
    _planUpdatedController.add(result.plan);
    return result;
  }

  @override
  Future<ResumeResult> resumePlan(ResumePlanParams params) async {
    final result = await _remoteDataSource.resumePlan(params);
    _cacheActivePlanId(result.plan.id);
    _planUpdatedController.add(result.plan);
    return result;
  }

  @override
  Future<void> cancelPlan(String planId) async {
    await _remoteDataSource.cancelPlan(planId);
    _cacheActivePlanId(null);
    await _widgetData.clear();
    _planCancelledController.add(planId);
  }

  @override
  Future<KhatamArchivePagination> getKhatamArchives({
    required int page,
    int limit = 10,
  }) {
    return _remoteDataSource.getKhatamArchives(page: page, limit: limit);
  }

  @override
  Future<KhatamArchiveDetail> getKhatamArchive(String planId) {
    return _remoteDataSource.getKhatamArchive(planId);
  }

  @override
  Future<List<int>> exportKhatamArchives() {
    return _remoteDataSource.exportKhatamArchives();
  }

  @override
  Future<KhatamArchiveShareSummary> getKhatamArchiveShareSummary(
    String planId,
  ) {
    return _remoteDataSource.getKhatamArchiveShareSummary(planId);
  }

  @override
  Future<KhatamScheduleShareSummary> getScheduleShareSummary(
    String scheduleId,
  ) {
    return _remoteDataSource.getScheduleShareSummary(scheduleId);
  }

  @override
  void clearCache() => _cacheActivePlanId(null);
}
