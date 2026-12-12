import '../../domain/entities/entitlement.dart';

class EntitlementsModel extends Entitlement {
  /// Lencana yang masih menunggu di-acknowledge pada response server ini.
  ///
  /// Tidak ikut [toJson] / cache: nilainya hanya boleh datang dari response
  /// live supaya paint cache tidak memunculkan ulang lencana yang sudah di-ack.
  final List<String> newlyUnlocked;

  const EntitlementsModel({
    super.tier,
    super.status,
    super.expiresAt,
    super.cancelAtPeriodEnd,
    super.features,
    super.limits,
    super.trialEligible,
    super.hasPurchases,
    this.newlyUnlocked = const [],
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
      trialEligible: json['trialEligible'] as bool? ?? true,
      hasPurchases: json['hasPurchases'] as bool? ?? true,
      newlyUnlocked: _parseCodes(json['newlyUnlocked']),
    );
  }

  /// Kode yang bukan string diabaikan; bentuk tak dikenal dianggap kosong.
  static List<String> _parseCodes(Object? raw) =>
      raw is List ? raw.whereType<String>().toList(growable: false) : const [];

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

  /// Kebalikan dari [EntitlementsModel.fromJson], dipakai cache lokal.
  ///
  /// Bentuknya sengaja identik dengan response §9.1.1 supaya pembacaan cache
  /// memakai parser yang sama — satu sumber format, tanpa jalur parsing kedua
  /// yang bisa menyimpang. `newlyUnlocked` sengaja tidak ditulis.
  Map<String, dynamic> toJson() => {
    'tier': tier == SubscriptionTier.pro ? 'pro' : 'free',
    'status': _statusToJson(status),
    'expiresAt': expiresAt?.toIso8601String(),
    'cancelAtPeriodEnd': cancelAtPeriodEnd,
    'trialEligible': trialEligible,
    'hasPurchases': hasPurchases,
    'features': features,
    'limits': {
      'maxDaysPerPause': limits.maxDaysPerPause,
      'maxPausesPerPlan': limits.maxPausesPerPlan,
      'maxTotalShiftDays': limits.maxTotalShiftDays,
      'maxRemindersPerDay': limits.maxRemindersPerDay,
    },
  };

  static String _statusToJson(SubscriptionStatus status) => switch (status) {
    SubscriptionStatus.none => 'none',
    SubscriptionStatus.active => 'active',
    SubscriptionStatus.grace => 'grace',
    SubscriptionStatus.expired => 'expired',
    SubscriptionStatus.refunded => 'refunded',
    SubscriptionStatus.revoked => 'revoked',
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
