import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import 'colors.dart';
import 'recitation_feedback_colors.dart';
import 'tajweed_colors.dart';
import 'typography.dart';

class QurafyTheme {
  QurafyTheme._();

  static ThemeData get light {
    final colors = QurafyColors.light;
    final typography = QurafyTypography.standard;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: colors.paper,
      colorScheme: ColorScheme.light(
        primary: colors.accent,
        onPrimary: colors.onAccent,
        surface: colors.surface,
        onSurface: colors.ink,
        outline: colors.edge,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      extensions: [
        colors,
        typography,
        TajweedColors.light,
        RecitationFeedbackColors.light,
      ],
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edgeSoft, width: 1.0),
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.edgeSoft,
        thickness: 1.0,
        space: 1.0,
      ),
      // Menu bawaan Flutter (elevasi 8 + sudut tajam) keluar dari bahasa visual
      // aplikasi yang flat. Disamakan: permukaan `surface`, sudut membulat,
      // garis tepi tipis, tanpa elevasi.
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edgeSoft, width: 1.0),
          borderRadius: BorderRadius.circular(14.0),
        ),
        textStyle: typography.body.copyWith(color: colors.ink),
      ),
    );
  }

  static ThemeData get dark {
    final colors = QurafyColors.dark;
    final typography = QurafyTypography.standard;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: colors.paper,
      colorScheme: ColorScheme.dark(
        primary: colors.accent,
        onPrimary: colors.onAccent,
        surface: colors.surface,
        onSurface: colors.ink,
        outline: colors.edge,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      ),
      extensions: [
        colors,
        typography,
        TajweedColors.dark,
        RecitationFeedbackColors.dark,
      ],
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edgeSoft, width: 1.0),
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.edgeSoft,
        thickness: 1.0,
        space: 1.0,
      ),
      // Lihat catatan pada varian light — menu popup disamakan dengan bahasa
      // visual flat aplikasi.
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edgeSoft, width: 1.0),
          borderRadius: BorderRadius.circular(14.0),
        ),
        textStyle: typography.body.copyWith(color: colors.ink),
      ),
    );
  }

  // Motion durations
  static const Duration motionFast = Duration(milliseconds: 100);
  static const Duration motionBase = Duration(milliseconds: 175); // 150-200ms
  static const Duration motionSlide = Duration(milliseconds: 225); // 200-250ms
}
