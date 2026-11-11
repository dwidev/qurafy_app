import 'package:flutter/material.dart';

/// Warna aturan tajwid — token terpisah dari [QurafyColors].
///
/// Palet mengikuti "kode warna mushaf": beberapa aturan berbagi satu warna.
/// Hanya dipakai saat mode tajwid menyala; nilainya fungsional, bukan dekorasi.
class TajweedColors extends ThemeExtension<TajweedColors> {
  /// Huruf tidak dibaca (ham_wasl, slnt, laam_shamsiyah).
  final Color silent;

  /// Idgham tanpa ghunnah + mutajanisain/mutaqaribain.
  final Color red;

  /// Idgham bighunnah/mimi + ghunnah + mad lazim.
  final Color pink;

  /// Iqlab + mad wajib muttasil.
  final Color blue;

  /// Ikhfa + mad thabi'i / jaiz / silah.
  final Color green;

  /// Qalqalah.
  final Color purple;

  const TajweedColors({
    required this.silent,
    required this.red,
    required this.pink,
    required this.blue,
    required this.green,
    required this.purple,
  });

  static const TajweedColors light = TajweedColors(
    silent: Color(0xFF9CA3AF),
    red: Color(0xFFE0303A),
    pink: Color(0xFFD6338A),
    blue: Color(0xFF1A62B5),
    green: Color(0xFF1B7A3E),
    purple: Color(0xFF7A2A6B),
  );

  static const TajweedColors dark = TajweedColors(
    silent: Color(0xFF6B7280),
    red: Color(0xFFF08A90),
    pink: Color(0xFFF08CC0),
    blue: Color(0xFF7FB0E8),
    green: Color(0xFF6FC48A),
    purple: Color(0xFFC98FBD),
  );

  @override
  TajweedColors copyWith({
    Color? silent,
    Color? red,
    Color? pink,
    Color? blue,
    Color? green,
    Color? purple,
  }) {
    return TajweedColors(
      silent: silent ?? this.silent,
      red: red ?? this.red,
      pink: pink ?? this.pink,
      blue: blue ?? this.blue,
      green: green ?? this.green,
      purple: purple ?? this.purple,
    );
  }

  @override
  TajweedColors lerp(ThemeExtension<TajweedColors>? other, double t) {
    if (other is! TajweedColors) return this;
    return TajweedColors(
      silent: Color.lerp(silent, other.silent, t)!,
      red: Color.lerp(red, other.red, t)!,
      pink: Color.lerp(pink, other.pink, t)!,
      blue: Color.lerp(blue, other.blue, t)!,
      green: Color.lerp(green, other.green, t)!,
      purple: Color.lerp(purple, other.purple, t)!,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TajweedColors &&
        other.silent == silent &&
        other.red == red &&
        other.pink == pink &&
        other.blue == blue &&
        other.green == green &&
        other.purple == purple;
  }

  @override
  int get hashCode => Object.hash(silent, red, pink, blue, green, purple);
}
