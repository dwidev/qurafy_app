import 'package:equatable/equatable.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/utils/reading_duration.dart';
import '../../../milestone/domain/entities/milestone_overlay.dart';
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

  /// Lencana yang baru terbuka karena sesi ini (contract §13.3). `null` untuk
  /// item riwayat dan bila server tidak mengirim blok `milestone`.
  final MilestoneOverlay? milestone;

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
    this.milestone,
  });

  /// Menit untuk ditampilkan — sudah dibulatkan server, tanpa konversi lokal.
  int get durationMinutes => duration.minutes;

  /// Rentang ayat sesi, mis. `Ar-Ra'd 10 → 28`.
  String get formattedVerseRange {
    final startSurahName = startPosition.surahNameId.isNotEmpty
        ? startPosition.surahNameId
        : (startPosition.surah >= 1 && startPosition.surah <= 114
              ? quranSurahs[startPosition.surah - 1].name
              : 'Al-Fatihah');
    final endSurahName = endPosition.surahNameId.isNotEmpty
        ? endPosition.surahNameId
        : (endPosition.surah >= 1 && endPosition.surah <= 114
              ? quranSurahs[endPosition.surah - 1].name
              : startSurahName);
    final startVerse = startPosition.verse > 0 ? startPosition.verse : 1;
    final endVerse = endPosition.verse > 0 ? endPosition.verse : 1;
    final isSameSurah =
        startPosition.surah == endPosition.surah ||
        startSurahName == endSurahName;
    if (isSameSurah) return '$startSurahName $startVerse → $endVerse';
    return '$startSurahName $startVerse → $endSurahName $endVerse';
  }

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
    milestone,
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
