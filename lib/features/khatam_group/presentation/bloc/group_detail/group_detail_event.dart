import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_group.dart';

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

/// Isi state Detail dari `Group` yang sudah dipegang pemanggil — mis. hasil
/// `POST /groups` saat grup baru dibuat. Dipakai untuk ruang tunggu agar tidak
/// perlu `GET /groups/{id}` hanya demi menampilkan lobby.
class SeedGroupDetail extends GroupDetailEvent {
  final KhatamGroup group;

  const SeedGroupDetail(this.group);

  @override
  List<Object?> get props => [group];
}

/// Muat ulang detail grup — mempertahankan data yang sudah tampil.
class RefreshGroupDetail extends GroupDetailEvent {
  const RefreshGroupDetail();
}

/// Mulai grup dari ruang tunggu (host).
///
/// [force] `true` memaksa start meski masih ada anggota `pending` (§3.20.5) —
/// pending dihapus permanen oleh server. Tanpa `force`, start yang masih
/// pending ditolak `409 GROUP_MEMBERS_PENDING`.
///
/// [startNow] `true` membuka kunci grup **berjadwal** & mulai lebih awal dari
/// `startDate` — server menggeser `start_date` ke hari ini. Diperlukan setelah
/// `409 GROUP_START_LOCKED`. Saling bebas dengan [force]: kirim keduanya untuk
/// membatalkan jadwal **dan** menjatuhkan pending sekaligus.
class StartGroup extends GroupDetailEvent {
  final bool force;
  final bool startNow;

  const StartGroup({this.force = false, this.startNow = false});

  @override
  List<Object?> get props => [force, startNow];
}

/// Ambil porsi relay.
class TakeRelaySlotEvent extends GroupDetailEvent {
  final String slotId;

  const TakeRelaySlotEvent(this.slotId);

  @override
  List<Object?> get props => [slotId];
}

/// Bangun ulang papan giliran "besok ke depan" (host) — §3.20.6b.
class RegenerateRelaySlotsEvent extends GroupDetailEvent {
  const RegenerateRelaySlotsEvent();
}

/// Muat halaman berikutnya porsi terbuka saat bilah "Bagian terbuka" digeser
/// sampai ujung — `GET /relay-slots?status=open` (§3.20.4).
class LoadMoreOpenRelaySlots extends GroupDetailEvent {
  const LoadMoreOpenRelaySlots();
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
