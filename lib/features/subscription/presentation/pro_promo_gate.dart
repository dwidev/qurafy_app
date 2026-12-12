import 'dart:async';

import 'cubit/entitlement_cubit.dart';
import 'cubit/entitlement_state.dart';

/// Batas tunggu maksimum untuk status yang belum pasti sebelum navigasi.
///
/// Promo tampil untuk pengguna yang bukan Pro, tetapi menahan navigasi demi itu
/// punya harga. Satu kali in-flight request yang normalnya selesai cepat; kalau
/// jaringan lambat, pengguna tetap masuk **promo** setelah batas ini kecuali
/// status sudah berubah menjadi Pro.
const Duration proPromotionResolveTimeout = Duration(milliseconds: 1200);

/// Promo Pro disembunyikan **hanya** untuk status Pro yang sudah pasti.
///
/// Pengguna Pro (termasuk nilai dari cache atau yang basi) tidak menampilkan
/// promo, sedangkan pengguna Gratis dan status yang gagal dimuat tetap
/// menampilkannya. Status yang belum pasti (initial/loading) belum dirender;
/// pemanggil menunggu keputusan sampai batas waktu lalu menampilkan promo bila
/// status tidak berubah menjadi Pro.
bool shouldShowProPromotion(EntitlementState state) => switch (state) {
  EntitlementLoaded(:final entitlement) => !entitlement.isPro,
  EntitlementFromCache(:final entitlement) => !entitlement.isPro,
  EntitlementStale(:final entitlement) => !entitlement.isPro,
  EntitlementError() => true,
  _ => false,
};

/// Status entitlement yang layak dipakai memutuskan tujuan setelah login.
///
/// Bila status sudah pasti (Gratis/Pro dari server atau cache) hasilnya
/// langsung dikembalikan tanpa memanggil server. Bila belum pasti, `start`
/// dipanggil sekali (cubit meng-*dedupe* panggilan yang sedang berjalan, jadi
/// `HomePage` yang juga memulai tidak menambah request) lalu menunggu state
/// pertama yang pasti paling lama [timeout]. Timeout, error, atau cubit yang
/// ditutup mengembalikan state apa adanya — pemanggil lalu menampilkan promo
/// kecuali status sudah pasti Pro.
Future<EntitlementState> resolvedEntitlementForPromotion(
  EntitlementCubit cubit, {
  required String language,
  String? activeUserId,
  Duration timeout = proPromotionResolveTimeout,
}) async {
  final owned = activeUserId == null || cubit.isStateOwnedBy(activeUserId);
  if (owned && !_isUnknown(cubit.state)) return cubit.state;

  // Berlangganan sebelum memulai request supaya emit pertama tidak terlewat.
  // Saat pemilik state bukan pengguna aktif, refresh dipaksa: state akun lama
  // tidak boleh dipakai memutuskan tujuan akun baru.
  final resolved = cubit.stream.firstWhere(
    (state) =>
        !_isUnknown(state) &&
        (activeUserId == null || cubit.isStateOwnedBy(activeUserId)),
  );
  if (_isUnknown(cubit.state)) {
    unawaited(cubit.start(language: language));
  } else {
    unawaited(cubit.refreshNow(language: language));
  }

  try {
    return await resolved.timeout(timeout);
  } on TimeoutException {
    return cubit.state;
  } on StateError {
    // Cubit ditutup (logout) sebelum status pasti.
    return cubit.state;
  }
}

bool _isUnknown(EntitlementState state) =>
    state is EntitlementInitial || state is EntitlementLoading;
