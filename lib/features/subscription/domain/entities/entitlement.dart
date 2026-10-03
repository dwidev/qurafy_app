import 'package:equatable/equatable.dart';

enum SubscriptionTier { free, pro }

enum SubscriptionStatus { none, active, grace, expired, refunded, revoked }

class Entitlement extends Equatable {
  final SubscriptionTier tier;
  final SubscriptionStatus status;
  final DateTime? expiresAt;
  final bool cancelAtPeriodEnd;
  final List<String> features;

  const Entitlement({
    this.tier = SubscriptionTier.free,
    this.status = SubscriptionStatus.none,
    this.expiresAt,
    this.cancelAtPeriodEnd = false,
    this.features = const [],
  });

  static const free = Entitlement();

  bool get isPro => tier == SubscriptionTier.pro;
  bool hasFeature(String key) => isPro && features.contains(key);

  @override
  List<Object?> get props => [
    tier,
    status,
    expiresAt,
    cancelAtPeriodEnd,
    features,
  ];
}
