import 'package:equatable/equatable.dart';

import 'khatam_group_reading_session.dart';
import 'khatam_relay_slot.dart';

/// Hasil `POST /groups/{id}/sessions` — sesi yang baru dibuat, porsi terkini
/// (`slot`), progres kolektif grup pasca-catat, dan progres **pribadi**
/// pemanggil pasca-catat.
class GroupSessionCreatedResult extends Equatable {
  final KhatamGroupReadingSession session;
  final KhatamRelaySlot slot;
  final int collectiveProgressPercent;

  /// Progres pribadi pemanggil 0–100 setelah sesi ini dicatat
  /// (`api-contract.md` §3.20.20), atau `null` bila server belum mengirimnya.
  ///
  /// Bila terisi, BLoC Detail memakainya untuk memperbarui baris roster `isMe`
  /// **tanpa** `GET /groups/{id}` tambahan — kontrak lama hanya mengirim
  /// `collectiveProgressPercent`, yang membuat progres pribadi tetap basi.
  final int? myProgressPercent;

  const GroupSessionCreatedResult({
    required this.session,
    required this.slot,
    required this.collectiveProgressPercent,
    this.myProgressPercent,
  });

  @override
  List<Object?> get props => [
    session,
    slot,
    collectiveProgressPercent,
    myProgressPercent,
  ];
}
