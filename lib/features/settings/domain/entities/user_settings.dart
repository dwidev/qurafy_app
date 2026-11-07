import 'package:equatable/equatable.dart';

class UserSettings extends Equatable {
  final String userId;
  final String theme;
  final String readerMode;
  final String arabicFontFamily;
  final double arabicFontSize;
  final int recitationId;
  final bool showTranslation;
  final bool showTransliteration;

  /// Pewarnaan tajwid pada teks ayat. UI sudah ada; belum dipersist ke BE
  /// (lihat catatan `toJson` di model).
  final bool showTajweed;

  const UserSettings({
    this.userId = '',
    this.theme = 'light',
    this.readerMode = 'verse',
    this.arabicFontFamily = 'indopak',
    this.arabicFontSize = 36.0,
    this.recitationId = 7,
    this.showTranslation = true,
    this.showTransliteration = false,
    this.showTajweed = false,
  });

  UserSettings copyWith({
    String? userId,
    String? theme,
    String? readerMode,
    String? arabicFontFamily,
    double? arabicFontSize,
    int? recitationId,
    bool? showTranslation,
    bool? showTransliteration,
    bool? showTajweed,
  }) {
    return UserSettings(
      userId: userId ?? this.userId,
      theme: theme ?? this.theme,
      readerMode: readerMode ?? this.readerMode,
      arabicFontFamily: arabicFontFamily ?? this.arabicFontFamily,
      arabicFontSize: arabicFontSize ?? this.arabicFontSize,
      recitationId: recitationId ?? this.recitationId,
      showTranslation: showTranslation ?? this.showTranslation,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      showTajweed: showTajweed ?? this.showTajweed,
    );
  }

  @override
  List<Object?> get props => [
    userId,
    theme,
    readerMode,
    arabicFontFamily,
    arabicFontSize,
    recitationId,
    showTranslation,
    showTransliteration,
    showTajweed,
  ];
}
