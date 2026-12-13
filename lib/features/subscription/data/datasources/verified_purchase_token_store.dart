import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_preference_store.dart';

/// Bukti pembelian yang sudah diterima server, per pengguna.
///
/// Dipakai supaya resume/restore tidak mengirim POST `/verify` untuk token yang
/// sama berulang kali. Bukan kredensial: token hanya bernilai bersama akun yang
/// membelinya, jadi disimpan di preferensi perangkat, bukan secure storage.
@lazySingleton
class VerifiedPurchaseTokenStore {
  final QurafyPreferenceStore _prefs;

  const VerifiedPurchaseTokenStore(this._prefs);

  /// Batas atas agar daftar tidak tumbuh selamanya; token terlama dibuang.
  static const int maxTokens = 20;

  static String keyFor(String userId) => 'verified_purchase_tokens_$userId';

  /// Token terverifikasi milik [userId], terlama lebih dulu.
  List<String> read(String userId) =>
      _prefs.read<List<String>>(keyFor(userId)) ?? const [];

  /// Catat [token] sebagai terverifikasi; token yang sama dipindah ke ujung.
  Future<void> add(String userId, String token) {
    final tokens = read(userId).toList()..remove(token);
    tokens.add(token);
    if (tokens.length > maxTokens) {
      tokens.removeRange(0, tokens.length - maxTokens);
    }
    return _prefs.write(keyFor(userId), tokens);
  }

  /// Hapus satu token yang sudah di-consume (tidak lagi owned di Play).
  Future<void> remove(String userId, String token) {
    final tokens = read(userId).where((item) => item != token).toList();
    return _prefs.write(keyFor(userId), tokens);
  }

  /// Logout: lupakan token milik [userId]. Best-effort, tidak pernah melempar.
  Future<void> clear(String userId) async {
    try {
      await _prefs.remove(keyFor(userId));
    } catch (_) {
      // Penyimpanan gagal bukan alasan menggagalkan logout.
    }
  }
}
