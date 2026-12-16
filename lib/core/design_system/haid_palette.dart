import 'package:flutter/material.dart';

/// Aksen warna semantik khusus penanda haid (merah-crimson dan rose lembut)
/// yang dipadukan dengan token netral dan hijau milik `QurafyColors`.
///
/// Permukaan dasar, border kartu, teks utama, dan kontrol navigasi tetap
/// mengambil token `QurafyColors` agar identitas Qurafy dominan; palet ini
/// dipakai selektif hanya untuk elemen yang merepresentasikan fase haid di
/// tracker, halaman Haid Pause, dan penanda kalender.
class HaidPalette {
  final Color periodFill;
  final Color periodFillActive;
  final Color periodOnRed;
  final Color periodAccent;
  final Color periodSoft;
  final Color periodSoftBorder;
  final Color periodInk;

  final Color predictedTint;
  final Color predictedBorder;

  final Color ctaBg;
  final Color ctaFg;

  final Color activeAccent;
  final Color activeBadgeBg;
  final Color activeBadgeBorder;
  final Color activeBadgeFg;
  final Color activeTrack;
  final Color activeChipBg;
  final Color activeChipBorder;
  final Color activeButtonBg;
  final Color activeButtonFg;

  const HaidPalette({
    required this.periodFill,
    required this.periodFillActive,
    required this.periodOnRed,
    required this.periodAccent,
    required this.periodSoft,
    required this.periodSoftBorder,
    required this.periodInk,
    required this.predictedTint,
    required this.predictedBorder,
    required this.ctaBg,
    required this.ctaFg,
    required this.activeAccent,
    required this.activeBadgeBg,
    required this.activeBadgeBorder,
    required this.activeBadgeFg,
    required this.activeTrack,
    required this.activeChipBg,
    required this.activeChipBorder,
    required this.activeButtonBg,
    required this.activeButtonFg,
  });

  static final HaidPalette light = HaidPalette(
    periodFill: const Color(0xFFC82E4B),
    periodFillActive: const Color(0xFFA8203B),
    periodOnRed: const Color(0xFFFFFFFF),
    periodAccent: const Color(0xFFC82E4B),
    periodSoft: Color.alphaBlend(
      const Color(0xFFC82E4B).withValues(alpha: 0.09),
      const Color(0xFFFFFFFF),
    ),
    periodSoftBorder: const Color(0xFFC82E4B).withValues(alpha: 0.20),
    periodInk: const Color(0xFF9F1D38),
    predictedTint: Color.alphaBlend(
      const Color(0xFFC82E4B).withValues(alpha: 0.07),
      const Color(0xFFFFFFFF),
    ),
    predictedBorder: const Color(0xFFD9778A),
    ctaBg: const Color(0xFFC42B48),
    ctaFg: const Color(0xFFFFFFFF),
    activeAccent: const Color(0xFFF2748B),
    activeBadgeBg: const Color(0xFFF2748B).withValues(alpha: 0.18),
    activeBadgeBorder: const Color(0xFFF2748B).withValues(alpha: 0.38),
    activeBadgeFg: const Color(0xFFFBC0CB),
    activeTrack: Colors.white.withValues(alpha: 0.14),
    activeChipBg: Colors.white.withValues(alpha: 0.08),
    activeChipBorder: Colors.white.withValues(alpha: 0.14),
    activeButtonBg: const Color(0xFFFFFFFF),
    activeButtonFg: const Color(0xFF0A0A0A),
  );

  static final HaidPalette dark = HaidPalette(
    periodFill: const Color(0xFFC83350),
    periodFillActive: const Color(0xFFD63C5A),
    periodOnRed: const Color(0xFFFFFFFF),
    periodAccent: const Color(0xFFF2748B),
    periodSoft: const Color(0xFFF2748B).withValues(alpha: 0.14),
    periodSoftBorder: const Color(0xFFF2748B).withValues(alpha: 0.28),
    periodInk: const Color(0xFFF9B4C2),
    predictedTint: const Color(0xFFF2748B).withValues(alpha: 0.12),
    predictedBorder: const Color(0xFFE87A90),
    ctaBg: const Color(0xFFC83350),
    ctaFg: const Color(0xFFFFFFFF),
    activeAccent: const Color(0xFFF2748B),
    activeBadgeBg: const Color(0xFFF2748B).withValues(alpha: 0.18),
    activeBadgeBorder: const Color(0xFFF2748B).withValues(alpha: 0.38),
    activeBadgeFg: const Color(0xFFFBC0CB),
    activeTrack: Colors.white.withValues(alpha: 0.14),
    activeChipBg: Colors.white.withValues(alpha: 0.08),
    activeChipBorder: Colors.white.withValues(alpha: 0.14),
    activeButtonBg: const Color(0xFFFAFAFA),
    activeButtonFg: const Color(0xFF0A0A0A),
  );

  /// Mengembalikan aksen semantik haid sesuai brightness tema aktif.
  static HaidPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }
}
