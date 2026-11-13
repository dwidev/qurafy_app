import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/error/exceptions.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../models/khatam_archive_detail_model.dart';
import '../models/khatam_archive_pagination_model.dart';
import '../models/khatam_archive_share_summary_model.dart';
import '../models/complete_schedule_result_model.dart';
import '../models/khatam_overview_model.dart';
import '../models/khatam_plan_model.dart';
import '../models/khatam_progress_model.dart';
import '../models/khatam_schedule_model.dart';
import '../models/khatam_schedule_share_summary_model.dart';
import '../models/khatam_schedules_pagination_model.dart';
import '../models/pause_result_model.dart';
import '../models/plan_created_notification_model.dart';
import '../models/reading_session_model.dart';
import '../models/requests/complete_schedule_request_model.dart';
import '../models/requests/create_plan_request_model.dart';
import '../models/requests/create_reading_session_request_model.dart';
import '../models/requests/pause_plan_request_model.dart';
import '../models/requests/regenerate_plan_request_model.dart';
import '../models/requests/resume_plan_request_model.dart';
import '../models/resume_result_model.dart';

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
  Future<
    ({
      KhatamPlanModel plan,
      List<KhatamScheduleModel> schedules,
      PlanCreatedNotificationModel? firstPlanNotification,
    })
  >
  createPlan(CreatePlanParams params);
  Future<KhatamOverviewModel> getPlanOverview(String planId);
  Future<KhatamSchedulesPaginationModel> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
    String status = 'all',
    String? from,
  });
  Future<CompleteScheduleResultModel> completeSchedule(
    CompleteScheduleParams params,
  );
  Future<ReadingSessionModel> createReadingSession(
    CreateReadingSessionParams params,
  );
  Future<List<ReadingSessionModel>> getScheduleSessions(String scheduleId);
  Future<KhatamPlanModel> regeneratePlan(
    String planId,
    String targetDate,
    String operation,
  );
  Future<PauseResultModel> pausePlan(PausePlanParams params);
  Future<ResumeResultModel> resumePlan(ResumePlanParams params);
  Future<void> cancelPlan(String planId);
  Future<KhatamArchivePaginationModel> getKhatamArchives({
    required int page,
    required int limit,
  });
  Future<KhatamArchiveDetailModel> getKhatamArchive(String planId);
  Future<List<int>> exportKhatamArchives();
  Future<KhatamArchiveShareSummaryModel> getKhatamArchiveShareSummary(
    String planId,
  );
  Future<KhatamScheduleShareSummaryModel> getScheduleShareSummary(
    String scheduleId,
  );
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
      final raw = response.data as Map<String, dynamic>;
      final data = raw['data'] as Map<String, dynamic>;

      final plan = KhatamPlanModel.fromJson(
        data['plan'] as Map<String, dynamic>,
      );
      final currentSchedule = data['currentSchedule'] != null
          ? KhatamScheduleModel.fromJson(
              data['currentSchedule'] as Map<String, dynamic>,
            )
          : null;
      final progress = data['progress'] != null
          ? KhatamProgressModel.fromJson(
              data['progress'] as Map<String, dynamic>,
            )
          : null;

      return (plan: plan, currentSchedule: currentSchedule, progress: progress);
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
      final raw = response.data as Map<String, dynamic>;
      final data = raw['data'] as Map<String, dynamic>;

      return KhatamScheduleModel.fromJson(data);
    } on ServerException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<
    ({
      KhatamPlanModel plan,
      List<KhatamScheduleModel> schedules,
      PlanCreatedNotificationModel? firstPlanNotification,
    })
  >
  createPlan(CreatePlanParams params) async {
    final requestModel = CreatePlanRequestModel.fromDomain(params);
    final response = await _client.post(
      ApiEndpoints.khatamPlans,
      data: requestModel.toJson(),
    );

    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>;

    final plan = KhatamPlanModel.fromJson(data['plan'] as Map<String, dynamic>);
    final rawSchedules = data['schedules'] as List<dynamic>;
    final schedules = rawSchedules
        .map((e) => KhatamScheduleModel.fromJson(e as Map<String, dynamic>))
        .toList();

    // Dikirim server hanya saat ini plan pertama pengguna; absen berarti tidak
    // ada notifikasi yang perlu dimunculkan.
    final rawNotification = data['notification'];
    final firstPlanNotification = rawNotification is Map<String, dynamic>
        ? PlanCreatedNotificationModel.tryFromJson(rawNotification)
        : null;

    return (
      plan: plan,
      schedules: schedules,
      firstPlanNotification: firstPlanNotification,
    );
  }

  @override
  Future<KhatamOverviewModel> getPlanOverview(String planId) async {
    final response = await _client.get(ApiEndpoints.khatamPlanOverview(planId));
    final raw = response.data as Map<String, dynamic>;

    return KhatamOverviewModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<KhatamSchedulesPaginationModel> getPlanSchedules(
    String planId, {
    int page = 1,
    int limit = 10,
    String status = 'all',
    String? from,
  }) async {
    final response = await _client.get(
      ApiEndpoints.khatamPlanSchedules(planId),
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != 'all') 'status': status,
        // `from=today` menyaring `scheduled_date >= hari ini` sekaligus
        // menghitung ulang `meta.totalItems` (contract §3.9). Hanya nilai
        // `today` yang sah di sisi server, jadi tidak ada nilai lain yang
        // boleh ikut terkirim.
        if (from != null && from.isNotEmpty) 'from': from,
      },
    );

    final raw = response.data as Map<String, dynamic>;
    return KhatamSchedulesPaginationModel.fromJson(raw);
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

    final raw = response.data as Map<String, dynamic>;

    return CompleteScheduleResultModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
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

    final raw = response.data as Map<String, dynamic>;

    return ReadingSessionModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<List<ReadingSessionModel>> getScheduleSessions(
    String scheduleId,
  ) async {
    final response = await _client.get(
      ApiEndpoints.khatamScheduleSessions(scheduleId),
    );

    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>;
    final rawSessions = data['sessions'] as List<dynamic>;

    return rawSessions
        .map((e) => ReadingSessionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<KhatamPlanModel> regeneratePlan(
    String planId,
    String targetDate,
    String operation,
  ) async {
    final requestModel = RegeneratePlanRequestModel(
      targetDate: targetDate,
      operation: operation,
    );
    final response = await _client.post(
      ApiEndpoints.khatamPlanRegenerate(planId),
      data: requestModel.toJson(),
    );

    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>;

    return KhatamPlanModel.fromJson(data['plan'] as Map<String, dynamic>);
  }

  @override
  Future<PauseResultModel> pausePlan(PausePlanParams params) async {
    final requestModel = PausePlanRequestModel.fromDomain(params);
    final response = await _client.post(
      ApiEndpoints.khatamPlanPause(params.planId),
      data: requestModel.toJson(),
    );

    final raw = response.data as Map<String, dynamic>;

    return PauseResultModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<ResumeResultModel> resumePlan(ResumePlanParams params) async {
    final requestModel = ResumePlanRequestModel.fromDomain(params);
    final response = await _client.post(
      ApiEndpoints.khatamPlanResume(params.planId),
      data: requestModel.toJson(),
    );

    final raw = response.data as Map<String, dynamic>;

    return ResumeResultModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<void> cancelPlan(String planId) async {
    await _client.post(ApiEndpoints.khatamPlanCancel(planId));
  }

  @override
  Future<KhatamArchivePaginationModel> getKhatamArchives({
    required int page,
    required int limit,
  }) async {
    final response = await _client.get(
      ApiEndpoints.khatamPlans,
      queryParameters: {'status': 'completed', 'page': page, 'limit': limit},
    );
    final raw = response.data as Map<String, dynamic>;
    return KhatamArchivePaginationModel.fromJson(raw);
  }

  @override
  Future<KhatamArchiveDetailModel> getKhatamArchive(String planId) async {
    final response = await _client.get(ApiEndpoints.khatamArchive(planId));
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>;
    return KhatamArchiveDetailModel.fromJson(data);
  }

  @override
  Future<List<int>> exportKhatamArchives() async {
    final response = await _client.get<List<int>>(
      ApiEndpoints.khatamArchiveExport,
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data ?? const <int>[];
  }

  @override
  Future<KhatamArchiveShareSummaryModel> getKhatamArchiveShareSummary(
    String planId,
  ) async {
    final response = await _client.get(ApiEndpoints.khatamArchiveShare(planId));
    final raw = response.data as Map<String, dynamic>;
    return KhatamArchiveShareSummaryModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<KhatamScheduleShareSummaryModel> getScheduleShareSummary(
    String scheduleId,
  ) async {
    final response = await _client.get(
      ApiEndpoints.khatamScheduleShare(scheduleId),
    );
    final raw = response.data as Map<String, dynamic>;
    return KhatamScheduleShareSummaryModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }
}
