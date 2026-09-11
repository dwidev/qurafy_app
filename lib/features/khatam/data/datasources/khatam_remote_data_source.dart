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
  getActivePlan();
  Future<KhatamScheduleModel?> getTodaySchedule();
  Future<({KhatamPlanModel plan, List<KhatamScheduleModel> schedules})>
  createPlan(CreatePlanParams params);
  Future<KhatamOverviewModel> getPlanOverview(String planId);
  Future<List<KhatamScheduleModel>> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
  });
  Future<void> completeSchedule(CompleteScheduleParams params);
  Future<KhatamPlanModel> regeneratePlan(String planId, String targetDate);
  Future<void> cancelPlan(String planId);
}

@LazySingleton(as: KhatamRemoteDataSource)
class KhatamRemoteDataSourceImpl implements KhatamRemoteDataSource {
  final DioClient _client;

  const KhatamRemoteDataSourceImpl(this._client);

  @override
  Future<
    ({
      KhatamPlanModel plan,
      KhatamScheduleModel? currentSchedule,
      KhatamOverviewModel? overview,
    })?
  >
  getActivePlan() async {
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
          try {
            overview = await getPlanOverview(plan.id);
          } catch (_) {
            if (data['overview'] is Map<String, dynamic> ||
                data['progress'] is Map<String, dynamic>) {
              overview = KhatamOverviewModel.fromJson(data);
            }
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
          return (
            plan: resolvedPlan,
            currentSchedule: schedule,
            overview: overview,
          );
        }
      }
      return null;
    } on ServerException catch (e) {
      if (e.statusCode == 404 || e.code == 'KHATAM_NO_ACTIVE_PLAN') {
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

        final scheduleRaw = data['schedule'] ?? data;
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
        ? (params.startPosition as ReadingPositionModel).toSnakeJson()
        : {
            'page': params.startPosition.page,
            if (params.startPosition.surah != null)
              'surah': params.startPosition.surah,
            if (params.startPosition.verse != null)
              'verse': params.startPosition.verse,
          };

    final response = await _client.post(
      ApiEndpoints.khatamPlans,
      data: {
        'name': params.name,
        'start_date': params.startDate,
        'target_date': params.targetDate,
        'start_position': startPos,
        'start_source': params.startSource,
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
          .map((e) => KhatamScheduleModel.fromJson(e as Map<String, dynamic>))
          .toList();

      return (plan: plan, schedules: schedules);
    }

    throw const ServerException(message: 'Gagal membuat target khatam baru.');
  }

  @override
  Future<KhatamOverviewModel> getPlanOverview(String planId) async {
    final response = await _client.get(ApiEndpoints.khatamPlanOverview(planId));
    final raw = response.data;

    if (raw is Map<String, dynamic>) {
      final data = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      return KhatamOverviewModel.fromJson(data);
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

      final schedulesRaw = data['schedules'] as List<dynamic>? ?? [];
      return schedulesRaw
          .map((e) => KhatamScheduleModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return [];
  }

  @override
  Future<void> completeSchedule(CompleteScheduleParams params) async {
    await _client.post(
      ApiEndpoints.khatamScheduleComplete(params.scheduleId),
      data: {
        'end_position': {
          'page': params.endPosition.page,
          if (params.endPosition.surah != null)
            'surah': params.endPosition.surah,
          if (params.endPosition.verse != null)
            'verse': params.endPosition.verse,
        },
        'ended_at': params.endedAt,
        'duration_seconds': params.durationSeconds,
        'request_id': params.requestId,
      },
    );
  }

  @override
  Future<KhatamPlanModel> regeneratePlan(
    String planId,
    String targetDate,
  ) async {
    final response = await _client.post(
      ApiEndpoints.khatamPlanRegenerate(planId),
      data: {'target_date': targetDate},
    );

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final data = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;

      final planRaw = data['plan'] ?? data;
      return KhatamPlanModel.fromJson(planRaw as Map<String, dynamic>);
    }

    throw const ServerException(message: 'Gagal mengatur ulang jadwal khatam.');
  }

  @override
  Future<void> cancelPlan(String planId) async {
    await _client.post(ApiEndpoints.khatamPlanCancel(planId));
  }
}
