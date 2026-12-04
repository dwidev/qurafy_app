import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group_analytics.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter analitik grup (§3.20.14).
///
/// `month`/`year` dipakai kalender untuk memuat bulan lain; `weekStart`
/// (format `YYYY-MM-DD`) dipakai kartu aktivitas mingguan untuk memuat pekan
/// lain. Nilai `null` berarti server memakai bawaannya.
class GetGroupAnalyticsParams extends Equatable {
  final String groupId;
  final int? month;
  final int? year;
  final String? weekStart;

  const GetGroupAnalyticsParams({
    required this.groupId,
    this.month,
    this.year,
    this.weekStart,
  });

  @override
  List<Object?> get props => [groupId, month, year, weekStart];
}

@injectable
class GetGroupAnalyticsUseCase
    extends UseCase<KhatamGroupAnalytics, GetGroupAnalyticsParams> {
  final KhatamGroupRepository _repository;

  const GetGroupAnalyticsUseCase(this._repository);

  @override
  Future<KhatamGroupAnalytics> processCall(GetGroupAnalyticsParams params) =>
      _repository.getGroupAnalytics(
        params.groupId,
        month: params.month,
        year: params.year,
        weekStart: params.weekStart,
      );
}
