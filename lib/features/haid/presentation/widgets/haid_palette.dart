import 'package:flutter/material.dart';

/// Palet warna feminin khusus halaman tracker haid (blush, dusty-rose, merah
/// haid, dan deep berry) yang mendukung tema terang maupun tema gelap dengan
/// kontras teks minimal WCAG AA.
class HaidPalette {
  final Color pageTint;
  final Color heroBlushStart;
  final Color heroBlushEnd;
  final Color heroBlushBorder;

  final Color activeSurfaceStart;
  final Color activeSurfaceEnd;
  final Color activeSurfaceBorder;
  final Color activeOnSurface;
  final Color activeOnSurfaceMuted;
  final Color activeChipBg;
  final Color activeChipBorder;
  final Color activeButtonBg;
  final Color activeButtonFg;

  final Color ctaStart;
  final Color ctaEnd;
  final Color ctaForeground;

  final Color periodRed;
  final Color periodRedDeep;
  final Color periodOnRed;
  final Color predictedTint;
  final Color predictedBorder;

  final Color roseSoft;
  final Color roseBorder;
  final Color roseTrack;
  final Color roseMuted;
  final Color roseInk;

  const HaidPalette({
    required this.pageTint,
    required this.heroBlushStart,
    required this.heroBlushEnd,
    required this.heroBlushBorder,
    required this.activeSurfaceStart,
    required this.activeSurfaceEnd,
    required this.activeSurfaceBorder,
    required this.activeOnSurface,
    required this.activeOnSurfaceMuted,
    required this.activeChipBg,
    required this.activeChipBorder,
    required this.activeButtonBg,
    required this.activeButtonFg,
    required this.ctaStart,
    required this.ctaEnd,
    required this.ctaForeground,
    required this.periodRed,
    required this.periodRedDeep,
    required this.periodOnRed,
    required this.predictedTint,
    required this.predictedBorder,
    required this.roseSoft,
    required this.roseBorder,
    required this.roseTrack,
    required this.roseMuted,
    required this.roseInk,
  });

  static final HaidPalette light = HaidPalette(
    pageTint: const Color(0xFFFFFBFB),
    heroBlushStart: const Color(0xFFFFF5F7),
    heroBlushEnd: const Color(0xFFFFFFFF),
    heroBlushBorder: const Color(0xFFF3DCE1),
    activeSurfaceStart: const Color(0xFF7A223C),
    activeSurfaceEnd: const Color(0xFF471123),
    activeSurfaceBorder: Colors.white.withValues(alpha: 0.14),
    activeOnSurface: const Color(0xFFFFF9FA),
    activeOnSurfaceMuted: const Color(0xFFF5D5DE),
    activeChipBg: Colors.white.withValues(alpha: 0.12),
    activeChipBorder: Colors.white.withValues(alpha: 0.18),
    activeButtonBg: const Color(0xFFFFF9FA),
    activeButtonFg: const Color(0xFF56152A),
    ctaStart: const Color(0xFFC93D5E),
    ctaEnd: const Color(0xFFA82B4A),
    ctaForeground: const Color(0xFFFFFFFF),
    periodRed: const Color(0xFFD13552),
    periodRedDeep: const Color(0xFFB52240),
    periodOnRed: const Color(0xFFFFFFFF),
    predictedTint: const Color(0xFFFDEFF2),
    predictedBorder: const Color(0xFFD66A82),
    roseSoft: const Color(0xFFFBEEF1),
    roseBorder: const Color(0xFFF2DCE1),
    roseTrack: const Color(0xFFF4E1E6),
    roseMuted: const Color(0xFF965162),
    roseInk: const Color(0xFF56182A),
  );

  static final HaidPalette dark = HaidPalette(
    pageTint: const Color(0xFF0E0A0C),
    heroBlushStart: const Color(0xFF26161C),
    heroBlushEnd: const Color(0xFF191215),
    heroBlushBorder: const Color(0xFF3E232D),
    activeSurfaceStart: const Color(0xFF661D34),
    activeSurfaceEnd: const Color(0xFF370D1B),
    activeSurfaceBorder: const Color(0xFF913C56).withValues(alpha: 0.45),
    activeOnSurface: const Color(0xFFFFF9FA),
    activeOnSurfaceMuted: const Color(0xFFF3CDD8),
    activeChipBg: Colors.white.withValues(alpha: 0.12),
    activeChipBorder: Colors.white.withValues(alpha: 0.18),
    activeButtonBg: const Color(0xFFFFF5F7),
    activeButtonFg: const Color(0xFF4A1425),
    ctaStart: const Color(0xFFD44768),
    ctaEnd: const Color(0xFFB33152),
    ctaForeground: const Color(0xFFFFFFFF),
    periodRed: const Color(0xFFD6405C),
    periodRedDeep: const Color(0xFFC22D4B),
    periodOnRed: const Color(0xFFFFFFFF),
    predictedTint: const Color(0xFF321A22),
    predictedBorder: const Color(0xFFE07A93),
    roseSoft: const Color(0xFF2D1921),
    roseBorder: const Color(0xFF3A222B),
    roseTrack: const Color(0xFF341E27),
    roseMuted: const Color(0xFFD9A1B0),
    roseInk: const Color(0xFFFADAE3),
  );

  /// Mengembalikan palet feminin yang sesuai dengan brightness tema aktif.
  static HaidPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }
}
