import '../../domain/entities/entitlement.dart';
import 'entitlements_model.dart';

/// Amplop cache untuk satu snapshot entitlement.
///
/// Isinya dua hal: payload mentah berbentuk response §9.1.1 (supaya dibaca
/// ulang dengan parser yang sama) dan waktu penulisannya, yang dipakai untuk
/// menghitung kesegaran cache.
class CachedEntitlements {
  final EntitlementsModel entitlements;
  final DateTime cachedAt;

  const CachedEntitlements({
    required this.entitlements,
    required this.cachedAt,
  });

  /// Umur cache untuk pengguna Free.
  ///
  /// Free tidak punya `expiresAt`, jadi kesegaran tidak bisa diturunkan dari
  /// langganan. Satu hari dipilih supaya pengguna yang baru upgrade tidak
  /// tertahan di tampilan Free lebih lama dari itu bila refresh gagal terus.
  static const Duration freeBeltWindow = Duration(days: 1);

  /// Batas atas umur cache untuk pengguna Pro.
  ///
  /// Pro tanpa `expiresAt` berarti akses tanpa akhir (mis. "Anggota Pendiri").
  /// Cache-nya tetap tidak boleh abadi: pembatalan/refund yang tidak terkirim
  /// ke perangkat ini hanya akan terlihat setelah TTL lewat.
  static const Duration proBeltWindow = Duration(days: 7);

  /// Batas maksimal cache Pro ber-`expiresAt` mengikuti masa aktifnya.
  ///
  /// Masa aktif satu tahun bukan alasan menahan cache selama setahun:
  /// refund dan pencabutan oleh operator tidak mengubah `expiresAt`, jadi
  /// tanpa batas atas ini keduanya tidak akan pernah terlihat di perangkat.
  static const Duration proExpiryCap = Duration(days: 7);

  /// Sampai kapan cache dianggap masih mewakili keadaan server.
  ///
  /// Cache dipakai sebagai sumber utama selama masih segar; server baru
  /// dipanggil setelah lewat batas ini. Karena itu batasnya dibuat seketat
  /// mungkin tanpa memicu request yang tidak perlu:
  ///
  /// - Pro ber-`expiresAt`: `expiresAt`, tetapi tidak lebih dari
  ///   [proExpiryCap] sejak ditulis.
  /// - Pro tanpa `expiresAt`: [proBeltWindow] sejak ditulis.
  /// - Free: [freeBeltWindow] sejak ditulis.
  ///
  /// Perhitungan memakai `cachedAt`, bukan `DateTime.now()`, karena TTL adalah
  /// sifat snapshot saat ditulis — nilainya harus deterministik dan bisa diuji.
  /// Untuk Pro ber-`expiresAt`, yang dipakai adalah yang paling cepat antara
  /// masa aktif habis dan batas refresh.
  DateTime get expiresAtTime {
    final entitlement = entitlements;
    if (entitlement.isEntitledAt(cachedAt)) {
      final proExpiry = entitlement.expiresAt;
      final beltCeiling = cachedAt.add(proBeltWindow);
      if (proExpiry == null) return beltCeiling;

      final refreshCeiling = cachedAt.add(proExpiryCap);
      return proExpiry.isBefore(refreshCeiling) ? proExpiry : refreshCeiling;
    }
    return cachedAt.add(freeBeltWindow);
  }

  /// `true` bila cache masih boleh dipakai sebagai sumber kebenaran sementara.
  ///
  /// [now] selalu dihitung dalam UTC agar tidak terpengaruh perubahan zona
  /// waktu perangkat; `expiresAt` dari server juga UTC.
  bool isFresh([DateTime? now]) =>
      (now ?? DateTime.now().toUtc()).isBefore(expiresAtTime);

  /// Snapshot yang boleh dipakai tanpa menunggu jaringan: kelayakan Pro
  /// dipangkas pada `expiresAt` bila jam perangkat sudah melewatinya.
  ///
  /// Tujuannya menutup celah paling merugikan: perangkat offline yang jamnya
  /// sudah lewat masa aktif tetap menampilkan Pro karena tidak pernah refresh.
  /// Status langganan asli dipertahankan saat turun ke Free supaya UI masih
  /// bisa menjelaskan keadaannya kepada pengguna.
  Entitlement toEntitlement([DateTime? now]) {
    final entitlement = entitlements;
    final at = now ?? DateTime.now().toUtc();

    if (entitlement.isEntitledAt(at)) return entitlement;
    if (entitlement.tier != SubscriptionTier.pro) return entitlement;

    return EntitlementsModel(
      tier: SubscriptionTier.free,
      status: entitlement.status,
      expiresAt: entitlement.expiresAt,
      cancelAtPeriodEnd: entitlement.cancelAtPeriodEnd,
      features: const [],
      limits: EntitlementLimits.free,
      trialEligible: entitlement.trialEligible,
      hasPurchases: entitlement.hasPurchases,
    );
  }

  Map<String, dynamic> toJson() => {
    'cachedAt': cachedAt.toUtc().toIso8601String(),
    'entitlement': entitlements.toJson(),
  };

  /// `null` bila envelope rusak — cache yang tidak terbaca diperlakukan sama
  /// seperti cache kosong, bukan kegagalan yang perlu dilaporkan ke layar.
  static CachedEntitlements? tryFromJson(Map<String, dynamic> json) {
    final cachedAt = DateTime.tryParse(json['cachedAt'] as String? ?? '');
    final payload = json['entitlement'];
    if (cachedAt == null || payload is! Map<String, dynamic>) return null;

    return CachedEntitlements(
      entitlements: EntitlementsModel.fromJson(payload),
      cachedAt: cachedAt.toUtc(),
    );
  }
}
