import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/analytics_period.dart';
import '../models/analytics_response_model.dart';
import '../models/yearly_analytics_model.dart';

abstract class AnalyticsRemoteDataSource {
  Future<AnalyticsResponseModel> getAnalytics({
    int? month,
    int? year,
    int? weekOffset,
    int? days,
    int? recentLimit,
    AnalyticsPeriod? period,
  });

  Future<YearlyAnalyticsModel> getYearlyAnalytics(int year);
}

@LazySingleton(as: AnalyticsRemoteDataSource)
class AnalyticsRemoteDataSourceImpl implements AnalyticsRemoteDataSource {
  final DioClient _dioClient;

  AnalyticsRemoteDataSourceImpl(this._dioClient);

  @override
  Future<AnalyticsResponseModel> getAnalytics({
    int? month,
    int? year,
    int? weekOffset,
    int? days,
    int? recentLimit,
    AnalyticsPeriod? period,
  }) async {
    final queryParams = <String, dynamic>{};
    if (month != null) {
      queryParams['month'] = month;
    }
    if (year != null) {
      queryParams['year'] = year;
    }
    if (weekOffset != null) {
      queryParams['weekOffset'] = weekOffset;
    }
    if (days != null) {
      queryParams['days'] = days;
    }
    if (recentLimit != null) {
      queryParams['recentLimit'] = recentLimit;
    }
    // Membatasi rentang hitung speedInsight. Tanpa ini, distribusi waktu dan
    // kecepatan dihitung sepanjang masa sehingga tidak cocok dengan tab
    // periode yang sedang dilihat (contract §8.1).
    if (period != null) {
      queryParams['period'] = period.wire;
    }

    final response = await _dioClient.get(
      ApiEndpoints.analytics,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return AnalyticsResponseModel.fromJson(data);
  }

  @override
  Future<YearlyAnalyticsModel> getYearlyAnalytics(int year) async {
    final response = await _dioClient.get(
      ApiEndpoints.analyticsYearly,
      queryParameters: {'year': year},
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return YearlyAnalyticsModel.fromJson(data);
  }
}
