import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/analytics_data.dart';
import '../entities/analytics_period.dart';
import '../repositories/analytics_repository.dart';

class GetAnalyticsParams extends Equatable {
  final int? month;
  final int? year;
  final int? weekOffset;
  final int? days;
  final int? recentLimit;

  /// Rentang hitung `speedInsight`; lihat [AnalyticsPeriod].
  final AnalyticsPeriod? period;

  const GetAnalyticsParams({
    this.month,
    this.year,
    this.weekOffset,
    this.days,
    this.recentLimit,
    this.period,
  });

  @override
  List<Object?> get props => [
    month,
    year,
    weekOffset,
    days,
    recentLimit,
    period,
  ];
}

@injectable
class GetAnalyticsUseCase extends UseCase<AnalyticsData, GetAnalyticsParams> {
  final AnalyticsRepository _repository;

  const GetAnalyticsUseCase(this._repository);

  @override
  Future<AnalyticsData> processCall(GetAnalyticsParams params) async {
    return _repository.getAnalytics(
      month: params.month,
      year: params.year,
      weekOffset: params.weekOffset,
      days: params.days,
      recentLimit: params.recentLimit,
      period: params.period,
    );
  }
}
