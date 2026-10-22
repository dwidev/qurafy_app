import '../entities/entitlement.dart';
import '../entities/subscription_plan.dart';

abstract class SubscriptionRepository {
  Future<Entitlement> getEntitlements();

  /// Katalog paket dari `GET /api/v1/subscriptions/plans` (§9.1.3), sudah
  /// terurut naik menurut `sortOrder`.
  Future<List<SubscriptionPlan>> getPlans();
}
