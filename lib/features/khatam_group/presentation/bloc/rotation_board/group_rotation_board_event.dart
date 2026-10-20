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
  final bool mine;
  final String sort;

  const LoadRelaySlots({
    this.status = 'all',
    this.date,
    this.mine = false,
    this.sort = 'oldest',
  });

  @override
  List<Object?> get props => [status, date, mine, sort];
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
class RegenerateBoard extends GroupRotationBoardEvent {
  const RegenerateBoard();
}

/// Bersihkan pesan sekali-pakai.
class ClearBoardMessage extends GroupRotationBoardEvent {
  const ClearBoardMessage();
}
