import '../../domain/entities/entitlement.dart';

class EntitlementsModel extends Entitlement {
  const EntitlementsModel({
    super.tier,
    super.status,
    super.expiresAt,
    super.cancelAtPeriodEnd,
    super.features,
    super.limits,
  });

  static const freeDefault = EntitlementsModel();

  factory EntitlementsModel.fromJson(Map<String, dynamic> json) {
    return EntitlementsModel(
      tier: json['tier'] == 'pro'
          ? SubscriptionTier.pro
          : SubscriptionTier.free,
      status: _parseStatus(json['status'] as String?),
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
      cancelAtPeriodEnd: json['cancelAtPeriodEnd'] as bool? ?? false,
      features: (json['features'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      limits: _parseLimits(json['limits'] as Map<String, dynamic>?),
    );
  }

  /// Membaca `limits` (§9.1.1). Field yang hilang jatuh ke default paket Gratis
  /// supaya response lama tetap aman; `0` dipertahankan sebagai "tanpa batas".
  static EntitlementLimits _parseLimits(Map<String, dynamic>? json) {
    if (json == null) return EntitlementLimits.free;
    const fallback = EntitlementLimits.free;
    return EntitlementLimits(
      maxDaysPerPause: _asInt(
        json['maxDaysPerPause'],
        fallback.maxDaysPerPause,
      ),
      maxPausesPerPlan: _asInt(
        json['maxPausesPerPlan'],
        fallback.maxPausesPerPlan,
      ),
      maxTotalShiftDays: _asInt(
        json['maxTotalShiftDays'],
        fallback.maxTotalShiftDays,
      ),
      maxRemindersPerDay: _asInt(
        json['maxRemindersPerDay'],
        fallback.maxRemindersPerDay,
      ),
    );
  }

  static int _asInt(Object? raw, int fallback) => switch (raw) {
    final int v => v,
    final num v => v.toInt(),
    _ => fallback,
  };

  static SubscriptionStatus _parseStatus(String? raw) {
    switch (raw) {
      case 'active':
        return SubscriptionStatus.active;
      case 'grace':
        return SubscriptionStatus.grace;
      case 'expired':
        return SubscriptionStatus.expired;
      case 'refunded':
        return SubscriptionStatus.refunded;
      case 'revoked':
        return SubscriptionStatus.revoked;
      default:
        return SubscriptionStatus.none;
    }
  }
}
