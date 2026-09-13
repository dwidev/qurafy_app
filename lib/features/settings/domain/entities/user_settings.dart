import 'package:equatable/equatable.dart';

class UserSettings extends Equatable {
  final String userId;
  final String theme;
  final String readerMode;
  final String arabicFontFamily;
  final double arabicFontSize;
  final bool showTranslation;
  final bool showTransliteration;

  const UserSettings({
    this.userId = '',
    this.theme = 'system',
    this.readerMode = 'verse',
    this.arabicFontFamily = 'scheherazade',
    this.arabicFontSize = 36.0,
    this.showTranslation = true,
    this.showTransliteration = false,
  });

  UserSettings copyWith({
    String? userId,
    String? theme,
    String? readerMode,
    String? arabicFontFamily,
    double? arabicFontSize,
    bool? showTranslation,
    bool? showTransliteration,
  }) {
    return UserSettings(
      userId: userId ?? this.userId,
      theme: theme ?? this.theme,
      readerMode: readerMode ?? this.readerMode,
      arabicFontFamily: arabicFontFamily ?? this.arabicFontFamily,
      arabicFontSize: arabicFontSize ?? this.arabicFontSize,
      showTranslation: showTranslation ?? this.showTranslation,
      showTransliteration: showTransliteration ?? this.showTransliteration,
    );
  }

  @override
  List<Object?> get props => [
    userId,
    theme,
    readerMode,
    arabicFontFamily,
    arabicFontSize,
    showTranslation,
    showTransliteration,
  ];
}
