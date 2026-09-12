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
    final rawFontSize = json['arabicFontSize'];
    final double parsedFontSize = (rawFontSize is num)
        ? rawFontSize.toDouble()
        : (double.tryParse(rawFontSize?.toString() ?? '') ?? 28.0);

    return UserSettingsModel(
      userId: json['userId'] as String? ?? '',
      theme: json['theme'] as String? ?? 'system',
      readerMode: json['readerMode'] as String? ?? 'verse',
      arabicFontSize: parsedFontSize,
      showTranslation: json['showTranslation'] as bool? ?? true,
      showTransliteration: json['showTransliteration'] as bool? ?? false,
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
