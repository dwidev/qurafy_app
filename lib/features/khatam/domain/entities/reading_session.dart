import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
import '../../../quran/domain/entities/position.dart';

/// Satu sesi baca pada sebuah schedule khatam.
///
/// Wire (`docs/api-contract.md` §3.x): `duration` berupa objek
/// `{ seconds, minutes, hours }`. Sesi yang durasinya tidak tercatat
/// menghilangkan blok `duration` (`omitempty`), sehingga nilainya menjadi
/// [ReadingDuration.zero] — bukan menebak dari `startedAt`/`endedAt`.
class ReadingSession extends Equatable {
  final String id;
  final String scheduleId;
  final int sessionNumber;
  final Position startPosition;
  final Position endPosition;
  final DateTime startedAt;
  final DateTime endedAt;
  final ReadingDuration duration;

  /// Ayat berikutnya yang harus dibaca setelah sesi ini — dari
  /// `sessionSummary.resumePosition` di response create sesi. `null` bila
  /// bacaan sudah tuntas / server belum mengirim.
  final Position? resumePosition;

  const ReadingSession({
    required this.id,
    required this.scheduleId,
    required this.sessionNumber,
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.duration,
    this.resumePosition,
  });

  /// Menit untuk ditampilkan — sudah dibulatkan server, tanpa konversi lokal.
  int get durationMinutes => duration.minutes;

  @override
  List<Object?> get props => [
    id,
    scheduleId,
    sessionNumber,
    startPosition,
    endPosition,
    startedAt,
    endedAt,
    duration,
    resumePosition,
  ];
}

/// Ringkasan sesi sebuah schedule (`sessionSummary` di contract).
///
/// Nama field mengikuti contract: `totalDuration`, bukan `totalDurationSeconds`.
class SessionSummary extends Equatable {
  final int sessionCount;
  final ReadingDuration totalDuration;
  final Position? lastReadPosition;

  /// Ayat berikutnya yang harus dibaca — dihitung server, bukan klien.
  final Position? resumePosition;

  const SessionSummary({
    required this.sessionCount,
    required this.totalDuration,
    this.lastReadPosition,
    this.resumePosition,
  });

  /// Menit total untuk ditampilkan — sudah dibulatkan server.
  int get totalDurationMinutes => totalDuration.minutes;

  @override
  List<Object?> get props => [
    sessionCount,
    totalDuration,
    lastReadPosition,
    resumePosition,
  ];
}
