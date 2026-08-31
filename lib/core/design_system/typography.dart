import 'package:flutter/material.dart';

class QurafyTypography extends ThemeExtension<QurafyTypography> {
  final TextStyle arabic;
  final TextStyle heading;
  final TextStyle body;
  final TextStyle label;
  final TextStyle caption;
  final TextStyle fontVoice;

  const QurafyTypography({
    required this.arabic,
    required this.heading,
    required this.body,
    required this.label,
    required this.caption,
    required this.fontVoice,
  });

  static const QurafyTypography standard = QurafyTypography(
    arabic: TextStyle(
      fontSize: 28.0,
      fontFamily: 'KFGQPC Uthmanic Hafs',
      fontFamilyFallback: [
        'Amiri Quran',
        'Scheherazade New',
        'Noto Naskh Arabic',
        'serif',
      ],
      height: 2.0, // loose leading
      letterSpacing: 0.0, // strict no letter spacing
    ),
    heading: TextStyle(
      fontSize: 18.0,
      fontWeight: FontWeight.w600,
      fontFamily: 'Inter',
      fontFamilyFallback: ['sans-serif'],
    ),
    body: TextStyle(
      fontSize: 13.0,
      fontWeight: FontWeight.w400,
      fontFamily: 'Inter',
      fontFamilyFallback: ['sans-serif'],
      height: 1.5, // relaxed leading
    ),
    label: TextStyle(
      fontSize: 12.0,
      fontWeight: FontWeight.w500,
      fontFamily: 'Inter',
      fontFamilyFallback: ['sans-serif'],
    ),
    caption: TextStyle(
      fontSize: 11.0,
      fontWeight: FontWeight.w400,
      fontFamily: 'Inter',
      fontFamilyFallback: ['sans-serif'],
    ),
    fontVoice: TextStyle(
      fontFamily: 'Lora',
      fontFamilyFallback: ['Source Serif 4', 'Georgia', 'serif'],
      fontWeight: FontWeight.w500,
    ),
  );

  @override
  QurafyTypography copyWith({
    TextStyle? arabic,
    TextStyle? heading,
    TextStyle? body,
    TextStyle? label,
    TextStyle? caption,
    TextStyle? fontVoice,
  }) {
    return QurafyTypography(
      arabic: arabic ?? this.arabic,
      heading: heading ?? this.heading,
      body: body ?? this.body,
      label: label ?? this.label,
      caption: caption ?? this.caption,
      fontVoice: fontVoice ?? this.fontVoice,
    );
  }

  @override
  QurafyTypography lerp(ThemeExtension<QurafyTypography>? other, double t) {
    if (other is! QurafyTypography) return this;
    return QurafyTypography(
      arabic: TextStyle.lerp(arabic, other.arabic, t)!,
      heading: TextStyle.lerp(heading, other.heading, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
      fontVoice: TextStyle.lerp(fontVoice, other.fontVoice, t)!,
    );
  }
}
