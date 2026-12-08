import 'dart:async';

import 'cubit/entitlement_cubit.dart';
import 'cubit/entitlement_state.dart';

/// Batas tunggu maksimum untuk status yang belum pasti sebelum navigasi.
///
/// Promo hanya tampil untuk pengguna yang **dipastikan** Gratis, tetapi
/// menahan navigasi demi itu punya harga. Satu kali in-flight request yang
/// normalnya selesai cepat; kalau jaringan lambat, pengguna tetap masuk beranda
/// setelah batas ini dan promo dilewati.
const Duration proPromotionResolveTimeout = Duration(milliseconds: 1200);

/// Promo Pro hanya boleh tampil bila status pengguna **dipastikan** Gratis.
///
/// Pengguna Pro (termasuk nilai dari cache atau yang basi) dan status yang
/// belum pasti — loading, error, belum dimulai — tidak menampilkan promo:
/// layar ini tidak boleh muncul maupun berkedip untuk pelanggan Pro. Jalur
/// amannya adalah beranda.
bool shouldShowProPromotion(EntitlementState state) => switch (state) {
  EntitlementLoaded(:final entitlement) => !entitlement.isPro,
  EntitlementFromCache(:final entitlement) => !entitlement.isPro,
  _ => false,
};

/// Status entitlement yang layak dipakai memutuskan tujuan setelah login.
///
/// Bila status sudah pasti (Gratis/Pro dari server atau cache) hasilnya
/// langsung dikembalikan tanpa memanggil server. Bila belum pasti, `start`
/// dipanggil sekali (cubit meng-*dedupe* panggilan yang sedang berjalan, jadi
/// `HomePage` yang juga memulai tidak menambah request) lalu menunggu state
/// pertama yang pasti paling lama [timeout]. Timeout, error, atau cubit yang
/// ditutup mengembalikan state apa adanya — pemanggil lalu jatuh ke beranda,
/// bukan promo.
Future<EntitlementState> resolvedEntitlementForPromotion(
  EntitlementCubit cubit, {
  required String language,
  Duration timeout = proPromotionResolveTimeout,
}) async {
  if (!_isUnknown(cubit.state)) return cubit.state;

  // Berlangganan sebelum `start` supaya emit pertama tidak terlewat.
  final resolved = cubit.stream.firstWhere((state) => !_isUnknown(state));
  unawaited(cubit.start(language: language));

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
