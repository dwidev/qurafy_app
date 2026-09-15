import '../../../../core/design_system/typography.dart';
import '../../domain/entities/user_settings.dart';

class UserSettingsModel extends UserSettings {
  final DateTime? updatedAt;

  const UserSettingsModel({
    super.userId,
    super.theme,
    super.readerMode,
    super.arabicFontFamily,
    super.arabicFontSize,
    super.recitationId,
    super.showTranslation,
    super.showTransliteration,
    this.updatedAt,
  });

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    final rawFontSize = json['arabicFontSize'] ?? json['arabic_font_size'];
    final double parsedFontSize = (rawFontSize is num)
        ? rawFontSize.toDouble()
        : (double.tryParse(rawFontSize?.toString() ?? '') ?? 36.0);

    final rawRecitationId = json['recitationId'] ?? json['recitation_id'];
    final int parsedRecitationId = (rawRecitationId is int)
        ? rawRecitationId
        : (int.tryParse(rawRecitationId?.toString() ?? '') ?? 7);

    final rawMode = json['readerMode'] ?? json['reader_mode'];
    final String parsedMode = (rawMode == 'mushaf' || rawMode == 'page')
        ? 'mushaf'
        : 'verse';

    final rawFontFamily =
        json['arabicFontFamily'] ?? json['arabic_font_family'];
    final rawShowTranslation =
        json['showTranslation'] ?? json['show_translation'];
    final rawShowTransliteration =
        json['showTransliteration'] ?? json['show_transliteration'];
    final rawUpdatedAt = (json['updatedAt'] ?? json['updated_at']) as String?;

    return UserSettingsModel(
      userId: (json['userId'] ?? json['user_id']) as String? ?? '',
      theme: json['theme'] as String? ?? 'system',
      readerMode: parsedMode,
      arabicFontFamily: rawFontFamily as String? ?? defaulQuranFont,
      arabicFontSize: parsedFontSize,
      recitationId: parsedRecitationId,
      showTranslation: rawShowTranslation as bool? ?? true,
      showTransliteration: rawShowTransliteration as bool? ?? false,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }

  Map<String, dynamic> toJson() {
    final mode = (readerMode == 'mushaf' || readerMode == 'page')
        ? 'mushaf'
        : 'verse';

    return {
      'theme': theme,
      'readerMode': mode,
      'reader_mode': mode,
      'arabicFontFamily': arabicFontFamily,
      'arabic_font_family': arabicFontFamily,
      'arabicFontSize': arabicFontSize.toInt(),
      'arabic_font_size': arabicFontSize.toInt(),
      'recitationId': recitationId,
      'recitation_id': recitationId,
      'showTranslation': showTranslation,
      'show_translation': showTranslation,
      'showTransliteration': showTransliteration,
      'show_transliteration': showTransliteration,
    };
  }
}
