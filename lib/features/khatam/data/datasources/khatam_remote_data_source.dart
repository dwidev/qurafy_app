import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../models/complete_schedule_result_model.dart';
import '../models/khatam_overview_model.dart';
import '../models/khatam_plan_model.dart';
import '../models/khatam_progress_model.dart';
import '../models/khatam_schedule_model.dart';
import '../models/reading_session_model.dart';
import '../models/requests/complete_schedule_request_model.dart';
import '../models/requests/create_plan_request_model.dart';
import '../models/requests/create_reading_session_request_model.dart';
import '../models/requests/regenerate_plan_request_model.dart';

abstract class KhatamRemoteDataSource {
  Future<
    ({
      KhatamPlanModel plan,
      KhatamScheduleModel? currentSchedule,
      KhatamProgressModel? progress,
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
  Future<CompleteScheduleResultModel> completeSchedule(
    CompleteScheduleParams params,
  );
  Future<ReadingSessionModel> createReadingSession(
    CreateReadingSessionParams params,
  );
  Future<List<ReadingSessionModel>> getScheduleSessions(String scheduleId);
  Future<KhatamPlanModel> regeneratePlan(String planId, String targetDate);
  Future<void> cancelPlan(String planId);
}

@LazySingleton(as: KhatamRemoteDataSource)
class KhatamRemoteDataSourceImpl implements KhatamRemoteDataSource {
  final DioClient _client;

  KhatamRemoteDataSourceImpl(this._client);

  @override
  Future<
    ({
      KhatamPlanModel plan,
      KhatamScheduleModel? currentSchedule,
      KhatamProgressModel? progress,
    })?
  >
  getActivePlan() async {
    try {
      final response = await _client.get(ApiEndpoints.khatamActivePlan);
      final raw = response.data;

      if (raw is Map<String, dynamic>) {
        final data = raw['data'];
        if (data is Map<String, dynamic> && data.isNotEmpty) {
          final plan = KhatamPlanModel.fromJson(data['plan']);
          final currentSchedule = KhatamScheduleModel.fromJson(
            data['currentSchedule'],
          );
          final progress = KhatamProgressModel.fromJson(data['progress']);

          return (
            plan: plan,
            currentSchedule: currentSchedule,
            progress: progress,
          );
        }
      }

      return null;
    } on ServerException catch (e) {
      if (e.statusCode == 404) {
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
        if (data is Map<String, dynamic> && data.isNotEmpty) {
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
    final requestModel = CreatePlanRequestModel.fromDomain(params);
    final response = await _client.post(
      ApiEndpoints.khatamPlans,
      data: requestModel.toJson(),
    );

    final raw = response.data;
    if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
      final data = raw['data'] as Map<String, dynamic>;
      final plan = KhatamPlanModel.fromJson(
        data['plan'] as Map<String, dynamic>,
      );
      final rawSchedules = data['schedules'] as List<dynamic>? ?? [];
      final schedules = rawSchedules
          .whereType<Map<String, dynamic>>()
          .map((e) => KhatamScheduleModel.fromJson(e))
          .toList();

      return (plan: plan, schedules: schedules);
    }

    throw const ServerException(message: 'Gagal membuat target khatam baru.');
  }

  @override
  Future<KhatamOverviewModel> getPlanOverview(String planId) async {
    final response = await _client.get(ApiEndpoints.khatamPlanOverview(planId));
    final raw = response.data;

    if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
      return KhatamOverviewModel.fromJson(raw['data'] as Map<String, dynamic>);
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
    if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
      final data = raw['data'] as Map<String, dynamic>;
      final itemsRaw = data['items'] as List<dynamic>? ?? [];
      return itemsRaw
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
    final requestModel = CompleteScheduleRequestModel.fromDomain(params);
    final response = await _client.post(
      ApiEndpoints.khatamScheduleComplete(params.scheduleId),
      data: requestModel.toJson(),
    );

    final raw = response.data;
    if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
      return CompleteScheduleResultModel.fromJson(
        raw['data'] as Map<String, dynamic>,
      );
    }

    throw const ServerException(message: 'Gagal menyelesaikan target bacaan.');
  }

  @override
  Future<ReadingSessionModel> createReadingSession(
    CreateReadingSessionParams params,
  ) async {
    final requestModel = CreateReadingSessionRequestModel.fromDomain(params);
    final response = await _client.post(
      ApiEndpoints.khatamScheduleSessions(params.scheduleId),
      data: requestModel.toJson(),
    );

    final raw = response.data;
    if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
      return ReadingSessionModel.fromJson(raw['data'] as Map<String, dynamic>);
    }

    throw const ServerException(message: 'Gagal mencatat sesi membaca.');
  }

  @override
  Future<List<ReadingSessionModel>> getScheduleSessions(
    String scheduleId,
  ) async {
    final response = await _client.get(
      ApiEndpoints.khatamScheduleSessions(scheduleId),
    );

    final raw = response.data;
    if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
      final data = raw['data'] as Map<String, dynamic>;
      final rawSessions = data['sessions'] as List<dynamic>? ?? [];
      return rawSessions
          .whereType<Map<String, dynamic>>()
          .map((e) => ReadingSessionModel.fromJson(e))
          .toList();
    }

    throw const ServerException(
      message: 'Format riwayat sesi membaca tidak valid.',
    );
  }

  @override
  Future<KhatamPlanModel> regeneratePlan(
    String planId,
    String targetDate,
  ) async {
    final requestModel = RegeneratePlanRequestModel(targetDate: targetDate);
    final response = await _client.post(
      ApiEndpoints.khatamPlanRegenerate(planId),
      data: requestModel.toJson(),
    );

    final raw = response.data;
    if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
      final data = raw['data'] as Map<String, dynamic>;
      return KhatamPlanModel.fromJson(data['plan'] as Map<String, dynamic>);
    }

    throw const ServerException(message: 'Gagal mengatur ulang jadwal khatam.');
  }

  @override
  Future<void> cancelPlan(String planId) async {
    await _client.post(ApiEndpoints.khatamPlanCancel(planId));
  }
}
