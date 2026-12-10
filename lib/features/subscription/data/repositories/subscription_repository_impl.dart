import 'package:injectable/injectable.dart';

import '../../domain/entities/entitlement.dart';
import '../../domain/entities/entitlement_snapshot.dart';
import '../../domain/entities/subscription_history_entry.dart';
import '../../domain/entities/verify_purchase_result.dart';
import '../../domain/entities/subscription_plan.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../datasources/entitlement_local_data_source.dart';
import '../datasources/subscription_remote_data_source.dart';
import '../models/entitlements_model.dart';

@LazySingleton(as: SubscriptionRepository)
class SubscriptionRepositoryImpl implements SubscriptionRepository {
  final SubscriptionRemoteDataSource _remoteDataSource;
  final EntitlementLocalDataSource _localDataSource;

  const SubscriptionRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
  );

  @override
  Future<EntitlementSnapshot> getEntitlements() async {
    final model = await _remoteDataSource.getEntitlements();
    return EntitlementSnapshot(
      entitlement: model,
      newlyUnlocked: model.newlyUnlocked,
    );
  }

  @override
  Future<void> acknowledgeEntitlementTrophies(List<String> codes) {
    return _remoteDataSource.acknowledgeEntitlementTrophies(codes);
  }

  @override
  Future<List<SubscriptionPlan>> getPlans() {
    return _remoteDataSource.getPlans();
  }

  @override
  Future<List<SubscriptionHistoryEntry>> getHistory({int limit = 20}) {
    return _remoteDataSource.getHistory(limit: limit);
  }

  @override
  Future<VerifyPurchaseResult> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? transactionId,
  }) async {
    final response = await _remoteDataSource.verifyPurchase(
      productId: productId,
      purchaseToken: purchaseToken,
      transactionId: transactionId,
    );
    return VerifyPurchaseResult(
      entitlement: response.entitlements,
      newlyUnlocked: response.newlyUnlocked,
    );
  }

  /// Cache tersimpan milik [userId], atau `null` bila belum ada.
  ///
  /// Kelayakan Pro dipangkas pada `expiresAt` di dalam [CachedEntitlements.
  /// toEntitlement] supaya perangkat yang lama offline tidak terus menampilkan
  /// Pro setelah masa aktifnya lewat.
  @override
  Future<CachedEntitlement?> readCachedEntitlements(String userId) async {
    final cached = await _localDataSource.getCached(userId);
    if (cached == null) return null;

    return CachedEntitlement(
      entitlement: cached.toEntitlement(),
      cachedAt: cached.cachedAt,
      freshUntil: cached.expiresAtTime,
    );
  }

  /// Menyimpan [entitlement] sebagai cache milik [userId].
  ///
  /// `Entitlement` polos tidak punya `toJson`, jadi model yang sama dipakai
  /// ulang agar bentuk cache tetap identik dengan response server.
  @override
  Future<void> cacheEntitlements(String userId, Entitlement entitlement) {
    final model = entitlement is EntitlementsModel
        ? entitlement
        : EntitlementsModel(
            tier: entitlement.tier,
            status: entitlement.status,
            expiresAt: entitlement.expiresAt,
            cancelAtPeriodEnd: entitlement.cancelAtPeriodEnd,
            features: entitlement.features,
            limits: entitlement.limits,
          );
    return _localDataSource.save(userId, model);
  }

  @override
  Future<void> clearCachedEntitlements(String userId) {
    return _localDataSource.clear(userId);
  }

  @override
  Future<List<String>> cachedEntitlementUserIds() {
    return _localDataSource.cachedUserIds();
  }
}
