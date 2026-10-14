import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/entitlements_model.dart';

abstract class SubscriptionRemoteDataSource {
  Future<EntitlementsModel> getEntitlements();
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
}
