import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/subscription/data/models/cached_entitlements.dart';
import 'package:qurafy_app/features/subscription/data/models/entitlements_model.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';

void main() {
  final now = DateTime.utc(2026, 3, 1, 12);

  EntitlementsModel proUntil(DateTime expiresAt) => EntitlementsModel(
    tier: SubscriptionTier.pro,
    status: SubscriptionStatus.active,
    expiresAt: expiresAt,
    features: const ['analytics_history'],
  );

  group('CachedEntitlements.toJson / tryFromJson', () {
    test('round-trips every field', () {
      final original = CachedEntitlements(
        entitlements: EntitlementsModel(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.grace,
          expiresAt: DateTime.utc(2026, 12, 31),
          cancelAtPeriodEnd: true,
          features: const ['archive_export', 'weekly_recap'],
          limits: const EntitlementLimits(
            maxDaysPerPause: 0,
            maxPausesPerPlan: 0,
            maxTotalShiftDays: 0,
            maxRemindersPerDay: 3,
          ),
        ),
        cachedAt: now,
      );

      final restored = CachedEntitlements.tryFromJson(original.toJson())!;

      expect(restored.entitlements, original.entitlements);
      expect(restored.cachedAt, now);
      expect(restored.entitlements.limits.isPauseUnlimited, true);
    });

    test('returns null when cachedAt is missing or unparsable', () {
      final json = CachedEntitlements(
        entitlements: const EntitlementsModel(),
        cachedAt: now,
      ).toJson();

      expect(
        CachedEntitlements.tryFromJson({...json}..remove('cachedAt')),
        isNull,
      );
      expect(
        CachedEntitlements.tryFromJson({...json, 'cachedAt': 'not-a-date'}),
        isNull,
      );
    });

    test('returns null when the entitlement payload is not a map', () {
      expect(
        CachedEntitlements.tryFromJson({
          'cachedAt': now.toIso8601String(),
          'entitlement': 'oops',
        }),
        isNull,
      );
    });

    test('never persists newlyUnlocked in the cache', () {
      final original = CachedEntitlements(
        entitlements: EntitlementsModel(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.active,
          newlyUnlocked: const ['first_pro_member'],
        ),
        cachedAt: now,
      );

      final json = original.toJson();
      expect((json['entitlement'] as Map).containsKey('newlyUnlocked'), false);

      final restored = CachedEntitlements.tryFromJson(json)!;
      expect(restored.entitlements.newlyUnlocked, isEmpty);
    });
  });

  group('CachedEntitlements.expiresAtTime', () {
    test('pro with a short expiry expires exactly at that moment', () {
      // Masa aktif lebih pendek dari batas refresh: expiresAt yang menang.
      final expiry = DateTime.utc(2026, 3, 5);
      final cached = CachedEntitlements(
        entitlements: proUntil(expiry),
        cachedAt: now,
      );

      expect(cached.expiresAtTime, expiry);
      expect(cached.isFresh(DateTime.utc(2026, 3, 4)), true);
      expect(cached.isFresh(expiry), false);
    });

    test('pro with a long expiry is capped by the refresh window', () {
      // Masa aktif 6 bulan bukan alasan menahan cache 6 bulan: refund dan
      // pencabutan operator tidak mengubah expiresAt, jadi tanpa batas atas
      // keduanya tidak akan pernah terlihat di perangkat.
      final expiry = DateTime.utc(2026, 6, 1);
      final cached = CachedEntitlements(
        entitlements: proUntil(expiry),
        cachedAt: now,
      );

      expect(cached.expiresAtTime, now.add(CachedEntitlements.proExpiryCap));
      expect(cached.expiresAtTime.isBefore(expiry), true);
    });

    test('pro without expiresAt falls back to the belt window', () {
      final cached = CachedEntitlements(
        entitlements: EntitlementsModel(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.active,
        ),
        cachedAt: now,
      );

      expect(cached.expiresAtTime, now.add(CachedEntitlements.proBeltWindow));
    });

    test('expired pro falls back to the free belt window', () {
      // Snapshot Pro yang masa aktifnya sudah lewat saat dibaca tidak boleh
      // mendapat jatah TTL Pro lebih lama.
      final cached = CachedEntitlements(
        entitlements: proUntil(DateTime.utc(2026, 2, 1)),
        cachedAt: now,
      );

      expect(cached.expiresAtTime, now.add(CachedEntitlements.freeBeltWindow));
    });

    test('free uses the free belt window', () {
      final cached = CachedEntitlements(
        entitlements: const EntitlementsModel(),
        cachedAt: now,
      );

      expect(cached.expiresAtTime, now.add(CachedEntitlements.freeBeltWindow));
    });
  });

  group('CachedEntitlements.toEntitlement', () {
    test('keeps pro while the subscription is still active', () {
      final cached = CachedEntitlements(
        entitlements: proUntil(DateTime.utc(2026, 6, 1)),
        cachedAt: now,
      );

      final entitlement = cached.toEntitlement(now);
      expect(entitlement.isEntitledAt(now), true);
      expect(entitlement.features, contains('analytics_history'));
    });

    test('downgrades to free once expiresAt has passed', () {
      final expired = DateTime.utc(2026, 2, 1);
      final cached = CachedEntitlements(
        entitlements: proUntil(expired),
        cachedAt: now,
      );

      final entitlement = cached.toEntitlement(now);
      expect(entitlement.isEntitledAt(now), false);
      expect(entitlement.hasFeature('analytics_history'), false);
      expect(entitlement.limits, EntitlementLimits.free);
      // Status asli dipertahankan supaya UI masih bisa menjelaskan keadaannya.
      expect(entitlement.status, SubscriptionStatus.active);
      expect(entitlement.expiresAt, expired);
    });

    test('downgrades pro whose status no longer grants access', () {
      final cached = CachedEntitlements(
        entitlements: EntitlementsModel(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.refunded,
          expiresAt: DateTime.utc(2026, 6, 1),
          features: const ['analytics_history'],
        ),
        cachedAt: now,
      );

      final entitlement = cached.toEntitlement(now);
      expect(entitlement.isEntitledAt(now), false);
      expect(entitlement.limits, EntitlementLimits.free);
      expect(entitlement.status, SubscriptionStatus.refunded);
    });

    test('free snapshot is returned untouched', () {
      final cached = CachedEntitlements(
        entitlements: const EntitlementsModel(),
        cachedAt: now,
      );

      expect(cached.toEntitlement(now), const EntitlementsModel());
    });
  });
}
