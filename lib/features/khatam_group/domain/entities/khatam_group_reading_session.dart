import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';

/// Satu sesi bacaan grup (hasil catat bacaan bersama).
///
/// Satu sesi terkait dengan satu `slot` dan mencatat rentang ayat serta durasi
/// yang sebenarnya dihabiskan oleh pemanggil (`docs/api-contract.md` §3.20.20).
class KhatamGroupReadingSession extends Equatable {
  final String id;
  final String groupId;
  final String slotId;
  final Position start;
  final Position? end;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final DateTime? createdAt;

  const KhatamGroupReadingSession({
    required this.id,
    required this.groupId,
    required this.slotId,
    required this.start,
    this.end,
    required this.startedAt,
    this.endedAt,
    required this.durationSeconds,
    this.createdAt,
  });

  @override
  List<Object?> get props => [
    id,
    groupId,
    slotId,
    start,
    end,
    startedAt,
    endedAt,
    durationSeconds,
    createdAt,
  ];
}
