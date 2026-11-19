import 'package:flutter/material.dart';

/// Warna umpan balik koreksi tilawah — token terpisah dari [QurafyColors].
///
/// Mengikuti preseden [TajweedColors]: warna semantik khusus domain tidak masuk
/// ke palet dasar putih–hitam–hijau. Merah di sini adalah warna *huruf yang
/// salah diucapkan*, kuning untuk kata yang dibantu, dan hijau untuk kata yang
/// benar — bukan status UI error/danger.
class RecitationFeedbackColors
    extends ThemeExtension<RecitationFeedbackColors> {
  /// Kata yang diucapkan benar.
  final Color correct;

  /// Kata yang dibantu (tersingkap lewat bantuan).
  final Color helped;

  /// Kata yang diucapkan keliru.
  final Color incorrect;

  /// Kata yang terlewat (sama keluarga merah, dibedakan garis putus-putus).
  final Color skipped;

  const RecitationFeedbackColors({
    required this.correct,
    required this.helped,
    required this.incorrect,
    required this.skipped,
  });

  static const RecitationFeedbackColors light = RecitationFeedbackColors(
    correct: Color(0xFF16A34A),
    helped: Color(0xFFD97706),
    incorrect: Color(0xFFD92D20),
    skipped: Color(0xFFE5484D),
  );

  static const RecitationFeedbackColors dark = RecitationFeedbackColors(
    correct: Color(0xFF4ADE80),
    helped: Color(0xFFFBBF24),
    incorrect: Color(0xFFF97066),
    skipped: Color(0xFFF87171),
  );

  @override
  RecitationFeedbackColors copyWith({
    Color? correct,
    Color? helped,
    Color? incorrect,
    Color? skipped,
  }) {
    return RecitationFeedbackColors(
      correct: correct ?? this.correct,
      helped: helped ?? this.helped,
      incorrect: incorrect ?? this.incorrect,
      skipped: skipped ?? this.skipped,
    );
  }

  @override
  RecitationFeedbackColors lerp(
    ThemeExtension<RecitationFeedbackColors>? other,
    double t,
  ) {
    if (other is! RecitationFeedbackColors) return this;
    return RecitationFeedbackColors(
      correct: Color.lerp(correct, other.correct, t)!,
      helped: Color.lerp(helped, other.helped, t)!,
      incorrect: Color.lerp(incorrect, other.incorrect, t)!,
      skipped: Color.lerp(skipped, other.skipped, t)!,
    );
  }
}
