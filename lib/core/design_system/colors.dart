import 'package:flutter/material.dart';

class QurafyColors extends ThemeExtension<QurafyColors> {
  final Color paper;
  final Color surface;
  final Color edge;
  final Color edgeSoft;
  final Color ink;
  final Color body;
  final Color muted;
  final Color faint;
  final Color accent;
  final Color accentSoft;
  final Color onAccent;
  final Color chart;
  final Color heroGradientStart;
  final Color heroGradientEnd;
  final Color miss;

  const QurafyColors({
    required this.paper,
    required this.surface,
    required this.edge,
    required this.edgeSoft,
    required this.ink,
    required this.body,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.chart,
    required this.heroGradientStart,
    required this.heroGradientEnd,
    required this.miss,
  });

  static final QurafyColors light = QurafyColors(
    paper: const Color(0xFFFFFFFF),
    surface: const Color(0xFFFFFFFF),
    edge: const Color(0xFFE5E5E5),
    edgeSoft: const Color(0xFFF2F2F2),
    ink: const Color(0xFF0A0A0A),
    body: const Color(0xFF262626),
    muted: const Color(0xFF737373),
    faint: const Color(0xFFA3A3A3),
    accent: const Color(0xFF16A34A),
    accentSoft: Color.alphaBlend(
      const Color(0xFF16A34A).withValues(alpha: 0.10), // 10% di atas surface
      const Color(0xFFFFFFFF),
    ),
    onAccent: const Color(0xFFFFFFFF),
    chart: const Color(0xFF16A34A),
    heroGradientStart: const Color(0xFFECFDF5),
    heroGradientEnd: const Color(0xFFFFFFFF),
    miss: Color.alphaBlend(
      const Color(0xFFE7000B).withValues(alpha: 0.10),
      const Color(0xFFFFFFFF),
    ),
  );

  static final QurafyColors dark = QurafyColors(
    paper: const Color(0xFF0A0A0A),
    surface: const Color(0xFF171717),
    edge: const Color(0xFF2E2E2E),
    edgeSoft: const Color(0xFF1F1F1F),
    ink: const Color(0xFFFAFAFA),
    body: const Color(0xFFE5E5E5),
    muted: const Color(0xFFA3A3A3),
    faint: const Color(0xFF737373),
    accent: const Color(0xFF4ADE80),
    accentSoft: const Color(0xFF4ADE80).withValues(alpha: 0.16), // 16% alpha
    onAccent: const Color(0xFF052E10),
    chart: const Color(0xFF22C55E),
    heroGradientStart: const Color(0xFF052E14),
    heroGradientEnd: const Color(0xFF0A0A0A),
    miss: Color.alphaBlend(
      const Color(0xFFEF4444).withValues(alpha: 0.10),
      const Color(0xFF171717),
    ),
  );

  @override
  QurafyColors copyWith({
    Color? paper,
    Color? surface,
    Color? edge,
    Color? edgeSoft,
    Color? ink,
    Color? body,
    Color? muted,
    Color? faint,
    Color? accent,
    Color? accentSoft,
    Color? onAccent,
    Color? chart,
    Color? heroGradientStart,
    Color? heroGradientEnd,
    Color? miss,
  }) {
    return QurafyColors(
      paper: paper ?? this.paper,
      surface: surface ?? this.surface,
      edge: edge ?? this.edge,
      edgeSoft: edgeSoft ?? this.edgeSoft,
      ink: ink ?? this.ink,
      body: body ?? this.body,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccent: onAccent ?? this.onAccent,
      chart: chart ?? this.chart,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
      miss: miss ?? this.miss,
    );
  }

  @override
  QurafyColors lerp(ThemeExtension<QurafyColors>? other, double t) {
    if (other is! QurafyColors) return this;
    return QurafyColors(
      paper: Color.lerp(paper, other.paper, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      edge: Color.lerp(edge, other.edge, t)!,
      edgeSoft: Color.lerp(edgeSoft, other.edgeSoft, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      body: Color.lerp(body, other.body, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      chart: Color.lerp(chart, other.chart, t)!,
      heroGradientStart: Color.lerp(
        heroGradientStart,
        other.heroGradientStart,
        t,
      )!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
      miss: Color.lerp(miss, other.miss, t)!,
    );
  }
}
