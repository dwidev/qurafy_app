import 'package:equatable/equatable.dart';

enum SubscriptionTier { free, pro }

enum SubscriptionStatus { none, active, grace, expired, refunded, revoked }

/// Batas produk per paket (`docs/api-contract.md` §9.1.1 `limits`).
///
/// Server adalah sumber kebenaran angka ini; klien **tidak** menyimpan
/// salinannya. Nilai `0` berarti **tanpa batas** (unmetered) — Pro memakai 0
/// untuk seluruh batas jeda.
///
/// Default di sini hanya jaring pengaman bila response lama belum memuat
/// `limits`; angkanya mengikuti nilai paket Gratis.
class EntitlementLimits extends Equatable {
  /// Panjang satu jeda, inklusif. `0` = tanpa batas.
  final int maxDaysPerPause;

  /// Jumlah jeda (dan perpanjangan) per rencana. `0` = tanpa batas.
  final int maxPausesPerPlan;

  /// Total pergeseran tanggal target dari seluruh jeda. `0` = tanpa batas.
  final int maxTotalShiftDays;

  /// Batas pengingat per hari lokal.
  final int maxRemindersPerDay;

  const EntitlementLimits({
    this.maxDaysPerPause = 5,
    this.maxPausesPerPlan = 2,
    this.maxTotalShiftDays = 10,
    this.maxRemindersPerDay = 1,
  });

  static const free = EntitlementLimits();

  /// `true` bila paket tak membatasi jeda (semua batas jeda `0`).
  bool get isPauseUnlimited =>
      maxDaysPerPause == 0 && maxPausesPerPlan == 0 && maxTotalShiftDays == 0;

  @override
  List<Object?> get props => [
    maxDaysPerPause,
    maxPausesPerPlan,
    maxTotalShiftDays,
    maxRemindersPerDay,
  ];
}

class Entitlement extends Equatable {
  final SubscriptionTier tier;
  final SubscriptionStatus status;
  final DateTime? expiresAt;
  final bool cancelAtPeriodEnd;
  final List<String> features;
  final EntitlementLimits limits;

  /// Bila `true`, pengguna masih boleh menerima offer uji coba dari toko.
  ///
  /// Server yang memutuskan (mis. akun yang pernah trial menjadi tidak layak).
  /// Default `true` menjaga kompatibilitas dengan backend lama yang belum
  /// mengirim field ini.
  final bool trialEligible;

  /// `true` bila akun ini punya riwayat pembelian menurut server.
  ///
  /// Dipakai sebagai gate restore otomatis: akun tanpa pembelian tidak perlu
  /// mengirim token lama ke `/verify`. Default `true` menjaga kompatibilitas
  /// dengan backend lama yang belum mengirim field ini.
  final bool hasPurchases;

  const Entitlement({
    this.tier = SubscriptionTier.free,
    this.status = SubscriptionStatus.none,
    this.expiresAt,
    this.cancelAtPeriodEnd = false,
    this.features = const [],
    this.limits = EntitlementLimits.free,
    this.trialEligible = true,
    this.hasPurchases = true,
  });

  static const free = Entitlement();

  /// Status langganan yang masih memberi hak Pro.
  ///
  /// `grace` ikut dihitung: toko masih menagih dan pengguna belum kehilangan
  /// akses. `expired`/`refunded`/`revoked` tidak.
  static const Set<SubscriptionStatus> _entitledStatuses = {
    SubscriptionStatus.active,
    SubscriptionStatus.grace,
  };

  /// `true` bila pengguna berhak atas fitur Pro **pada saat [at]**.
  ///
  /// Tiga syarat harus terpenuhi bersamaan: tier Pro, status yang masih
  /// memberi hak, dan masa aktif belum lewat. Memeriksa `expiresAt` di sini
  /// membuat aturan yang sama berlaku untuk semua jalur — response server,
  /// cache, maupun data yang sudah lama disimpan — sehingga tidak ada jalur
  /// yang bisa melewati batas masa aktif.
  ///
  /// [at] bisa diisi untuk menguji keadaan pada waktu tertentu; bawaan adalah
  /// sekarang.
  bool isEntitledAt(DateTime at) {
    if (tier != SubscriptionTier.pro) return false;
    if (!_entitledStatuses.contains(status)) return false;
    final expiry = expiresAt;
    return expiry == null || expiry.isAfter(at.toUtc());
  }

  bool get isPro => isEntitledAt(DateTime.now());

  bool hasFeature(String key) => isPro && features.contains(key);

  @override
  List<Object?> get props => [
    tier,
    status,
    expiresAt,
    cancelAtPeriodEnd,
    features,
    limits,
    trialEligible,
    hasPurchases,
  ];
}
