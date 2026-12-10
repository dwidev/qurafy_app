import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';

/// Repository langganan palsu.
///
/// Layar arsip membungkus tombol ekspor dengan `QfProFeatureWrapper`, yang
/// membaca `EntitlementCubit` dari `getIt`. Default-nya pengguna `free` —
/// kondisi paling berat: jalur ber-gate ikut dirender.
///
/// Cache lokal disimulasikan di memori supaya perilaku "cache dulu, lalu
/// server" tetap bisa diuji tanpa `SharedPreferences`.
class FakeSubscriptionRepository implements SubscriptionRepository {
  @override
  Future<List<SubscriptionHistoryEntry>> getHistory({int limit = 20}) async =>
      const [];

  FakeSubscriptionRepository({this.entitlement = Entitlement.free});

  Entitlement entitlement;
  List<SubscriptionPlan> plans = const [];

  /// Slot cache per `userId`, meniru `EntitlementLocalDataSource`.
  final Map<String, CachedEntitlement> cache = {};

  @override
  Future<EntitlementSnapshot> getEntitlements() async =>
      EntitlementSnapshot(entitlement: entitlement);

  @override
  Future<void> acknowledgeEntitlementTrophies(List<String> codes) async {}

  @override
  Future<List<SubscriptionPlan>> getPlans() async => plans;

  @override
  Future<VerifyPurchaseResult> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? transactionId,
  }) async => throw UnimplementedError('tidak dipakai di test ini');

  @override
  Future<CachedEntitlement?> readCachedEntitlements(String userId) async =>
      cache[userId];

  @override
  Future<void> cacheEntitlements(String userId, Entitlement entitlement) async {
    final now = DateTime.now().toUtc();
    cache[userId] = CachedEntitlement(
      entitlement: entitlement,
      cachedAt: now,
      freshUntil: now.add(const Duration(days: 1)),
    );
  }

  @override
  Future<void> clearCachedEntitlements(String userId) async {
    cache.remove(userId);
  }

  @override
  Future<List<String>> cachedEntitlementUserIds() async => cache.keys.toList();
}
