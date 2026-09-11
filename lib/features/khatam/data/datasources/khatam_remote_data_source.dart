import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../models/khatam_overview_model.dart';
import '../models/khatam_plan_model.dart';
import '../models/khatam_schedule_model.dart';
import '../models/reading_position_model.dart';

abstract class KhatamRemoteDataSource {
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
  Future<void> completeSchedule(CompleteScheduleParams params);
  Future<KhatamPlanModel> regeneratePlan(String planId, String targetDate);
  Future<void> cancelPlan(String planId);
  void clearCache();
}

@LazySingleton(as: KhatamRemoteDataSource)
class KhatamRemoteDataSourceImpl implements KhatamRemoteDataSource {
  final DioClient _client;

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
        final data = (raw['data'] is Map<String, dynamic>)
            ? raw['data'] as Map<String, dynamic>
            : raw;

        final planRaw = data['plan'] ?? data;
        if (planRaw is Map<String, dynamic> && planRaw['id'] != null) {
          final plan = KhatamPlanModel.fromJson(planRaw);

          KhatamOverviewModel? overview;
          if (data['overview'] is Map<String, dynamic> ||
              data['progress'] is Map<String, dynamic>) {
            overview = KhatamOverviewModel.fromJson(data);
          }

          KhatamScheduleModel? schedule =
              overview?.todaySchedule as KhatamScheduleModel?;
          if (schedule == null &&
              data['currentSchedule'] is Map<String, dynamic>) {
            schedule = KhatamScheduleModel.fromJson(
              data['currentSchedule'] as Map<String, dynamic>,
            );
          }

          final resolvedPlan = overview?.plan as KhatamPlanModel? ?? plan;
          final result = (
            plan: resolvedPlan,
            currentSchedule: schedule,
            overview: overview,
          );

          _cachedActivePlan = result;
          return result;
        }
      }
      _cachedActivePlan = null;
      return null;
    } on ServerException catch (e) {
      if (e.statusCode == 404 || e.code == 'KHATAM_NO_ACTIVE_PLAN') {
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
        final data = (raw['data'] is Map<String, dynamic>)
            ? raw['data'] as Map<String, dynamic>
            : raw;

        final scheduleRaw = data['schedule'] ?? data['today'] ?? data;
        if (scheduleRaw is Map<String, dynamic> && scheduleRaw['id'] != null) {
          return KhatamScheduleModel.fromJson(scheduleRaw);
        }
      }
      return null;
    } on ServerException catch (e) {
      if (e.statusCode == 404 ||
          e.code == 'SCHEDULE_NOT_FOUND' ||
          e.code == 'KHATAM_NO_ACTIVE_PLAN') {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<({KhatamPlanModel plan, List<KhatamScheduleModel> schedules})>
  createPlan(CreatePlanParams params) async {
    final startPos = params.startPosition is ReadingPositionModel
        ? (params.startPosition as ReadingPositionModel).toJson()
        : {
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
          };

    final response = await _client.post(
      ApiEndpoints.khatamPlans,
      data: {
        'name': params.name,
        'startDate': params.startDate,
        'targetDate': params.targetDate,
        'startPosition': startPos,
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
  Future<void> completeSchedule(CompleteScheduleParams params) async {
    await _client.post(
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

    // Invalidate in-memory cache on completion so dashboard & plan reload fresh progress
    clearCache();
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
      return KhatamPlanModel.fromJson(planRaw as Map<String, dynamic>);
    }

    throw const ServerException(message: 'Gagal mengatur ulang jadwal khatam.');
  }

  @override
  Future<void> cancelPlan(String planId) async {
    await _client.post(ApiEndpoints.khatamPlanCancel(planId));
    clearCache();
  }
}
