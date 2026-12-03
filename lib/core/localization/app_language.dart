/// Bahasa antarmuka yang didukung aplikasi.
///
/// [code] dipakai untuk `Locale` dan nilai tersimpan, [intlLocale] untuk
/// `DateFormat`/`NumberFormat`, dan [nativeName] ditampilkan apa adanya di
/// pemilih bahasa (endonym) supaya tetap terbaca apa pun bahasa aktifnya.
enum AppLanguage {
  en(code: 'en', intlLocale: 'en_US', nativeName: 'English'),
  id(code: 'id', intlLocale: 'id_ID', nativeName: 'Bahasa Indonesia');

  const AppLanguage({
    required this.code,
    required this.intlLocale,
    required this.nativeName,
  });

  final String code;
  final String intlLocale;
  final String nativeName;

  /// English adalah default untuk pengguna baru, tidak mengikuti bahasa OS.
  static const AppLanguage defaultLanguage = AppLanguage.en;

  /// Bahasa untuk [code]; nilai kosong atau tidak dikenal jatuh ke default.
  static AppLanguage fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return defaultLanguage;
  }

  /// Kode yang dikirim ke dan diterima dari backend (`id` atau `en`).
  String get serverCode => code;

  /// Bahasa dari nilai backend.
  ///
  /// Backend memakai `id` sebagai bawaan, jadi nilai kosong atau tidak dikenal
  /// jatuh ke `id` — bukan ke [defaultLanguage] yang dipakai saat pengguna
  /// belum pernah memilih apa pun di perangkat.
  static AppLanguage fromServerCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return AppLanguage.id;
  }
}
