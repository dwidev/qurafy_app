import '../entities/entitlement.dart';
import '../entities/entitlement_snapshot.dart';
import '../entities/verify_purchase_result.dart';
import '../entities/subscription_history_entry.dart';
import '../entities/subscription_plan.dart';

abstract class SubscriptionRepository {
  /// Snapshot entitlement kanonis dari server (§9.1.1), termasuk lencana yang
  /// masih menunggu di-acknowledge.
  Future<EntitlementSnapshot> getEntitlements();

  /// Menandai [codes] sudah ditampilkan agar server tidak mengirimnya lagi.
  Future<void> acknowledgeEntitlementTrophies(List<String> codes);

  /// Katalog paket dari `GET /api/v1/subscriptions/plans` (§9.1.3), sudah
  /// terurut naik menurut `sortOrder`.
  Future<List<SubscriptionPlan>> getPlans();

  /// Riwayat langganan pengguna, terbaru lebih dulu.
  Future<List<SubscriptionHistoryEntry>> getHistory({int limit = 20});

  /// Memverifikasi pembelian toko ke `POST /api/v1/subscriptions/verify`
  /// (§9.1.4) dan mengembalikan entitlement terbaru.
  Future<VerifyPurchaseResult> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? transactionId,
  });

  /// Snapshot terakhir yang tersimpan di perangkat untuk [userId].
  ///
  /// Mengembalikan `null` bila belum pernah disimpan atau cache rusak.
  /// Kelayakan Pro sudah dipangkas pada `expiresAt`; kesegaran cache tersedia
  /// lewat [CachedEntitlement.isFresh] supaya pemanggil bisa memutuskan apakah
  /// masih perlu bertanya ke server.
  Future<CachedEntitlement?> readCachedEntitlements(String userId);

  /// Menyimpan snapshot hasil server untuk [userId].
  Future<void> cacheEntitlements(String userId, Entitlement entitlement);

  /// Menghapus cache milik [userId] (dipakai saat logout).
  Future<void> clearCachedEntitlements(String userId);

  /// Semua pengguna yang masih punya cache entitlement di perangkat ini.
  Future<List<String>> cachedEntitlementUserIds();
}

/// Hasil pembacaan cache: entitlement plus kapan ia ditulis.
class CachedEntitlement {
  final Entitlement entitlement;
  final DateTime cachedAt;

  /// Sampai kapan snapshot ini masih mewakili keadaan server.
  final DateTime freshUntil;

  const CachedEntitlement({
    required this.entitlement,
    required this.cachedAt,
    required this.freshUntil,
  });

  bool isFresh([DateTime? now]) =>
      (now ?? DateTime.now().toUtc()).isBefore(freshUntil);
}
