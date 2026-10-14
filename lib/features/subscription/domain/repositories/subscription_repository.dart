import '../entities/entitlement.dart';

abstract class SubscriptionRepository {
  Future<Entitlement> getEntitlements();
}
