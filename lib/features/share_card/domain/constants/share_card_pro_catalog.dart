import '../enums/share_card_backdrop.dart';
import '../enums/share_card_font.dart';
import '../enums/share_card_gradient_option.dart';
import '../enums/share_card_session_style.dart';
import '../enums/share_card_style.dart';

/// Peta fitur kartu bagikan yang gratis dan yang khusus Pro.
///
/// Status Pro dibaca dari `EntitlementCubit` (`FeatureKeys.shareCardStyles`)
/// lewat `ShareCardProAccess` di lapisan presentation; kelas ini tetap murni
/// Dart dan menerima [isPro] sebagai parameter.
///
/// Aturannya: yang gratis harus tetap menghasilkan kartu yang layak dibagikan.
/// Pro menambah variasi susunan kartu, bukan mencabut kemampuan mengekspor:
/// semua latar, gradasi, dan font terbuka untuk semua tier.
abstract final class ShareCardProCatalog {
  /// Gaya kartu ayat yang terkunci untuk user Free.
  static const Set<ShareCardStyle> proStyles = {
    ShareCardStyle.mushaf,
    ShareCardStyle.kaca,
    ShareCardStyle.mihrab,
    ShareCardStyle.geometri,
    ShareCardStyle.potret,
    ShareCardStyle.lajur,
    ShareCardStyle.relief,
    ShareCardStyle.naskah,
    ShareCardStyle.cahaya,
  };

  /// Susunan kartu tilawah yang terkunci untuk user Free.
  static const Set<ShareCardSessionStyle> proSessionStyles = {
    ShareCardSessionStyle.pita,
    ShareCardSessionStyle.lapis,
    ShareCardSessionStyle.malam,
    ShareCardSessionStyle.ornamen,
    ShareCardSessionStyle.meterai,
    ShareCardSessionStyle.hilal,
    ShareCardSessionStyle.sinar,
    ShareCardSessionStyle.sahifah,
  };

  /// Gradasi yang terkunci untuk user Free.
  ///
  /// Kosong: semua gradasi gratis; Pro hanya membatasi pilihan susunan kartu.
  static const Set<ShareCardGradient> proGradients = {};

  /// Latar foto yang terkunci untuk user Free.
  ///
  /// Kosong: semua latar gratis; Pro hanya membatasi pilihan susunan kartu.
  static const Set<ShareCardBackdrop> proBackdrops = {};

  /// Font yang terkunci untuk user Free.
  ///
  /// Kosong: semua font gratis; Pro hanya membatasi pilihan susunan kartu.
  static const Set<ShareCardFont> proFonts = {};

  static bool locksStyle(ShareCardStyle style, {required bool isPro}) =>
      !isPro && proStyles.contains(style);

  static bool locksSessionStyle(
    ShareCardSessionStyle style, {
    required bool isPro,
  }) => !isPro && proSessionStyles.contains(style);

  /// Urutan tampil kartu ayat: gaya gratis dulu, lalu gaya Pro. Daftarnya tetap
  /// sama untuk user Pro supaya urutan kartu tidak berpindah saat tier berubah.
  static List<ShareCardStyle> get orderedStyles => [
    ...ShareCardStyle.values.where((style) => !proStyles.contains(style)),
    ...ShareCardStyle.values.where(proStyles.contains),
  ];

  static List<ShareCardSessionStyle> get orderedSessionStyles => [
    ...ShareCardSessionStyle.values.where(
      (style) => !proSessionStyles.contains(style),
    ),
    ...ShareCardSessionStyle.values.where(proSessionStyles.contains),
  ];

  static bool locksGradient(
    ShareCardGradient gradient, {
    required bool isPro,
  }) => !isPro && proGradients.contains(gradient);

  static bool locksBackdrop(
    ShareCardBackdrop backdrop, {
    required bool isPro,
  }) => !isPro && proBackdrops.contains(backdrop);

  static bool locksFont(ShareCardFont font, {required bool isPro}) =>
      !isPro && proFonts.contains(font);
}
