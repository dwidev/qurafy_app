import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/complete_schedule_result.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../models/complete_schedule_result_model.dart';
import '../models/khatam_overview_model.dart';
import '../models/khatam_plan_model.dart';
import '../models/khatam_schedule_model.dart';
import '../models/reading_position_model.dart';
import '../models/reading_session_model.dart';

abstract class KhatamRemoteDataSource {
  Stream<CompleteScheduleResult> get onScheduleCompleted;
  Stream<String> get onPlanCancelled;
  Stream<KhatamPlan> get onPlanUpdated;

  Future<
    ({
      KhatamPlanModel plan,
      KhatamScheduleModel? currentSchedule,
      KhatamOverviewModel? overview,
    })?
  >
  getActivePlan({bool forceRefresh = false});
  Future<KhatamScheduleModel?> getTodaySchedule();
  Future<({KhatamPlanModel plan, List<KhatamScheduleModel> schedules})>
  createPlan(CreatePlanParams params);
  Future<KhatamOverviewModel> getPlanOverview(
    String planId, {
    bool forceRefresh = false,
  });
  Future<List<KhatamScheduleModel>> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
  });
  Future<CompleteScheduleResultModel> completeSchedule(
    CompleteScheduleParams params,
  );
  Future<ReadingSessionModel> createReadingSession(
    CreateReadingSessionParams params,
  );
  Future<List<ReadingSessionModel>> getScheduleSessions(String scheduleId);
  Future<KhatamPlanModel> regeneratePlan(String planId, String targetDate);
  Future<void> cancelPlan(String planId);
  void clearCache();
}

@LazySingleton(as: KhatamRemoteDataSource)
class KhatamRemoteDataSourceImpl implements KhatamRemoteDataSource {
  final DioClient _client;

  final StreamController<CompleteScheduleResult> _scheduleCompletedController =
      StreamController<CompleteScheduleResult>.broadcast();
  final StreamController<String> _planCancelledController =
      StreamController<String>.broadcast();
  final StreamController<KhatamPlan> _planUpdatedController =
      StreamController<KhatamPlan>.broadcast();

  @override
  Stream<CompleteScheduleResult> get onScheduleCompleted =>
      _scheduleCompletedController.stream;

  @override
  Stream<String> get onPlanCancelled => _planCancelledController.stream;

  @override
  Stream<KhatamPlan> get onPlanUpdated => _planUpdatedController.stream;

  // In-memory cache to prevent redundant API hits across navigation
  ({
    KhatamPlanModel plan,
    KhatamScheduleModel? currentSchedule,
    KhatamOverviewModel? overview,
  })?
  _cachedActivePlan;

  final Map<String, KhatamOverviewModel> _cachedOverviews = {};

  KhatamRemoteDataSourceImpl(this._client);

  @override
  void clearCache() {
    _cachedActivePlan = null;
    _cachedOverviews.clear();
  }

