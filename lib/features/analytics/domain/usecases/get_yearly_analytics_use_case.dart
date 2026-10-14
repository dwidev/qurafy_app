import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/yearly_analytics.dart';
import '../repositories/analytics_repository.dart';

class YearlyAnalyticsParams extends Equatable {
  final int year;

  const YearlyAnalyticsParams({required this.year});

  @override
  List<Object?> get props => [year];
}

@injectable
class GetYearlyAnalyticsUseCase
    extends UseCase<YearlyAnalytics, YearlyAnalyticsParams> {
  final AnalyticsRepository _repository;

  const GetYearlyAnalyticsUseCase(this._repository);

  @override
  Future<YearlyAnalytics> processCall(YearlyAnalyticsParams params) async {
    return _repository.getYearlyAnalytics(params.year);
  }
}
