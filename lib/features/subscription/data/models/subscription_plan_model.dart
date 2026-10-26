import '../../domain/entities/subscription_plan.dart';

class PlanFeatureItemModel extends PlanFeatureItem {
  const PlanFeatureItemModel({required super.title, super.subtitle});

  /// Membaca satu butir fitur dari JSON katalog.
  ///
  /// Subtitle kosong diperlakukan sama seperti tidak ada, supaya kartu tidak
  /// merender baris teks kosong.
  factory PlanFeatureItemModel.fromJson(Map<String, dynamic> json) {
    final subtitle = json['subtitle'] as String?;
    return PlanFeatureItemModel(
      title: (json['title'] as String?)?.trim() ?? '',
      subtitle: (subtitle == null || subtitle.trim().isEmpty)
          ? null
          : subtitle.trim(),
    );
  }
}

class SubscriptionPlanModel extends SubscriptionPlan {
  const SubscriptionPlanModel({
    required super.id,
    required super.tier,
    required super.displayName,
    super.billingPeriod,
    super.productIds,
    super.features,
    super.featureItems,
    super.sortOrder,
    super.highlighted,
  });

  /// Membaca satu elemen `plans[]` (§9.1.3).
  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlanModel(
      id: (json['id'] as String?) ?? '',
      tier: (json['tier'] as String?) ?? 'free',
      displayName: (json['displayName'] as String?) ?? '',
      billingPeriod: _parseBillingPeriod(json['billingPeriod'] as String?),
      productIds: _parseProductIds(json['productIds']),
      features: (json['features'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      featureItems: (json['featureItems'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PlanFeatureItemModel.fromJson)
          .toList(),
      sortOrder: _asInt(json['sortOrder']),
      highlighted: json['highlighted'] as bool? ?? false,
    );
  }

  /// Membaca periode tagihan dari JSON katalog.
  ///
  /// Paket Gratis mengirim string kosong, dan nilai tak dikenal juga jatuh ke
  /// [BillingPeriod.none] — paket tetap tampil daripada menghilang dari
  /// katalog hanya karena periodenya tidak dikenali.
  static BillingPeriod _parseBillingPeriod(String? raw) {
    return switch (raw) {
      'monthly' => BillingPeriod.monthly,
      'yearly' => BillingPeriod.yearly,
      _ => BillingPeriod.none,
    };
  }

  /// `productIds` hanya ada untuk paket berbayar dan bisa tidak dikirim sama
  /// sekali; entri kosong dibuang agar `isPurchasable` tidak salah nilai.
  static Map<String, String> _parseProductIds(Object? raw) {
    if (raw is! Map) return const {};
    final result = <String, String>{};
    raw.forEach((key, value) {
      final id = value?.toString().trim() ?? '';
      if (id.isNotEmpty) result[key.toString()] = id;
    });
    return result;
  }

  /// `sortOrder` bisa datang sebagai `int` atau `num` tergantung encoder JSON.
  static int _asInt(Object? raw) => switch (raw) {
    final int v => v,
    final num v => v.toInt(),
    _ => 0,
  };
}
