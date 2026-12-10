import 'package:equatable/equatable.dart';

import '../../domain/entities/entitlement.dart';

abstract class EntitlementState extends Equatable {
  const EntitlementState();

  @override
  List<Object?> get props => [];
}

class EntitlementInitial extends EntitlementState {
  const EntitlementInitial();
}

class EntitlementLoading extends EntitlementState {
  const EntitlementLoading();
}

/// Snapshot dari cache lokal, dipakai sebagai tampilan awal sebelum (atau
/// tanpa) jawaban server.
///
/// Dibedakan dari [EntitlementLoaded] supaya UI yang butuh kepastian server —
/// mis. "berhasil upgrade, ini status barumu" — tidak memperlakukan data cache
/// sebagai konfirmasi. Untuk gating fitur keduanya setara.
class EntitlementFromCache extends EntitlementState {
  final Entitlement entitlement;

  /// Sampai kapan snapshot ini masih dianggap mewakili keadaan server.
  final DateTime freshUntil;

  const EntitlementFromCache(this.entitlement, {required this.freshUntil});

  @override
  List<Object?> get props => [entitlement, freshUntil];
}

class EntitlementLoaded extends EntitlementState {
  final Entitlement entitlement;

  /// Lencana baru dari response server; kosong bila tidak ada.
  final List<String> newlyUnlocked;

  const EntitlementLoaded(this.entitlement, {this.newlyUnlocked = const []});

  @override
  List<Object?> get props => [entitlement, newlyUnlocked];
}

/// Server gagal dihubungi, tetapi snapshot lama masih layak dipakai.
///
/// Sengaja dipisah dari [EntitlementError]: "offline tapi status terakhir
/// masih valid" bukan kegagalan bagi pengguna, dan mencampurnya ke satu tipe
/// memaksa setiap konsumen menebak dari field `fallback`.
class EntitlementStale extends EntitlementState {
  final Entitlement entitlement;
  final String message;

  const EntitlementStale(this.entitlement, this.message);

  @override
  List<Object?> get props => [entitlement, message];
}

/// Tidak ada data yang bisa ditampilkan; konsumen jatuh ke paket Gratis.
class EntitlementError extends EntitlementState {
  final String message;

  const EntitlementError(this.message);

  @override
  List<Object?> get props => [message];
}

extension EntitlementStateEx on EntitlementState {
  /// Entitlement yang boleh dipakai untuk gating, atau `null` bila belum ada.
  ///
  /// [EntitlementError] mengembalikan `null` karena tidak membawa data apa pun;
  /// pemakaian gating lewat [isPro]/[hasFeature] otomatis berarti Gratis.
  Entitlement? get entitlementOrNull => switch (this) {
    EntitlementLoaded(:final entitlement) => entitlement,
    EntitlementFromCache(:final entitlement) => entitlement,
    EntitlementStale(:final entitlement) => entitlement,
    _ => null,
  };

  bool get isPro => switch (this) {
    EntitlementLoaded(:final entitlement) => entitlement.isPro,
    EntitlementFromCache(:final entitlement) => entitlement.isPro,
    EntitlementStale(:final entitlement) => entitlement.isPro,
    _ => false,
  };

  bool hasFeature(String key) => entitlementOrNull?.hasFeature(key) ?? false;

  /// `true` bila nilai yang sedang tampil berasal dari cache lokal.
  bool get isFromCache => switch (this) {
    EntitlementFromCache() => true,
    EntitlementStale() => true,
    _ => false,
  };

  /// `true` bila server belum/tidak mengonfirmasi nilai yang sedang tampil.
  bool get isUnconfirmed => isFromCache;

  /// Kode lencana dari response server terbaru.
  ///
  /// Cache dan state basi sengaja mengembalikan kosong: lencana hanya boleh
  /// tampil dari fetch live, bukan dari paint cache.
  List<String> get newlyUnlockedOrEmpty => switch (this) {
    EntitlementLoaded(:final newlyUnlocked) => newlyUnlocked,
    _ => const [],
  };
}
