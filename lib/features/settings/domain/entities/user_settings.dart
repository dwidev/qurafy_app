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

  /// Palet kertas mushaf pilihan user: `classic`, `krem`, `zaitun`, atau
  /// `malam`. Hanya berlaku di mode baca per halaman.
  final String mushafTheme;

  /// Bahasa antarmuka pilihan user (`id`/`en`) yang tersimpan di backend.
  ///
  /// `null` berarti backend belum mengirim field ini (mis. versi lama), jadi
  /// pemanggil tidak boleh menganggapnya sebagai pilihan pengguna.
  final String? language;

  /// Profil hasil onboarding: `male`/`female`/null dan target menit harian.
  final String? gender;
  final int? dailyTargetMinutes;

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
    this.mushafTheme = 'classic',
    this.language,
    this.gender,
    this.dailyTargetMinutes,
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
    String? mushafTheme,
    String? language,
    String? gender,
    int? dailyTargetMinutes,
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
      mushafTheme: mushafTheme ?? this.mushafTheme,
      language: language ?? this.language,
      gender: gender ?? this.gender,
      dailyTargetMinutes: dailyTargetMinutes ?? this.dailyTargetMinutes,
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
    mushafTheme,
    language,
    gender,
    dailyTargetMinutes,
  ];
}
