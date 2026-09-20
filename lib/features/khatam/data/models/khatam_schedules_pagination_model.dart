import '../../domain/entities/khatam_schedules_pagination.dart';
import 'khatam_schedule_model.dart';

class KhatamSchedulesPaginationModel extends KhatamSchedulesPagination {
  const KhatamSchedulesPaginationModel({
    required super.schedules,
    required super.page,
    required super.limit,
    required super.totalItems,
    required super.totalPages,
    required super.hasNextPage,
  });

  factory KhatamSchedulesPaginationModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] as List<dynamic>? ?? [];
    final schedules = rawData
        .whereType<Map<String, dynamic>>()
        .map((e) => KhatamScheduleModel.fromJson(e))
        .toList();

    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};

    return KhatamSchedulesPaginationModel(
      schedules: schedules,
      page: pagination['page'] as int? ?? 1,
      limit: pagination['limit'] as int? ?? 10,
      totalItems: pagination['totalItems'] as int? ?? schedules.length,
      totalPages: pagination['totalPages'] as int? ?? 1,
      hasNextPage: pagination['hasNextPage'] as bool? ?? false,
    );
  }
}
