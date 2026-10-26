import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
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

  /// Durasi sesi dari server. Memakai [ReadingDuration] karena response
  /// memakai objek `duration` (contract §3.20.20) — berbeda dari *request*
  /// pembuatan sesi yang masih mengirim `durationSeconds` (integer).
  final ReadingDuration duration;
  final DateTime? createdAt;

  const KhatamGroupReadingSession({
    required this.id,
    required this.groupId,
    required this.slotId,
    required this.start,
    this.end,
    required this.startedAt,
    this.endedAt,
    required this.duration,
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
    duration,
    createdAt,
  ];
}
