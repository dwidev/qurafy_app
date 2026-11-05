import 'package:equatable/equatable.dart';

/// Periode penagihan sebuah paket (`docs/api-contract.md` §9.1.3
/// `billingPeriod`). Paket Gratis memakai nilai kosong di server, yang
/// dipetakan ke [BillingPeriod.none].
enum BillingPeriod { none, monthly, yearly }

/// Satu baris teks fitur siap tampil dari server (`featureItems`).
///
/// Server mengirim teks ini sudah jadi supaya copy paywall bisa diubah lewat
/// deploy server tanpa rilis aplikasi — klien tidak menyimpan salinannya.
class PlanFeatureItem extends Equatable {
  final String title;

  /// Kalimat pendukung; boleh tidak ada.
  final String? subtitle;

  const PlanFeatureItem({required this.title, this.subtitle});

  @override
  List<Object?> get props => [title, subtitle];
}

/// Paket langganan yang boleh ditawarkan klien (`docs/api-contract.md` §9.1.3).
///
/// **Tidak memuat harga.** Kontrak melarang katalog membawa harga: harga resmi
/// dibaca klien dari SDK toko (Play Billing / StoreKit) karena berbeda per
/// region, mata uang, dan pajak lokal. Yang dipasok server hanya identitas,
/// feature key untuk gating, teks fitur, SKU, dan urutan tampil.
class SubscriptionPlan extends Equatable {
  /// Identitas paket, mis. `free`, `pro_monthly`, `pro_yearly`.
  final String id;

  /// `free` atau `pro`.
  final String tier;

  final String displayName;

  final BillingPeriod billingPeriod;

  /// SKU per toko. Selalu kosong untuk paket Gratis.
  final Map<String, String> productIds;

  /// Feature key untuk gating — **bukan** teks yang ditampilkan.
  final List<String> features;

  /// Teks fitur siap tampil.
  final List<PlanFeatureItem> featureItems;

  /// Urutan tampil dari server; kecil lebih dulu.
  final int sortOrder;

  /// Ditandai server sebagai paket yang ditonjolkan.
  final bool highlighted;

  const SubscriptionPlan({
    required this.id,
    required this.tier,
    required this.displayName,
    this.billingPeriod = BillingPeriod.none,
    this.productIds = const {},
    this.features = const [],
    this.featureItems = const [],
    this.sortOrder = 0,
    this.highlighted = false,
  });

  /// Paket Gratis dikenali dari tier — server memakai `tier: "free"`.
  bool get isFree => tier != 'pro';

  bool get isYearly => billingPeriod == BillingPeriod.yearly;

  String? get playStoreProductId => productIds['play_store'];

  String? get appStoreProductId => productIds['app_store'];

  /// Benar bila paket punya SKU untuk salah satu toko. Dipakai untuk
  /// memutuskan apakah tombol beli ditampilkan.
  bool get isPurchasable =>
      (playStoreProductId ?? '').isNotEmpty ||
      (appStoreProductId ?? '').isNotEmpty;

  @override
  List<Object?> get props => [
    id,
    tier,
    displayName,
    billingPeriod,
    productIds,
    features,
    featureItems,
    sortOrder,
    highlighted,
  ];
}
