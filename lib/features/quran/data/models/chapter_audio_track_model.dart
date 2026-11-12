import '../../domain/entities/chapter_audio_track.dart';

class ChapterAudioTrackModel extends ChapterAudioTrack {
  const ChapterAudioTrackModel({
    required super.recitationId,
    required super.reciterName,
    super.style,
    required super.chapterId,
    required super.chapterName,
    required super.chapterNameArabic,
    required super.chapterNameEn,
    required super.chapterNameId,
    required super.revelationPlace,
    required super.versesCount,
    required super.audioUrl,
    required super.durationMs,
    super.format,
    super.fileSize,
  });

  factory ChapterAudioTrackModel.fromJson(Map<String, dynamic> json) {
    final rawDuration = (json['durationMs'] as num?)?.toInt();
    final legacySeconds = (json['duration'] as num?)?.toInt() ?? 0;

    return ChapterAudioTrackModel(
      recitationId: (json['recitationId'] as num?)?.toInt() ?? 0,
      reciterName: json['reciterName'] as String? ?? '',
      style: json['style'] as String?,
      chapterId: (json['chapterId'] as num?)?.toInt() ?? 0,
      chapterName: json['chapterName'] as String? ?? '',
      chapterNameArabic: json['chapterNameArabic'] as String? ?? '',
      chapterNameEn: json['chapterNameEn'] as String? ?? '',
      chapterNameId: json['chapterNameId'] as String? ?? '',
      revelationPlace: json['revelationPlace'] as String? ?? '',
      versesCount: (json['versesCount'] as num?)?.toInt() ?? 0,
      audioUrl: json['audioUrl'] as String? ?? '',
      durationMs: rawDuration ?? legacySeconds * 1000,
      format: json['format'] as String?,
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'recitationId': recitationId,
      'reciterName': reciterName,
      if (style != null) 'style': style,
      'chapterId': chapterId,
      'chapterName': chapterName,
      'chapterNameArabic': chapterNameArabic,
      'chapterNameEn': chapterNameEn,
      'chapterNameId': chapterNameId,
      'revelationPlace': revelationPlace,
      'versesCount': versesCount,
      'audioUrl': audioUrl,
      'durationMs': durationMs,
      if (format != null) 'format': format,
      'fileSize': fileSize,
    };
  }
}
