import '../../domain/entities/user_settings.dart';

class UserSettingsModel extends UserSettings {
  const UserSettingsModel({
    super.userId,
    super.theme,
    super.readerMode,
    super.arabicFontSize,
    super.showTranslation,
    super.showTransliteration,
  });

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    return UserSettingsModel(
      userId: json['userId'] as String? ?? json['user_id'] as String? ?? '',
      theme: json['theme'] as String? ?? 'system',
      readerMode:
          json['readerMode'] as String? ??
          json['reader_mode'] as String? ??
          'verse',
      arabicFontSize:
          (json['arabicFontSize'] ?? json['arabic_font_size'] as num?)
              ?.toInt() ??
          4,
      showTranslation:
          json['showTranslation'] as bool? ??
          json['show_translation'] as bool? ??
          true,
      showTransliteration:
          json['showTransliteration'] as bool? ??
          json['show_transliteration'] as bool? ??
          false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'theme': theme,
      'readerMode': readerMode,
      'arabicFontSize': arabicFontSize,
      'showTranslation': showTranslation,
      'showTransliteration': showTransliteration,
    };
  }
}
