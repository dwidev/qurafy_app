import '../../domain/entities/reciter.dart';

class ReciterModel extends Reciter {
  const ReciterModel({
    required super.id,
    required super.reciterName,
    super.style,
    super.translatedName,
    super.sampleAudioUrl,
    super.hasAyahAudio,
    super.hasChapterAudio,
  });

  factory ReciterModel.fromJson(Map<String, dynamic> json) {
    String? translatedName;
    if (json['translatedName'] is Map<String, dynamic>) {
      translatedName =
          (json['translatedName'] as Map<String, dynamic>)['name'] as String?;
    } else if (json['translatedName'] is String) {
      translatedName = json['translatedName'] as String;
    }

    return ReciterModel(
      id: json['id'] as int? ?? 0,
      reciterName: json['reciterName'] as String? ?? '',
      style: json['style'] as String?,
      translatedName: translatedName,
      sampleAudioUrl: json['sampleAudioUrl'] as String?,
      // Backend lama tidak mengirim field ini; anggap punya audio supaya
      // perilaku lama tetap berjalan.
      hasAyahAudio: json['hasAyahAudio'] as bool? ?? true,
      hasChapterAudio: json['hasChapterAudio'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reciterName': reciterName,
      if (style != null) 'style': style,
      if (translatedName != null)
        'translatedName': {'name': translatedName, 'languageName': 'english'},
      if (sampleAudioUrl != null) 'sampleAudioUrl': sampleAudioUrl,
      'hasAyahAudio': hasAyahAudio,
      'hasChapterAudio': hasChapterAudio,
    };
  }
}
