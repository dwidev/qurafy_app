import 'cubit/entitlement_state.dart';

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
