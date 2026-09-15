import 'package:equatable/equatable.dart';

class Reciter extends Equatable {
  final int id;
  final String reciterName;
  final String? style;
  final String? translatedName;
  final String? sampleAudioUrl;

  const Reciter({
    required this.id,
    required this.reciterName,
    this.style,
    this.translatedName,
    this.sampleAudioUrl,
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
  ];
}
