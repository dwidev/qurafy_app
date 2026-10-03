import '../../domain/entities/entitlement.dart';

class EntitlementsModel extends Entitlement {
  const EntitlementsModel({
    super.tier,
    super.status,
    super.expiresAt,
    super.cancelAtPeriodEnd,
    super.features,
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
    );
  }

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
