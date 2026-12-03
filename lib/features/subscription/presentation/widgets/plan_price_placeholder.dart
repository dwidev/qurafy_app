import 'package:flutter/widgets.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/subscription_plan.dart';

/// Harga **sementara** sampai IAP terpasang.
///
/// `docs/api-contract.md` §9.1.3: katalog server sengaja **tidak** memuat
/// harga. Harga resmi wajib dibaca klien dari SDK toko (Play Billing /
/// StoreKit) karena berbeda per region, mata uang, dan pajak lokal.
///
/// Nilai di bawah hanya placeholder pengembangan. Saat IAP masuk, ganti isi
/// file ini dengan nilai dari SDK toko — kartu paket tidak perlu diubah.
const Map<BillingPeriod, String> kPlanPricePlaceholders = {
  BillingPeriod.monthly: 'Rp29.000',
  BillingPeriod.yearly: 'Rp199.000',
};

/// Harga "normal" (tanpa diskon) untuk dicoret, memberi kesan hemat.
///
/// Tahunan: ekuivalen harga bulanan × 12 bulan. Bulanan: harga standar tanpa
/// promo, supaya kedua paket berbayar sama-sama tampak mendapat potongan.
const Map<BillingPeriod, String> kPlanStrikePricePlaceholders = {
  BillingPeriod.monthly: 'Rp59.000',
  BillingPeriod.yearly: 'Rp349.000',
};

/// Harga coret untuk ditampilkan (mis. harga bulanan × 12), atau `null` bila
/// paket tidak punya harga pembanding.
String? planStrikePricePlaceholder(SubscriptionPlan plan) {
  if (plan.isFree) return null;
  return kPlanStrikePricePlaceholders[plan.billingPeriod];
}

/// Harga contoh untuk ditampilkan, atau `null` bila paket tidak berbayar.
///
/// `null` bukan kegagalan: paket Gratis memang tidak punya harga.
String? planPricePlaceholder(SubscriptionPlan plan) {
  if (plan.isFree) return null;
  return kPlanPricePlaceholders[plan.billingPeriod];
}

/// Label periode untuk teks pendamping harga.
String planPeriodLabel(SubscriptionPlan plan) => switch (plan.billingPeriod) {
  BillingPeriod.monthly => 'bulan',
  BillingPeriod.yearly => 'tahun',
  BillingPeriod.none => 'selamanya',
};

/// Label periode terlokalisasi untuk teks pendamping harga.
String localizedPlanPeriodLabel(BuildContext context, SubscriptionPlan plan) {
  final l10n = context.l10n;
  return switch (plan.billingPeriod) {
    BillingPeriod.monthly => l10n.subPeriodMonth,
    BillingPeriod.yearly => l10n.subPeriodYear,
    BillingPeriod.none => l10n.subPeriodForever,
  };
}

/// Penanda bahwa harga masih contoh, bukan harga final dari toko.
const String kPlanPricePlaceholderNotice = 'harga contoh';
