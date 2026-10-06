import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_bersama_today.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/entities/khatam_relay_slot.dart';

/// Keadaan layar Detail grup (Estafet maupun Bersama).
///
/// Satu Cubit melayani kedua mode: layar memilih apa yang dirender berdasarkan
/// [group.mode]. Field [relaySlots] hanya diisi untuk Estafet, dan
/// [bersamaToday]/[bersamaAggregate] hanya untuk Bersama.
class GroupDetailState extends Equatable {
  final bool isLoading;
  final KhatamGroup? group;
  final List<KhatamGroupMember> members;
  final List<KhatamRelaySlot> relaySlots;
  final KhatamBersamaToday? bersamaToday;
  final KhatamBersamaAggregate? bersamaAggregate;

  /// Sakelar "Tampilkan kemajuanku ke grup" (bawaan mati, `docs` §10).
  final bool visibilityOn;

  /// Undangan ditutup host: QR/kode/tautan tak lagi menerima anggota baru.
  /// Grup tetap berjalan — hanya penerimaan anggotanya yang ditutup.
  final bool inviteClosed;

  /// Pesan galat saat pemuatan grup gagal. `null` berarti tidak ada galat.
  ///
  /// Dipakai layar Detail untuk menampilkan pesan + tombol "Coba lagi"
  /// ketimbang kerangka memuat yang menggantung selamanya.
  final String? error;

  const GroupDetailState({
    this.isLoading = true,
    this.group,
    this.members = const [],
    this.relaySlots = const [],
    this.bersamaToday,
    this.bersamaAggregate,
    this.visibilityOn = false,
    this.inviteClosed = false,
    this.error,
  });

  bool get isHost => group?.isHost ?? false;

  GroupDetailState copyWith({
    bool? isLoading,
    KhatamGroup? group,
    List<KhatamGroupMember>? members,
    List<KhatamRelaySlot>? relaySlots,
    KhatamBersamaToday? bersamaToday,
    KhatamBersamaAggregate? bersamaAggregate,
    bool? visibilityOn,
    bool? inviteClosed,
    String? error,
  }) {
    return GroupDetailState(
      isLoading: isLoading ?? this.isLoading,
      group: group ?? this.group,
      members: members ?? this.members,
      relaySlots: relaySlots ?? this.relaySlots,
      bersamaToday: bersamaToday ?? this.bersamaToday,
      bersamaAggregate: bersamaAggregate ?? this.bersamaAggregate,
      visibilityOn: visibilityOn ?? this.visibilityOn,
      inviteClosed: inviteClosed ?? this.inviteClosed,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    group,
    members,
    relaySlots,
    bersamaToday,
    bersamaAggregate,
    visibilityOn,
    inviteClosed,
    error,
  ];
}
