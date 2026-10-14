import 'package:equatable/equatable.dart';

/// Event papan giliran penuh (berpaginasi).
abstract class GroupRotationBoardEvent extends Equatable {
  const GroupRotationBoardEvent();

  @override
  List<Object?> get props => [];
}

/// Muat halaman papan (reset ke halaman 1).
class LoadRelaySlots extends GroupRotationBoardEvent {
  final String status;
  final String? date;

  const LoadRelaySlots({this.status = 'all', this.date});

  @override
  List<Object?> get props => [status, date];
}

/// Muat halaman berikutnya.
class LoadMoreRelaySlots extends GroupRotationBoardEvent {
  const LoadMoreRelaySlots();
}

/// Ambil porsi dari papan.
class TakeRelaySlotFromBoard extends GroupRotationBoardEvent {
  final String slotId;

  const TakeRelaySlotFromBoard(this.slotId);

  @override
  List<Object?> get props => [slotId];
}

/// Bangun ulang papan giliran "besok ke depan" (host) — §3.20.6b.
///
/// Bila ada porsi besok+ yang sedang dibaca, server menolak
/// `409 RELAY_REGENERATE_BLOCKED`; bloc memetakannya ke pesan ramah yang
/// menyebut jumlah porsi penghalang.
class RegenerateBoard extends GroupRotationBoardEvent {
  const RegenerateBoard();
}

/// Bersihkan pesan sekali-pakai.
class ClearBoardMessage extends GroupRotationBoardEvent {
  const ClearBoardMessage();
}