  void _updateCachedDataOnComplete(CompleteScheduleResultModel result) {
    // 1. Update _cachedOverviews
    for (final entry in _cachedOverviews.entries.toList()) {
      final planId = entry.key;
      final overview = entry.value;

      final updatedSchedules = overview.schedules.map((s) {
        if (s.id == result.scheduleId) {
          return (s is KhatamScheduleModel)
              ? s.copyWith(status: result.status)
              : KhatamScheduleModel(
                  id: s.id,
                  planId: s.planId,
                  dayNumber: s.dayNumber,
                  scheduledDate: s.scheduledDate,
                  startPosition: s.startPosition is ReadingPositionModel
                      ? s.startPosition as ReadingPositionModel
                      : ReadingPositionModel(
                          page: s.startPosition.page,
                          surah: s.startPosition.surah,
                          verse: s.startPosition.verse,
                          juz: s.startPosition.juz,
                          surahName: s.startPosition.surahName,
                        ),
                  endPosition: s.endPosition is ReadingPositionModel
                      ? s.endPosition as ReadingPositionModel
                      : ReadingPositionModel(
                          page: s.endPosition.page,
                          surah: s.endPosition.surah,
                          verse: s.endPosition.verse,
                          juz: s.endPosition.juz,
                          surahName: s.endPosition.surahName,
                        ),
                  status: result.status,
                  verseCount: s.verseCount,
                  estimatedReading: s.estimatedReading,
                  sessionSummary: s.sessionSummary,
                  sessions: s.sessions,
                );
        }
        return s;
      }).toList();

      final updatedToday =
          (overview.todaySchedule != null &&
              overview.todaySchedule!.id == result.scheduleId)
          ? ((overview.todaySchedule is KhatamScheduleModel)
                ? (overview.todaySchedule as KhatamScheduleModel).copyWith(
                    status: result.status,
                  )
                : KhatamScheduleModel(
                    id: overview.todaySchedule!.id,
                    planId: overview.todaySchedule!.planId,
                    dayNumber: overview.todaySchedule!.dayNumber,
                    scheduledDate: overview.todaySchedule!.scheduledDate,
                    startPosition:
                        overview.todaySchedule!.startPosition
                            is ReadingPositionModel
                        ? overview.todaySchedule!.startPosition
                              as ReadingPositionModel
                        : ReadingPositionModel(
                            page: overview.todaySchedule!.startPosition.page,
                            surah: overview.todaySchedule!.startPosition.surah,
                            verse: overview.todaySchedule!.startPosition.verse,
                            juz: overview.todaySchedule!.startPosition.juz,
                            surahName:
                                overview.todaySchedule!.startPosition.surahName,
                          ),
                    endPosition:
                        overview.todaySchedule!.endPosition
                            is ReadingPositionModel
                        ? overview.todaySchedule!.endPosition
                              as ReadingPositionModel
                        : ReadingPositionModel(
                            page: overview.todaySchedule!.endPosition.page,
                            surah: overview.todaySchedule!.endPosition.surah,
                            verse: overview.todaySchedule!.endPosition.verse,
                            juz: overview.todaySchedule!.endPosition.juz,
                            surahName:
                                overview.todaySchedule!.endPosition.surahName,
                          ),
                    status: result.status,
                    verseCount: overview.todaySchedule!.verseCount,
                    estimatedReading: overview.todaySchedule!.estimatedReading,
                    sessionSummary: overview.todaySchedule!.sessionSummary,
                    sessions: overview.todaySchedule!.sessions,
                  ))
          : overview.todaySchedule;

      final updatedConsistency = overview.consistency.map((c) {
        if (c.status == 'today' || c.status == 'pending') {
          return KhatamConsistencyDay(date: c.date, status: 'completed');
        }
        return c;
      }).toList();

      _cachedOverviews[planId] = overview.copyWith(
        plan: overview.plan is KhatamPlanModel
            ? (overview.plan as KhatamPlanModel).copyWith(
                status: result.isPlanCompleted
                    ? 'completed'
                    : overview.plan?.status,
              )
            : overview.plan,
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

    // 2. Update _cachedActivePlan
    if (_cachedActivePlan != null) {
      final current = _cachedActivePlan!;
      final updatedSchedule =
          (current.currentSchedule != null &&
              current.currentSchedule!.id == result.scheduleId)
          ? current.currentSchedule!.copyWith(status: result.status)
          : current.currentSchedule;

      final updatedOverview =
          (current.overview != null &&
              _cachedOverviews.containsKey(current.plan.id))
          ? _cachedOverviews[current.plan.id]
          : current.overview;

      _cachedActivePlan = (
        plan: current.plan,
        currentSchedule: updatedSchedule,
        overview: updatedOverview,
      );
    }
  }

  @override
  Future<
    ({
      KhatamPlanModel plan,
      KhatamScheduleModel? currentSchedule,
      KhatamOverviewModel? overview,
    })?
  >
  getActivePlan({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedActivePlan != null) {
      return _cachedActivePlan;
    }

    try {
      final response = await _client.get(ApiEndpoints.khatamActivePlan);
      final raw = response.data;

      if (raw is Map<String, dynamic>) {
        final data = raw['data'];
        if (data == null || (data is Map && data.isEmpty)) {
          _cachedActivePlan = null;
          return null;
        }

        if (data is Map<String, dynamic>) {
          final planRaw = data['plan'] ?? data;
          final plan = KhatamPlanModel.fromJson(
            planRaw as Map<String, dynamic>,
          );

          KhatamScheduleModel? currentSchedule;
          if (data['currentSchedule'] is Map<String, dynamic>) {
            currentSchedule = KhatamScheduleModel.fromJson(
              data['currentSchedule'] as Map<String, dynamic>,
            );
          } else if (data['todaySchedule'] is Map<String, dynamic>) {
            currentSchedule = KhatamScheduleModel.fromJson(
              data['todaySchedule'] as Map<String, dynamic>,
            );
          }

          final overview = _cachedOverviews[plan.id];

          final result = (
            plan: plan,
            currentSchedule: currentSchedule,
            overview: overview,
          );
          _cachedActivePlan = result;
          return result;
        }
      }
      return null;
    } on ServerException catch (e) {
      if (e.statusCode == 404) {
        _cachedActivePlan = null;
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<KhatamScheduleModel?> getTodaySchedule() async {
    try {
      final response = await _client.get(ApiEndpoints.khatamToday);
      final raw = response.data;

      if (raw is Map<String, dynamic>) {
        final data = raw['data'];
        if (data == null || (data is Map && data.isEmpty)) {
          return null;
        }
        if (data is Map<String, dynamic>) {
          return KhatamScheduleModel.fromJson(data);
        }
      }
      return null;
    } on ServerException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<({KhatamPlanModel plan, List<KhatamScheduleModel> schedules})>
  createPlan(CreatePlanParams params) async {
    final response = await _client.post(
      ApiEndpoints.khatamPlans,
      data: {
        'name': params.name,
        'startDate': params.startDate,
        'targetDate': params.targetDate,
        'startPosition': {
          if (params.startPosition.page != null)
            'page': params.startPosition.page,
          if (params.startPosition.surah != null)
            'surah': params.startPosition.surah,
          if (params.startPosition.verse != null)
            'verse': params.startPosition.verse,
          if (params.startPosition.juz != null) 'juz': params.startPosition.juz,
          if (params.startPosition.surahName != null)
            'surahName': params.startPosition.surahName,
        },
        'startSource': params.startSource,
      },
    );

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final data = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      final plan = KhatamPlanModel.fromJson(
        data['plan'] as Map<String, dynamic>? ?? data,
      );
      final rawSchedules = data['schedules'] as List<dynamic>? ?? [];
      final schedules = rawSchedules
          .whereType<Map<String, dynamic>>()
          .map((e) => KhatamScheduleModel.fromJson(e))
          .toList();

      _cachedActivePlan = (
        plan: plan,
        currentSchedule: schedules.isNotEmpty ? schedules.first : null,
        overview: null,
      );
      _cachedOverviews.clear();

      _planUpdatedController.add(plan);

      return (plan: plan, schedules: schedules);
    }

    throw const ServerException(message: 'Gagal membuat target khatam baru.');
  }

  @override
  Future<KhatamOverviewModel> getPlanOverview(
    String planId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedOverviews.containsKey(planId)) {
      return _cachedOverviews[planId]!;
    }

    final response = await _client.get(ApiEndpoints.khatamPlanOverview(planId));
    final raw = response.data;

    if (raw is Map<String, dynamic>) {
      final data = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      final overview = KhatamOverviewModel.fromJson(data);
      _cachedOverviews[planId] = overview;

      if (_cachedActivePlan != null && _cachedActivePlan!.plan.id == planId) {
        _cachedActivePlan = (
          plan: overview.plan as KhatamPlanModel? ?? _cachedActivePlan!.plan,
          currentSchedule:
              overview.todaySchedule as KhatamScheduleModel? ??
              _cachedActivePlan!.currentSchedule,
          overview: overview,
        );
      }

      return overview;
    }

    throw const ServerException(
      message: 'Format overview target khatam tidak valid.',
    );
  }

  @override
  Future<List<KhatamScheduleModel>> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
  }) async {
    final response = await _client.get(
      ApiEndpoints.khatamPlanSchedules(planId),
      queryParameters: {'page': page, 'limit': limit},
    );

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final data = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      final schedulesRaw =
          (data['items'] as List<dynamic>?) ??
          (data['schedules'] as List<dynamic>?) ??
          [];
      return schedulesRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => KhatamScheduleModel.fromJson(e))
          .toList();
    }

    return [];
  }

