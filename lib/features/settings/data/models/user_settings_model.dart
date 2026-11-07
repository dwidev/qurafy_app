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
    super.showTajweed,
    this.updatedAt,
  });

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    final rawFontSize = json['arabicFontSize'];
    final double parsedFontSize = (rawFontSize is num)
        ? rawFontSize.toDouble()
        : (double.tryParse(rawFontSize?.toString() ?? '') ?? 36.0);

    final rawRecitationId = json['recitationId'];
    final int parsedRecitationId = (rawRecitationId is int)
        ? rawRecitationId
        : (int.tryParse(rawRecitationId?.toString() ?? '') ?? 7);

    final rawMode = json['readerMode'];
    final String parsedMode = (rawMode == 'mushaf' || rawMode == 'page')
        ? 'mushaf'
        : 'verse';

    final rawFontFamily = json['arabicFontFamily'] as String?;
    final rawShowTranslation = json['showTranslation'] as bool?;
    final rawShowTransliteration = json['showTransliteration'] as bool?;
    final rawShowTajweed = json['showTajweed'] as bool?;
    final rawUpdatedAt = json['updatedAt'] as String?;

    return UserSettingsModel(
      userId: json['userId'] as String? ?? '',
      theme: json['theme'] as String? ?? 'light',
      readerMode: parsedMode,
      arabicFontFamily: rawFontFamily ?? defaulQuranFont,
      arabicFontSize: parsedFontSize,
      recitationId: parsedRecitationId,
      showTranslation: rawShowTranslation ?? true,
      showTransliteration: rawShowTransliteration ?? false,
      showTajweed: rawShowTajweed ?? false,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }

  /// Payload `PATCH /settings`.
  ///
  /// `showTajweed` sengaja BELUM disertakan: BE belum menerima field itu.
  /// Kirim setelah endpoint menyetujuinya (docs/quran-tajweed-reader.md §8.2),
  /// kalau tidak PATCH berisiko ditolak `INVALID_REQUEST`.
  Map<String, dynamic> toJson() {
    final mode = (readerMode == 'mushaf' || readerMode == 'page')
        ? 'mushaf'
        : 'verse';

    return {
      'theme': theme,
      'readerMode': mode,
      'arabicFontFamily': arabicFontFamily,
      'arabicFontSize': arabicFontSize.toInt(),
      'recitationId': recitationId,
      'showTranslation': showTranslation,
      'showTransliteration': showTransliteration,
    };
  }
}
