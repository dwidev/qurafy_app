import 'package:injectable/injectable.dart';

import '../../domain/entities/entitlement.dart';
import '../../domain/entities/subscription_plan.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../datasources/subscription_remote_data_source.dart';

@LazySingleton(as: SubscriptionRepository)
class SubscriptionRepositoryImpl implements SubscriptionRepository {
  final SubscriptionRemoteDataSource _remoteDataSource;

  const SubscriptionRepositoryImpl(this._remoteDataSource);

  @override
  Future<Entitlement> getEntitlements() {
    return _remoteDataSource.getEntitlements();
  }

  @override
  Future<List<SubscriptionPlan>> getPlans() {
    return _remoteDataSource.getPlans();
  }
}
