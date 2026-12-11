import '../domain/entities/billing_product.dart';
import '../domain/entities/subscription_plan.dart';

/// Apakah trial boleh ditawarkan di halaman yang menampilkan [plans].
///
/// Play menyembunyikan offer trial per produk: akun yang sudah memakai trial
/// bisa kehilangan offer di satu paket tetapi tidak di paket lain. Karena itu
/// trial hanya ditampilkan bila **semua** paket berbayar punya offer trial,
/// supaya pengguna tidak bisa mengklaim trial kedua lewat paket lain.
///
/// Konservatif: paket tanpa produk termuat (`productFor` null) mematikan gate,
/// sehingga badge/CTA tidak berkedip ke trial saat katalog toko belum siap.
bool isTrialAvailable({
  required Iterable<SubscriptionPlan> plans,
  required BillingProduct? Function(String? productId) productFor,
  required bool trialEligible,
}) {
  if (!trialEligible) return false;

  final paidPlans = plans.where((plan) => !plan.isFree).toList();
  if (paidPlans.isEmpty) return false;

  return paidPlans.every(
    (plan) => productFor(plan.playStoreProductId)?.hasFreeTrial ?? false,
  );
}
