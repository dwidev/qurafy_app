import 'package:equatable/equatable.dart';

import 'khatam_group_reading_session.dart';
import 'khatam_relay_slot.dart';

/// Hasil `POST /groups/{id}/sessions` — sesi yang baru dibuat, porsi terkini
/// (`slot`), dan progres kolektif grup pasca-catat.
class GroupSessionCreatedResult extends Equatable {
  final KhatamGroupReadingSession session;
  final KhatamRelaySlot slot;
  final int collectiveProgressPercent;

  const GroupSessionCreatedResult({
    required this.session,
    required this.slot,
    required this.collectiveProgressPercent,
  });

  @override
  List<Object?> get props => [session, slot, collectiveProgressPercent];
}
