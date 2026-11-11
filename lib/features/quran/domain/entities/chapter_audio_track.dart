import 'package:equatable/equatable.dart';

/// Satu track audio full-surah milik seorang qari (`GET /recitations/:id/chapters`).
///
/// Durasi diambil dari [durationMs] karena field lama `duration` (detik) sudah
/// deprecated di kontrak API.
class ChapterAudioTrack extends Equatable {
  final int recitationId;
  final String reciterName;
  final String? style;
  final int chapterId;
  final String chapterName;
  final String chapterNameArabic;
  final String chapterNameEn;
  final String chapterNameId;
  final String revelationPlace;
  final int versesCount;
  final String audioUrl;
  final int durationMs;
  final String? format;
  final int fileSize;

  const ChapterAudioTrack({
    required this.recitationId,
    required this.reciterName,
    this.style,
    required this.chapterId,
    required this.chapterName,
    required this.chapterNameArabic,
    required this.chapterNameEn,
    required this.chapterNameId,
    required this.revelationPlace,
    required this.versesCount,
    required this.audioUrl,
    required this.durationMs,
    this.format,
    this.fileSize = 0,
  });

  /// `fileSize` bernilai `0` berarti backend tidak tahu ukurannya.
  bool get hasKnownFileSize => fileSize > 0;

  Duration get duration => Duration(milliseconds: durationMs);

  @override
  List<Object?> get props => [
    recitationId,
    reciterName,
    style,
    chapterId,
    chapterName,
    chapterNameArabic,
    chapterNameEn,
    chapterNameId,
    revelationPlace,
    versesCount,
    audioUrl,
    durationMs,
    format,
    fileSize,
  ];
}
