import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_schedules_pagination.dart';
import '../repositories/khatam_repository.dart';

/// Satu-satunya nilai `from` yang diterima server (`docs/api-contract.md` §3.9).
/// Menyaring `scheduled_date >= hari ini`; nilai lain ditolak `400`.
const String khatamSchedulesFromToday = 'today';

class GetPlanSchedulesParams extends Equatable {
  final String planId;
  final int page;
  final int limit;
  final String status;

  /// Bila `today`, server hanya mengembalikan sisa perjalanan mulai hari ini
  /// beserta `totalItems` yang sudah disesuaikan. `null` berarti tanpa filter
  /// tanggal — perilaku lama, dipakai untuk seluruh riwayat.
  final String? from;

  const GetPlanSchedulesParams({
    required this.planId,
    this.page = 1,
    this.limit = 10,
    this.status = 'all',
    this.from,
  });

  @override
  List<Object?> get props => [planId, page, limit, status, from];
}

@injectable
class GetPlanSchedulesUseCase
    extends UseCase<KhatamSchedulesPagination, GetPlanSchedulesParams> {
  final KhatamRepository _repository;

  const GetPlanSchedulesUseCase(this._repository);

  @override
  Future<KhatamSchedulesPagination> processCall(GetPlanSchedulesParams params) {
    return _repository.getPlanSchedules(
      params.planId,
      page: params.page,
      limit: params.limit,
      status: params.status,
      from: params.from,
    );
  }
}
