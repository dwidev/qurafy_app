import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';
import 'ramadan_ambient.dart';
import 'typography.dart';

/// Warna ornamen khusus Mode Ramadan (emas lentera, ketupat, bintang) yang
/// melengkapi token [QurafyColors] tanpa memutus konsistensi tema.
class RamadanOrnamentPalette {
  final Color gold;
  final Color goldSoft;
  final Color goldBorder;
  final Color ketupatLight;
  final Color ketupatDark;
  final Color crescent;
  final Color star;

  const RamadanOrnamentPalette({
    required this.gold,
    required this.goldSoft,
    required this.goldBorder,
    required this.ketupatLight,
    required this.ketupatDark,
    required this.crescent,
    required this.star,
  });

  static final RamadanOrnamentPalette light = RamadanOrnamentPalette(
    gold: const Color(0xFFB7791F),
    goldSoft: const Color(0xFFFDF3D7),
    goldBorder: const Color(0xFFE6C87A),
    ketupatLight: const Color(0xFF22A06B),
    ketupatDark: const Color(0xFF0E6B47),
    crescent: const Color(0xFFC98A1C),
    star: const Color(0xFFD69E2E),
  );

  static final RamadanOrnamentPalette dark = RamadanOrnamentPalette(
    gold: const Color(0xFFF6C453),
    goldSoft: const Color(0xFFF6C453).withValues(alpha: 0.16),
    goldBorder: const Color(0xFFF6C453).withValues(alpha: 0.36),
    ketupatLight: const Color(0xFF4ADE80),
    ketupatDark: const Color(0xFF15803D),
    crescent: const Color(0xFFFBD37A),
    star: const Color(0xFFFDE68A),
  );

  /// Mengembalikan palet ornamen Ramadan sesuai brightness tema aktif.
  static RamadanOrnamentPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }
}

/// Helper tema Mode Ramadan 1448 H yang mengganti [QurafyColors] pada
/// [ThemeData] aktif tanpa merusak extension atau komponen eksisting.
class RamadanTheme {
  RamadanTheme._();

  /// Menghasilkan salinan [base] dengan palet Ramadan, [RamadanThemeMarker],
  /// serta polesan halus AppBar dan pembatas bernuansa emas sesuai brightness.
  static ThemeData themeFor(ThemeData base) {
    final isDark = base.brightness == Brightness.dark;
    final colors = isDark
        ? QurafyColors.ramadanDark
        : QurafyColors.ramadanLight;
    final ornament = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;
    final typography =
        base.extension<QurafyTypography>() ?? QurafyTypography.standard;
    final appBarHairline = ornament.goldBorder.withValues(
      alpha: isDark ? 0.36 : 0.55,
    );
    final dividerColor = Color.alphaBlend(
      ornament.goldBorder.withValues(alpha: isDark ? 0.22 : 0.34),
      colors.edgeSoft,
    );

    final updatedExtensions = base.extensions.values
        .where((ext) => ext is! QurafyColors && ext is! RamadanThemeMarker)
        .followedBy([colors, RamadanThemeMarker.active]);

    return base.copyWith(
      scaffoldBackgroundColor: colors.paper,
      colorScheme: (isDark ? ColorScheme.dark : ColorScheme.light)(
        primary: colors.accent,
        onPrimary: colors.onAccent,
        surface: colors.surface,
        onSurface: colors.ink,
        outline: colors.edge,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: colors.paper,
        foregroundColor: colors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: colors.ink),
        actionsIconTheme: IconThemeData(color: colors.ink),
        titleTextStyle: typography.heading.copyWith(
          fontWeight: FontWeight.w500,
          color: colors.ink,
          fontSize: 18.0,
        ),
        shape: Border(bottom: BorderSide(color: appBarHairline, width: 0.8)),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edgeSoft, width: 1.0),
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: dividerColor,
        thickness: 1.0,
        space: 1.0,
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edgeSoft, width: 1.0),
          borderRadius: BorderRadius.circular(14.0),
        ),
        textStyle: typography.body.copyWith(color: colors.ink),
      ),
      extensions: updatedExtensions,
    );
  }
}
