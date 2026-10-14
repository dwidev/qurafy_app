import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/weekly_recap_model.dart';

abstract class WeeklyRecapRemoteDataSource {
  Future<WeeklyRecapModel> getWeeklyRecap({required String weekStart});
}

@LazySingleton(as: WeeklyRecapRemoteDataSource)
class WeeklyRecapRemoteDataSourceImpl implements WeeklyRecapRemoteDataSource {
  final DioClient _client;

  const WeeklyRecapRemoteDataSourceImpl(this._client);

  @override
  Future<WeeklyRecapModel> getWeeklyRecap({required String weekStart}) async {
    final response = await _client.get(
      ApiEndpoints.weeklyRecap,
      queryParameters: {'weekStart': weekStart},
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>? ?? raw;
    return WeeklyRecapModel.fromJson(data);
  }
}
