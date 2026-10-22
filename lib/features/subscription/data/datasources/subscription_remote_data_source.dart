import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/entitlements_model.dart';
import '../models/subscription_plan_model.dart';

abstract class SubscriptionRemoteDataSource {
  Future<EntitlementsModel> getEntitlements();

  Future<List<SubscriptionPlanModel>> getPlans();
}

@LazySingleton(as: SubscriptionRemoteDataSource)
class SubscriptionRemoteDataSourceImpl implements SubscriptionRemoteDataSource {
  final DioClient _client;

  const SubscriptionRemoteDataSourceImpl(this._client);

  @override
  Future<EntitlementsModel> getEntitlements() async {
    final response = await _client.get(ApiEndpoints.entitlements);
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>? ?? raw;
    return EntitlementsModel.fromJson(data);
  }

  @override
  Future<List<SubscriptionPlanModel>> getPlans() async {
    final response = await _client.get(ApiEndpoints.subscriptionPlans);
    final raw = response.data as Map<String, dynamic>;

    // Response sebenarnya memakai envelope standar `{code, message, data}`,
    // dan katalognya ada di `data.plans`. Contoh di §9.1.3 hanya memperlihatkan
    // isi `data`, tanpa wrapper-nya — jadi bentuk root `plans` tetap diterima
    // sebagai fallback agar kedua bentuk aman.
    final body = raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : raw;
    final plans = body['plans'] as List<dynamic>? ?? const [];

    return plans
        .whereType<Map<String, dynamic>>()
        .map(SubscriptionPlanModel.fromJson)
        .toList();
  }
}
