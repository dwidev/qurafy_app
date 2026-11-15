import 'package:equatable/equatable.dart';

class Reciter extends Equatable {
  final int id;
  final String reciterName;
  final String? style;
  final String? translatedName;
  final String? sampleAudioUrl;

  /// Qari punya audio per ayat; dipakai pemilih qari untuk preferensi bacaan
  /// (`docs/api-contract.md` §2.6).
  final bool hasAyahAudio;

  /// Qari punya audio full-surah; `false` berarti halaman album tidak boleh
  /// dibuka (`docs/api-contract.md` §2.6).
  final bool hasChapterAudio;

  const Reciter({
    required this.id,
    required this.reciterName,
    this.style,
    this.translatedName,
    this.sampleAudioUrl,
    this.hasAyahAudio = true,
    this.hasChapterAudio = true,
  });

  String get displayName =>
      (translatedName != null && translatedName!.isNotEmpty)
      ? translatedName!
      : reciterName;

  @override
  List<Object?> get props => [
    id,
    reciterName,
    style,
    translatedName,
    sampleAudioUrl,
    hasAyahAudio,
    hasChapterAudio,
  ];
}
