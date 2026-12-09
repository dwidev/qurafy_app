import 'package:equatable/equatable.dart';

import 'entitlement.dart';

/// Hasil verifikasi pembelian: entitlement terbaru dan lencana yang baru
/// diberikan server pada verifikasi ini.
///
/// `newlyUnlocked` kosong berarti tidak ada lencana baru (mis. verifikasi
/// ulang, restore, atau pembelian yang belum melewati masa uji coba).
class VerifyPurchaseResult extends Equatable {
  final Entitlement entitlement;
  final List<String> newlyUnlocked;

  const VerifyPurchaseResult({
    required this.entitlement,
    this.newlyUnlocked = const [],
  });

  @override
  List<Object?> get props => [entitlement, newlyUnlocked];
}
