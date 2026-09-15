import '../../domain/entities/reciter.dart';

class ReciterModel extends Reciter {
  const ReciterModel({
    required super.id,
    required super.reciterName,
    super.style,
    super.translatedName,
    super.sampleAudioUrl,
  });

  factory ReciterModel.fromJson(Map<String, dynamic> json) {
    String? translatedName;
    if (json['translatedName'] is Map<String, dynamic>) {
      translatedName =
          (json['translatedName'] as Map<String, dynamic>)['name'] as String?;
    } else if (json['translated_name'] is Map<String, dynamic>) {
      translatedName =
          (json['translated_name'] as Map<String, dynamic>)['name'] as String?;
    } else if (json['translatedName'] is String) {
      translatedName = json['translatedName'] as String;
    } else if (json['translated_name'] is String) {
      translatedName = json['translated_name'] as String;
    }

    final sampleUrl =
        (json['sampleAudioUrl'] ?? json['sample_audio_url']) as String?;

    return ReciterModel(
      id: json['id'] as int? ?? 0,
      reciterName:
          json['reciterName'] as String? ??
          json['reciter_name'] as String? ??
          '',
      style: json['style'] as String?,
      translatedName: translatedName,
      sampleAudioUrl: sampleUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reciterName': reciterName,
      'reciter_name': reciterName,
      'style': style,
      'translatedName': {'name': translatedName ?? reciterName},
      'translated_name': {'name': translatedName ?? reciterName},
      if (sampleAudioUrl != null) ...{
        'sampleAudioUrl': sampleAudioUrl,
        'sample_audio_url': sampleAudioUrl,
      },
    };
  }
}
