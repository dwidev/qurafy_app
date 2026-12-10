import 'package:equatable/equatable.dart';

import 'entitlement.dart';

/// Snapshot entitlement dari server plus lencana yang masih menunggu
/// di-acknowledge.
///
/// [newlyUnlocked] hanya berasal dari response live; cache lokal tidak pernah
/// menyimpannya supaya ack yang diikuti paint cache tidak memunculkan lencana
/// yang sama lagi.
class EntitlementSnapshot extends Equatable {
  final Entitlement entitlement;
  final List<String> newlyUnlocked;

  const EntitlementSnapshot({
    required this.entitlement,
    this.newlyUnlocked = const [],
  });

  @override
  List<Object?> get props => [entitlement, newlyUnlocked];
}