  @override
  Future<CompleteScheduleResultModel> completeSchedule(
    CompleteScheduleParams params,
  ) async {
    final response = await _client.post(
      ApiEndpoints.khatamScheduleComplete(params.scheduleId),
      data: {
        'endPosition': {
          if (params.endPosition.page != null) 'page': params.endPosition.page,
          if (params.endPosition.surah != null)
            'surah': params.endPosition.surah,
          if (params.endPosition.verse != null)
            'verse': params.endPosition.verse,
          if (params.endPosition.juz != null) 'juz': params.endPosition.juz,
          if (params.endPosition.surahName != null)
            'surahName': params.endPosition.surahName,
        },
        'endedAt': params.endedAt,
        'durationSeconds': params.durationSeconds,
        if (params.requestId != null) 'requestId': params.requestId,
      },
    );

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final resultModel = CompleteScheduleResultModel.fromJson(raw);
      _updateCachedDataOnComplete(resultModel);
      _scheduleCompletedController.add(resultModel);
      return resultModel;
    }

    throw const ServerException(message: 'Gagal menyelesaikan target bacaan.');
  }

  @override
  Future<ReadingSessionModel> createReadingSession(
    CreateReadingSessionParams params,
  ) async {
    try {
      final response = await _client.post(
        ApiEndpoints.khatamScheduleSessions(params.scheduleId),
        data: {
          'startPosition': {
            if (params.startPosition.page != null)
              'page': params.startPosition.page,
            if (params.startPosition.surah != null)
              'surah': params.startPosition.surah,
            if (params.startPosition.verse != null)
              'verse': params.startPosition.verse,
            if (params.startPosition.juz != null)
              'juz': params.startPosition.juz,
            if (params.startPosition.surahName != null)
              'surahName': params.startPosition.surahName,
          },
          'endPosition': {
            if (params.endPosition.page != null)
              'page': params.endPosition.page,
            if (params.endPosition.surah != null)
              'surah': params.endPosition.surah,
            if (params.endPosition.verse != null)
              'verse': params.endPosition.verse,
            if (params.endPosition.juz != null) 'juz': params.endPosition.juz,
            if (params.endPosition.surahName != null)
              'surahName': params.endPosition.surahName,
          },
          'startedAt': params.startedAt.toUtc().toIso8601String(),
          'endedAt': params.endedAt.toUtc().toIso8601String(),
          'durationSeconds': params.durationSeconds,
          if (params.requestId != null) 'requestId': params.requestId,
        },
      );

      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final data = (raw['data'] is Map<String, dynamic>)
            ? raw['data'] as Map<String, dynamic>
            : raw;
        return ReadingSessionModel.fromJson(data);
      }
    } catch (_) {
      // Fallback local session mock while BE API is preparing
    }

    return ReadingSessionModel(
      id: 'local-ses-${DateTime.now().millisecondsSinceEpoch}',
      scheduleId: params.scheduleId,
      sessionNumber: 1,
      startPosition: params.startPosition is ReadingPositionModel
          ? params.startPosition as ReadingPositionModel
          : ReadingPositionModel(
              page: params.startPosition.page,
              surah: params.startPosition.surah,
              verse: params.startPosition.verse,
              juz: params.startPosition.juz,
              surahName: params.startPosition.surahName,
            ),
      endPosition: params.endPosition is ReadingPositionModel
          ? params.endPosition as ReadingPositionModel
          : ReadingPositionModel(
              page: params.endPosition.page,
              surah: params.endPosition.surah,
              verse: params.endPosition.verse,
              juz: params.endPosition.juz,
              surahName: params.endPosition.surahName,
            ),
      startedAt: params.startedAt,
      endedAt: params.endedAt,
      durationSeconds: params.durationSeconds,
    );
  }

  @override
  Future<List<ReadingSessionModel>> getScheduleSessions(
    String scheduleId,
  ) async {
    try {
      final response = await _client.get(
        ApiEndpoints.khatamScheduleSessions(scheduleId),
      );

      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final data = (raw['data'] is Map<String, dynamic>)
            ? raw['data'] as Map<String, dynamic>
            : raw;
        final rawSessions =
            (data['sessions'] as List<dynamic>?) ??
            (data['items'] as List<dynamic>?) ??
            [];
        return rawSessions
            .whereType<Map<String, dynamic>>()
            .map((e) => ReadingSessionModel.fromJson(e))
            .toList();
      }
    } catch (_) {
      // Fallback
    }
    return [];
  }

  @override
  Future<KhatamPlanModel> regeneratePlan(
    String planId,
    String targetDate,
  ) async {
    final response = await _client.post(
      ApiEndpoints.khatamPlanRegenerate(planId),
      data: {'targetDate': targetDate},
    );

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final data = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      final planRaw = data['plan'] ?? data;
      clearCache();
      final plan = KhatamPlanModel.fromJson(planRaw as Map<String, dynamic>);
      _planUpdatedController.add(plan);
      return plan;
    }

    throw const ServerException(message: 'Gagal mengatur ulang jadwal khatam.');
  }

  @override
  Future<void> cancelPlan(String planId) async {
    await _client.post(ApiEndpoints.khatamPlanCancel(planId));
    clearCache();
    _planCancelledController.add(planId);
  }
}
