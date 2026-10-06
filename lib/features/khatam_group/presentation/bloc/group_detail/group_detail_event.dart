import 'package:equatable/equatable.dart';

/// Event layar Detail grup (+ lobby, settings, privasi).
abstract class GroupDetailEvent extends Equatable {
  const GroupDetailEvent();

  @override
  List<Object?> get props => [];
}

/// Muat detail grup.
class LoadGroupDetail extends GroupDetailEvent {
  const LoadGroupDetail();
}

/// Muat ulang detail grup — mempertahankan data yang sudah tampil.
class RefreshGroupDetail extends GroupDetailEvent {
  const RefreshGroupDetail();
}

/// Mulai grup dari ruang tunggu (host).
class StartGroup extends GroupDetailEvent {
  const StartGroup();
}

/// Ambil porsi relay.
class TakeRelaySlotEvent extends GroupDetailEvent {
  final String slotId;

  const TakeRelaySlotEvent(this.slotId);

  @override
  List<Object?> get props => [slotId];
}

/// Ubah nama grup (host).
class RenameGroup extends GroupDetailEvent {
  final String name;

  const RenameGroup(this.name);

  @override
  List<Object?> get props => [name];
}

/// Ubah tanggal target grup (host).
class ChangeTargetDate extends GroupDetailEvent {
  final String targetDate; // YYYY-MM-DD

  const ChangeTargetDate(this.targetDate);

  @override
  List<Object?> get props => [targetDate];
}

/// Set consent visibilitas progres pemanggil.
class SetConsent extends GroupDetailEvent {
  final bool visibilityOn;

  const SetConsent(this.visibilityOn);

  @override
  List<Object?> get props => [visibilityOn];
}

/// Pulihkan grup arsip.
class RestoreGroup extends GroupDetailEvent {
  const RestoreGroup();
}

/// Hapus grup permanen (host) — `DELETE /groups/{id}?confirm=true` (§3.20.17).
class DeleteGroup extends GroupDetailEvent {
  const DeleteGroup();
}

/// Bersihkan pesan sekali-pakai (snackbar).
class ClearGroupDetailMessage extends GroupDetailEvent {
  const ClearGroupDetailMessage();
}
