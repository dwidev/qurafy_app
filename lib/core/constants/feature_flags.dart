/// Saklar rilis untuk fitur yang kodenya sudah ada tapi belum boleh tampil.
///
/// Nilainya konstanta compile-time, bukan remote config: ini pengaman rilis,
/// bukan eksperimen produk. Karena `const`, build rilis ikut membuang cabang
/// kode yang mati.
class FeatureFlags {
  const FeatureFlags._();

  /// Kunci aplikasi lain lewat Screen Time (`FamilyControls` + `ManagedSettings`).
  ///
  /// Dimatikan selama team ini belum memegang entitlement Family Controls dari
  /// Apple. Tanpa entitlement, `AuthorizationCenter` tidak bisa memberi izin,
  /// jadi picker tidak akan pernah terbuka dan shield tidak pernah terpasang.
  /// Menampilkan tile-nya hanya menjanjikan hal yang belum bisa dipenuhi.
  ///
  /// Efek saat `false`:
  /// - blok Focus Mode di sheet fokus tidak dirender sama sekali — saklar fokus
  ///   dan tile "Kunci Aplikasi Lain" ikut hilang,
  /// - sesi membaca berjalan sebagai sesi biasa, tanpa mode imersif dan tanpa
  ///   penahan tombol keluar,
  /// - `FocusLockService` tidak menyentuh MethodChannel sama sekali.
  ///
  /// Nyalakan kembali (`true`) setelah entitlement terpasang di App ID dan uji
  /// manual di device lulus. Langkahnya ada di
  /// `docs/focus-mode-phase3-ios-native-guide.md`.
  static const bool focusLockEnabled = false;
}
