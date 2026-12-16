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

  /// Tracker haid aktif. Default server `false`.
  final bool haidEnabled;

  /// Pemberitahuan bacaan Quran saat haid.
  final bool haidQuranNotice;

  /// Lama haid pengguna dalam hari (3-10), dipakai menghitung perkiraan
  /// selesai H = tanggal mulai + lama haid - 1.
  final int periodLengthDays;

  /// Status onboarding profil per akun di server (bukan per perangkat).
  final bool profileOnboardingCompleted;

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
    this.haidEnabled = false,
    this.haidQuranNotice = true,
    this.periodLengthDays = 7,
    this.profileOnboardingCompleted = false,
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
    bool? haidEnabled,
    bool? haidQuranNotice,
    int? periodLengthDays,
    bool? profileOnboardingCompleted,
    bool clearGender = false,
    bool clearDailyTargetMinutes = false,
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
      gender: clearGender ? null : (gender ?? this.gender),
      dailyTargetMinutes: clearDailyTargetMinutes
          ? null
          : (dailyTargetMinutes ?? this.dailyTargetMinutes),
      haidEnabled: haidEnabled ?? this.haidEnabled,
      haidQuranNotice: haidQuranNotice ?? this.haidQuranNotice,
      periodLengthDays: periodLengthDays ?? this.periodLengthDays,
      profileOnboardingCompleted:
          profileOnboardingCompleted ?? this.profileOnboardingCompleted,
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
    haidEnabled,
    haidQuranNotice,
    periodLengthDays,
    profileOnboardingCompleted,
  ];
}
