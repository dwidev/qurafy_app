import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';

/// Repository langganan palsu.
///
/// Layar arsip membungkus tombol ekspor dengan `QfProFeatureWrapper`, yang
/// membaca `EntitlementCubit` dari `getIt`. Default-nya pengguna `free` —
/// kondisi paling berat: jalur ber-gate ikut dirender.
class FakeSubscriptionRepository implements SubscriptionRepository {
  FakeSubscriptionRepository({this.entitlement = Entitlement.free});

  Entitlement entitlement;
  List<SubscriptionPlan> plans = const [];

  @override
  Future<Entitlement> getEntitlements() async => entitlement;

  @override
  Future<List<SubscriptionPlan>> getPlans() async => plans;
}
