import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';
import 'ramadan_brand.dart';
import 'typography.dart';

/// Palet aksen halus Mode Ramadan (muted antique gold dan deep emerald) yang
/// melengkapi [QurafyColors] tanpa menambah warna mencolok.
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
    gold: const Color(0xFFB08A45),
    goldSoft: const Color(0xFFF5EFE3),
    goldBorder: const Color(0xFFC6A15B).withValues(alpha: 0.34),
    ketupatLight: const Color(0xFF145A43),
    ketupatDark: const Color(0xFF0F3D2E),
    crescent: const Color(0xFFB08A45),
    star: const Color(0xFF0F3D2E),
  );

  static final RamadanOrnamentPalette dark = RamadanOrnamentPalette(
    gold: const Color(0xFFC6A15B),
    goldSoft: const Color(0xFFC6A15B).withValues(alpha: 0.12),
    goldBorder: const Color(0xFFC6A15B).withValues(alpha: 0.26),
    ketupatLight: const Color(0xFFC6A15B),
    ketupatDark: const Color(0xFF145A43),
    crescent: const Color(0xFFC6A15B),
    star: const Color(0xFFF4EFE4),
  );

  /// Mengembalikan palet aksen Ramadan sesuai brightness tema aktif.
  static RamadanOrnamentPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }
}

/// Helper tema Mode Ramadan 1448 H yang mengganti [QurafyColors] pada
/// [ThemeData] aktif dengan gaya datar, hairline emas redup, dan tombol
/// berkontras AA tanpa gradasi atau glow tambahan.
class RamadanTheme {
  RamadanTheme._();

  /// Menghasilkan salinan [base] dengan palet Ramadan, [RamadanThemeMarker],
  /// hairline AppBar/divider emas redup, kartu datar, serta tombol utama
  /// zamrud/emas yang konsisten di mode terang maupun gelap.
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
      alpha: isDark ? 0.24 : 0.38,
    );
    final hairlineBase = isDark ? colors.edge : colors.edgeSoft;
    final dividerColor = Color.alphaBlend(
      ornament.goldBorder.withValues(alpha: isDark ? 0.16 : 0.24),
      hairlineBase,
    );
    final cardBorderColor = isDark ? colors.edge : colors.edgeSoft;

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
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: cardBorderColor, width: 1.0),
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
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: cardBorderColor, width: 1.0),
          borderRadius: BorderRadius.circular(14.0),
        ),
        textStyle: typography.body.copyWith(color: colors.ink),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.ink,
          side: BorderSide(color: colors.edge, width: 1.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colors.accent),
      ),
      extensions: updatedExtensions,
    );
  }
}
