import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/analytics_data.dart';
import '../repositories/analytics_repository.dart';
import 'get_analytics_use_case.dart';

/// Memuat statistik dengan melewati cache, dipakai pull-to-refresh.
@injectable
class RefreshAnalyticsUseCase
    extends UseCase<AnalyticsData, GetAnalyticsParams> {
  final AnalyticsRepository _repository;

  const RefreshAnalyticsUseCase(this._repository);

  @override
  Future<AnalyticsData> processCall(GetAnalyticsParams params) {
    return _repository.getAnalytics(
      month: params.month,
      year: params.year,
      weekOffset: params.weekOffset,
      days: params.days,
      recentLimit: params.recentLimit,
      period: params.period,
      forceRefresh: true,
    );
  }
}
