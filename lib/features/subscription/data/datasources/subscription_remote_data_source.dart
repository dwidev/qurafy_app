import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/entitlements_model.dart';
import '../models/verify_purchase_response.dart';
import '../models/subscription_history_entry_model.dart';
import '../models/subscription_plan_model.dart';

abstract class SubscriptionRemoteDataSource {
  Future<EntitlementsModel> getEntitlements();

  /// Mengosongkan antrean lencana yang belum di-acknowledge (§9.1.1).
  Future<void> acknowledgeEntitlementTrophies(List<String> codes);

  Future<List<SubscriptionPlanModel>> getPlans();

  /// Riwayat langganan pengguna dari `GET /api/v1/me/subscriptions/history`.
  Future<List<SubscriptionHistoryEntryModel>> getHistory({int limit = 20});

  /// Memverifikasi bukti pembelian Play Store (§9.1.4) dan mengembalikan
  /// entitlement terbaru.
  Future<VerifyPurchaseResponse> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? transactionId,
  });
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
  Future<void> acknowledgeEntitlementTrophies(List<String> codes) async {
    await _client.post(
      ApiEndpoints.entitlementsAcknowledge,
      data: {'codes': codes},
    );
  }

  /// Mengambil katalog paket dari server.
  ///
  /// Response sebenarnya memakai envelope standar `{code, message, data}`
  /// dengan katalog di `data.plans`, sedangkan contoh di `docs/api-contract.md`
  /// §9.1.3 hanya memperlihatkan isi `data` tanpa wrapper. Kedua bentuk
  /// diterima supaya kontrak yang terdokumentasi dan bentuk nyata sama-sama
  /// aman.
  @override
  Future<List<SubscriptionPlanModel>> getPlans() async {
    final response = await _client.get(ApiEndpoints.subscriptionPlans);
    final raw = response.data as Map<String, dynamic>;

    final body = raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : raw;
    final plans = body['plans'] as List<dynamic>? ?? const [];

    return plans
        .whereType<Map<String, dynamic>>()
        .map(SubscriptionPlanModel.fromJson)
        .toList();
  }

  @override
  Future<List<SubscriptionHistoryEntryModel>> getHistory({
    int limit = 20,
  }) async {
    final response = await _client.get(
      ApiEndpoints.subscriptionHistory,
      queryParameters: {'limit': limit},
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>? ?? raw;
    final entries = data['entries'] as List<dynamic>? ?? const [];

    return entries
        .whereType<Map<String, dynamic>>()
        .map(SubscriptionHistoryEntryModel.tryFromJson)
        .whereType<SubscriptionHistoryEntryModel>()
        .toList();
  }

  /// `transactionId` hanya dikirim bila ada; server memakainya untuk
  /// idempotensi, sedangkan `purchaseToken` tetap wajib.
  @override
  Future<VerifyPurchaseResponse> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? transactionId,
  }) async {
    final response = await _client.post(
      ApiEndpoints.subscriptionVerify,
      data: {
        'provider': 'play_store',
        'productId': productId,
        'purchaseToken': purchaseToken,
        if (transactionId != null && transactionId.isNotEmpty)
          'transactionId': transactionId,
      },
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as Map<String, dynamic>? ?? raw;
    return VerifyPurchaseResponse.fromJson(data);
  }
}
