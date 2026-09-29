import 'package:equatable/equatable.dart';

import 'reminder_kind.dart';

/// Keadaan satu jenis pengingat.
///
/// [nextSendAt] boleh `null` meski [isActive] true: artinya tidak ada rencana
/// aktif, jadi pengingatnya menunggu — bukan kegagalan, dan UI tidak boleh
/// menampilkannya sebagai error (`docs/reminders.md` §5.4).
class ReminderKindState extends Equatable {
  final ReminderKind kind;
  final bool isActive;
  final bool requiresPro;

  /// Apakah jenis ini bisa dinyalakan pada paket pengguna saat ini.
  final bool availableInTier;

  final DateTime? nextSendAt;

  const ReminderKindState({
    required this.kind,
    this.isActive = false,
    this.requiresPro = false,
    this.availableInTier = true,
    this.nextSendAt,
  });

  /// Jenis aktif yang belum punya jadwal berikutnya: menunggu rencana aktif.
  bool get isWaitingForPlan => isActive && nextSendAt == null;

  ReminderKindState copyWith({
    ReminderKind? kind,
    bool? isActive,
    bool? requiresPro,
    bool? availableInTier,
    DateTime? nextSendAt,
    bool clearNextSendAt = false,
  }) {
    return ReminderKindState(
      kind: kind ?? this.kind,
      isActive: isActive ?? this.isActive,
      requiresPro: requiresPro ?? this.requiresPro,
      availableInTier: availableInTier ?? this.availableInTier,
      nextSendAt: clearNextSendAt ? null : (nextSendAt ?? this.nextSendAt),
    );
  }

  @override
  List<Object?> get props => [
    kind,
    isActive,
    requiresPro,
    availableInTier,
    nextSendAt,
  ];
}
