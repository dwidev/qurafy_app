import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_bersama_today.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/entities/khatam_relay_slot.dart';

/// Keadaan layar Detail grup (Estafet).
///
/// Satu BLoC melayani Detail, lobby, pengaturan, dan privasi. Field
/// [bersamaToday]/[bersamaAggregate] disediakan agar bentuk state tetap
/// kompatibel dengan mode Bersama yang ditunda (selalu `null` di v1).
class GroupDetailState extends Equatable {
  final bool isLoading;
  final KhatamGroup? group;
  final List<KhatamGroupMember> members;

  /// Potongan giliran papan (hero "giliranku" + "Giliran berikutnya").
  final List<KhatamRelaySlot> relaySlots;

  /// Sebagian porsi terbuka ("Bagian terbuka" + tombol Ambil).
  final List<KhatamRelaySlot> openRelaySlots;

  /// Total porsi terbuka — badge jumlah.
  final int openRelayCount;

  final KhatamBersamaToday? bersamaToday;
  final KhatamBersamaAggregate? bersamaAggregate;

  /// Sakelar "Tampilkan kemajuanku ke grup" (bawaan mati).
  final bool visibilityOn;

  /// Aksi yang sedang berjalan (start/take/rename/…).
  final bool isActionInProgress;

  /// Pesan sekali-pakai (mis. "Giliran diambil. Sekarang milikmu.").
  final String? message;

  /// Pesan galat. `null` berarti tidak ada galat.
  final String? error;

  /// Kode error register §3.20.17 untuk pemetaan copy.
  final String? errorCode;

  /// Grup baru saja dihapus permanen (§3.20.17) — layar harus keluar.
  final bool deleted;

  const GroupDetailState({
    this.isLoading = true,
    this.group,
    this.members = const [],
    this.relaySlots = const [],
    this.openRelaySlots = const [],
    this.openRelayCount = 0,
    this.bersamaToday,
    this.bersamaAggregate,
    this.visibilityOn = false,
    this.isActionInProgress = false,
    this.message,
    this.error,
    this.errorCode,
    this.deleted = false,
  });

  bool get isHost => group?.isHost ?? false;

  GroupDetailState copyWith({
    bool? isLoading,
    KhatamGroup? group,
    List<KhatamGroupMember>? members,
    List<KhatamRelaySlot>? relaySlots,
    List<KhatamRelaySlot>? openRelaySlots,
    int? openRelayCount,
    KhatamBersamaToday? bersamaToday,
    KhatamBersamaAggregate? bersamaAggregate,
    bool? visibilityOn,
    bool? isActionInProgress,
    String? message,
    String? error,
    String? errorCode,
    bool? deleted,
    bool clearMessage = false,
    bool clearError = false,
  }) {
    return GroupDetailState(
      isLoading: isLoading ?? this.isLoading,
      group: group ?? this.group,
      members: members ?? this.members,
      relaySlots: relaySlots ?? this.relaySlots,
      openRelaySlots: openRelaySlots ?? this.openRelaySlots,
      openRelayCount: openRelayCount ?? this.openRelayCount,
      bersamaToday: bersamaToday ?? this.bersamaToday,
      bersamaAggregate: bersamaAggregate ?? this.bersamaAggregate,
      visibilityOn: visibilityOn ?? this.visibilityOn,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      message: clearMessage ? null : (message ?? this.message),
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      deleted: deleted ?? this.deleted,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    group,
    members,
    relaySlots,
    openRelaySlots,
    openRelayCount,
    bersamaToday,
    bersamaAggregate,
    visibilityOn,
    isActionInProgress,
    message,
    error,
    errorCode,
    deleted,
  ];
}
