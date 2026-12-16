import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/haid_end_result_model.dart';
import '../models/haid_period_model.dart';
import '../models/haid_summary_model.dart';
import '../models/requests/create_haid_period_request_model.dart';
import '../models/requests/end_haid_period_request_model.dart';
import '../models/requests/update_haid_period_request_model.dart';

abstract class HaidRemoteDataSource {
  Future<List<HaidPeriodModel>> getPeriods();
  Future<HaidSummaryModel> getSummary();
  Future<HaidPeriodModel> createPeriod(CreateHaidPeriodRequestModel request);
  Future<HaidPeriodModel> updatePeriod(
    String id,
    UpdateHaidPeriodRequestModel request,
  );
  Future<HaidEndResultModel> endPeriod(
    String id,
    EndHaidPeriodRequestModel request,
  );
  Future<void> deletePeriod(String id);
}

@LazySingleton(as: HaidRemoteDataSource)
class HaidRemoteDataSourceImpl implements HaidRemoteDataSource {
  final DioClient _client;

  const HaidRemoteDataSourceImpl(this._client);

  @override
  Future<List<HaidPeriodModel>> getPeriods() async {
    final response = await _client.get(ApiEndpoints.haidPeriods);
    final data = _dataOf(response.data);
    final periods = data['periods'] as List<dynamic>? ?? const [];
    return periods
        .whereType<Map<String, dynamic>>()
        .map(HaidPeriodModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<HaidSummaryModel> getSummary() async {
    final response = await _client.get(ApiEndpoints.haidSummary);
    return HaidSummaryModel.fromJson(_dataOf(response.data));
  }

  @override
  Future<HaidPeriodModel> createPeriod(
    CreateHaidPeriodRequestModel request,
  ) async {
    final response = await _client.post(
      ApiEndpoints.haidPeriods,
      data: request.toJson(),
    );
    return HaidPeriodModel.fromJson(_dataOf(response.data));
  }

  @override
  Future<HaidPeriodModel> updatePeriod(
    String id,
    UpdateHaidPeriodRequestModel request,
  ) async {
    final response = await _client.patch(
      ApiEndpoints.haidPeriod(id),
      data: request.toJson(),
    );
    return HaidPeriodModel.fromJson(_dataOf(response.data));
  }

  @override
  Future<HaidEndResultModel> endPeriod(
    String id,
    EndHaidPeriodRequestModel request,
  ) async {
    final response = await _client.patch(
      ApiEndpoints.haidPeriod(id),
      data: request.toJson(),
    );
    return HaidEndResultModel.fromJson(_dataOf(response.data));
  }

  @override
  Future<void> deletePeriod(String id) async {
    await _client.delete(ApiEndpoints.haidPeriod(id));
  }

  Map<String, dynamic> _dataOf(Object? raw) {
    final body = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final data = body['data'];
    return data is Map<String, dynamic> ? data : body;
  }
}
