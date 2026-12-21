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

  /// Accent yang jauh lebih pucat lagi, untuk permukaan yang harus terbaca
  /// sebagai "sedikit berbeda" alih-alih sebagai blok warna.
  ///
  /// [accentSoft] dipakai untuk elemen tunggal yang memang harus menonjol
  /// (chip terpilih, kotak ikon, hari ini pada kalender). Warnanya terlalu kuat
  /// bila dipakai sebagai latar **banyak baris sekaligus** — daftar panjang akan
  /// jadi blok hijau. Inilah yang dipakai di situ.
  final Color accentFaint;

  final Color onAccent;
  final Color chart;

  /// Hijau **pekat** — dipakai batang "grup" pada grafik aktivitas, dan
  /// penanda "hari ini" di kalender konsistensi.
  ///
  /// Berbeda dari [accent]/[chart] yang lebih terang (aksen personal): ini
  /// hijau tua yang menandai kehadiran/kebersamaan, bukan pencapaian tunggal.
  final Color accentDeep;

  final Color heroGradientStart;
  final Color heroGradientEnd;
  final Color miss;

  /// Merah untuk aksi merusak (mis. "Batalkan target khatam").
  ///
  /// Berbeda dari [miss] yang semantiknya "jadwal terlewat" — ini khusus
  /// penanda aksi destruktif di menu/tombol.
  final Color danger;

  /// Penanda peringatan netral (bukan destruktif): dipakai ikon disclaimer
  /// ketika fitur tidak aktif karena pengaturan sistem, mis. notifikasi mati.
  final Color warning;

  /// Gradasi gelap khas Khatam Plan — dipakai kartu target & CTA utama.
  ///
  /// Sebelumnya warna ini disalin hardcoded di 4 file (today_schedule_hero_card,
  /// recovery_plan_sheet, edit_plan_sheet). Disatukan di sini supaya konsisten.
  final Color planSurfaceStart;
  final Color planSurfaceEnd;
  final Color planSurfaceBorder;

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
    required this.accentFaint,
    required this.onAccent,
    required this.chart,
    required this.accentDeep,
    required this.heroGradientStart,
    required this.heroGradientEnd,
    required this.miss,
    required this.danger,
    required this.warning,
    required this.planSurfaceStart,
    required this.planSurfaceEnd,
    required this.planSurfaceBorder,
  });

  static final QurafyColors light = QurafyColors(
    paper: const Color(0xFFFAFAFA),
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
    // 6%: batas terendah yang masih terbaca sebagai hijau, bukan sebagai
    // permukaan yang kotor. Di 4% latarnya hampir tak terlihat, di 10% (sama
    // dengan accentSoft) satu daftar panjang sudah jadi blok hijau.
    accentFaint: Color.alphaBlend(
      const Color(0xFF16A34A).withValues(alpha: 0.06),
      const Color(0xFFFFFFFF),
    ),
    onAccent: const Color(0xFFFFFFFF),
    chart: const Color(0xFF16A34A),
    accentDeep: const Color(0xFF047857),
    heroGradientStart: const Color(0xFFECFDF5),
    heroGradientEnd: const Color(0xFFFFFFFF),
    miss: Color.alphaBlend(
      const Color(0xFFE7000B).withValues(alpha: 0.10),
      const Color(0xFFFFFFFF),
    ),
    danger: const Color(0xFFEF4444),
    warning: const Color(0xFFB45309),
    planSurfaceStart: const Color(0xFF26292B),
    planSurfaceEnd: const Color(0xFF0D0F10),
    planSurfaceBorder: Colors.white.withValues(alpha: 0.10),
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
    // Di atas gelap, alpha yang lebih kecil dari ini hilang sama sekali:
    // latarnya tidak lagi terbaca sebagai "hijau tipis", hanya sebagai hitam
    // yang sedikit berbeda dan tak terjelaskan.
    accentFaint: const Color(0xFF4ADE80).withValues(alpha: 0.09),
    onAccent: const Color(0xFF052E10),
    chart: const Color(0xFF22C55E),
    accentDeep: const Color(0xFF10B981),
    heroGradientStart: const Color(0xFF052E14),
    heroGradientEnd: const Color(0xFF0A0A0A),
    miss: Color.alphaBlend(
      const Color(0xFFEF4444).withValues(alpha: 0.10),
      const Color(0xFF171717),
    ),
    danger: const Color(0xFFF87171),
    warning: const Color(0xFFFBBF24),
    planSurfaceStart: const Color(0xFF222222),
    planSurfaceEnd: const Color(0xFF121212),
    planSurfaceBorder: const Color(0xFF2E2E2E).withValues(alpha: 0.6),
  );

  /// Palet terang Mode Ramadan 1448 H — krem hangat, zamrud teduh, dan aksen
  /// emas lembut dengan rasio kontras aman untuk teks maupun ikon.
  static final QurafyColors ramadanLight = QurafyColors(
    paper: const Color(0xFFFAF7F0),
    surface: const Color(0xFFFFFDF9),
    edge: const Color(0xFFE5DCC8),
    edgeSoft: const Color(0xFFF1EADA),
    ink: const Color(0xFF10221B),
    body: const Color(0xFF23382F),
    muted: const Color(0xFF56665E),
    faint: const Color(0xFF8A968F),
    accent: const Color(0xFF0F7A52),
    accentSoft: Color.alphaBlend(
      const Color(0xFF0F7A52).withValues(alpha: 0.11),
      const Color(0xFFFFFDF9),
    ),
    accentFaint: Color.alphaBlend(
      const Color(0xFF0F7A52).withValues(alpha: 0.06),
      const Color(0xFFFFFDF9),
    ),
    onAccent: const Color(0xFFFFFFFF),
    chart: const Color(0xFF0F7A52),
    accentDeep: const Color(0xFF065F46),
    heroGradientStart: const Color(0xFFE9F5EC),
    heroGradientEnd: const Color(0xFFFDF6E7),
    miss: Color.alphaBlend(
      const Color(0xFFE7000B).withValues(alpha: 0.09),
      const Color(0xFFFFFDF9),
    ),
    danger: const Color(0xFFDC2626),
    warning: const Color(0xFFB45309),
    planSurfaceStart: const Color(0xFF0E4432),
    planSurfaceEnd: const Color(0xFF07231A),
    planSurfaceBorder: const Color(0xFFD9A326).withValues(alpha: 0.30),
  );

  /// Palet gelap Mode Ramadan 1448 H — hijau malam zamrud tenang dengan teks
  /// gading hangat dan aksen lentera emas yang tetap nyaman di mata.
  static final QurafyColors ramadanDark = QurafyColors(
    paper: const Color(0xFF071410),
    surface: const Color(0xFF0F221B),
    edge: const Color(0xFF244236),
    edgeSoft: const Color(0xFF173026),
    ink: const Color(0xFFF7F3E9),
    body: const Color(0xFFE1DDD2),
    muted: const Color(0xFFA0B4A9),
    faint: const Color(0xFF6B8175),
    accent: const Color(0xFF34D399),
    accentSoft: const Color(0xFF34D399).withValues(alpha: 0.16),
    accentFaint: const Color(0xFF34D399).withValues(alpha: 0.09),
    onAccent: const Color(0xFF052E1C),
    chart: const Color(0xFF10B981),
    accentDeep: const Color(0xFF6EE7B7),
    heroGradientStart: const Color(0xFF0E3728),
    heroGradientEnd: const Color(0xFF071410),
    miss: Color.alphaBlend(
      const Color(0xFFEF4444).withValues(alpha: 0.12),
      const Color(0xFF0F221B),
    ),
    danger: const Color(0xFFF87171),
    warning: const Color(0xFFFBBF24),
    planSurfaceStart: const Color(0xFF124231),
    planSurfaceEnd: const Color(0xFF071D15),
    planSurfaceBorder: const Color(0xFFFBBF24).withValues(alpha: 0.32),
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
    Color? accentFaint,
    Color? onAccent,
    Color? chart,
    Color? accentDeep,
    Color? heroGradientStart,
    Color? heroGradientEnd,
    Color? miss,
    Color? danger,
    Color? warning,
    Color? planSurfaceStart,
    Color? planSurfaceEnd,
    Color? planSurfaceBorder,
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
      accentFaint: accentFaint ?? this.accentFaint,
      onAccent: onAccent ?? this.onAccent,
      chart: chart ?? this.chart,
      accentDeep: accentDeep ?? this.accentDeep,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
      miss: miss ?? this.miss,
      danger: danger ?? this.danger,
      warning: warning ?? this.warning,
      planSurfaceStart: planSurfaceStart ?? this.planSurfaceStart,
      planSurfaceEnd: planSurfaceEnd ?? this.planSurfaceEnd,
      planSurfaceBorder: planSurfaceBorder ?? this.planSurfaceBorder,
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
      accentFaint: Color.lerp(accentFaint, other.accentFaint, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      chart: Color.lerp(chart, other.chart, t)!,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t)!,
      heroGradientStart: Color.lerp(
        heroGradientStart,
        other.heroGradientStart,
        t,
      )!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
      miss: Color.lerp(miss, other.miss, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      planSurfaceStart: Color.lerp(
        planSurfaceStart,
        other.planSurfaceStart,
        t,
      )!,
      planSurfaceEnd: Color.lerp(planSurfaceEnd, other.planSurfaceEnd, t)!,
      planSurfaceBorder: Color.lerp(
        planSurfaceBorder,
        other.planSurfaceBorder,
        t,
      )!,
    );
  }
}
