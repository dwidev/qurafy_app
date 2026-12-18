import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/trophy_palette.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';

/// Ambang lebar minimum (px) bagi lencana `sovereign` untuk menampilkan detail
/// penuh (ukiran alur bezel, untaian laurel, dan kilau bintang); di bawah batas
/// ini lencana tetap memakai koin emas ber-bezel bergelombang dengan mahkota
/// lebih besar agar tajam pada ukuran kecil (mis. 16 px dan 30 px).
const double _kSovereignDetailedMinSize = 34.0;

/// Lencana trofi Qurafy — visual medali perisai untuk pencapaian tilawah.
class TrophyBadge extends StatelessWidget {
  /// Angka pencapaian, dicetak sebagai angka Arab di tengah perisai.
  final int target;

  /// Tingkat kelangkaan — menentukan warna perisai.
  final TrophyTier tier;

  /// Apakah trofi ini sudah diraih.
  final bool achieved;

  /// Lebar perisai. Tinggi mengikuti rasio 48:56.
  final double size;

  /// Bentuk khusus lencana jika ingin mengesampingkan bawaan tier.
  final TrophyShape? shape;

  /// Jika false, angka di tengah tidak digambar (misal untuk mahkota sayap samping).
  final bool showLabel;

  /// Jika true, mahkota diberi ornamen garis-garis emas filigri mewah.
  final bool ornamented;

  /// Ikon opsional untuk lencana tematik (mis. fajar, malam).
  final IconData? icon;

  /// Teks kustom opsional jika ingin berbeda dari `$target`.
  final String? customLabel;

  /// Path berkas gambar/logo opsional (misal logo Qurafy untuk perintis).
  final String? imageAsset;

  /// Jumlah mahkota atau tingkat ornamen emas untuk lencana tangga Khatam (1–10).
  final int? crownCount;

  /// Tingkat ornamen keluarga Juz dari 1 (1 juz) hingga 7 (30 juz penuh).
  final int? juzLevel;

  /// Tingkat ornamen keluarga Activity dari 1 (1 jadwal) hingga 17 (1000 jadwal).
  final int? activityLevel;

  /// Tingkat polesan dan ornamen keluarga Streak dari 1 (10 hari) hingga 7 (100 hari).
  final int? streakLevel;

  const TrophyBadge({
    super.key,
    required this.target,
    required this.tier,
    required this.achieved,
    this.size = 64.0,
    this.shape,
    this.showLabel = true,
    this.ornamented = false,
    this.icon,
    this.customLabel,
    this.imageAsset,
    this.crownCount,
    this.juzLevel,
    this.activityLevel,
    this.streakLevel,
  });

  /// Memetakan ambang angka juz ke tingkat visual 1–7 saat [juzLevel] tidak diisi.
  static int _inferJuzLevel(int target) => switch (target) {
    <= 1 => 1,
    <= 5 => 2,
    <= 10 => 3,
    <= 15 => 4,
    <= 20 => 5,
    <= 25 => 6,
    _ => 7,
  };

  /// Memetakan ambang angka jadwal ke tingkat visual 1–17 saat [activityLevel] tidak diisi.
  static int _inferActivityLevel(int target) => switch (target) {
    <= 1 => 1,
    <= 10 => 2,
    <= 25 => 3,
    <= 50 => 4,
    <= 75 => 5,
    <= 100 => 6,
    <= 150 => 7,
    <= 200 => 8,
    <= 250 => 9,
    <= 300 => 10,
    <= 400 => 11,
    <= 500 => 12,
    <= 600 => 13,
    <= 700 => 14,
    <= 800 => 15,
    <= 900 => 16,
    _ => 17,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    const white = Colors.white;

    final resolvedShape =
        shape ??
        switch (tier) {
          TrophyTier.common => TrophyShape.shield,
          TrophyTier.rare => TrophyShape.octagon,
          TrophyTier.epic => TrophyShape.rosette,
          TrophyTier.mythic => TrophyShape.star,
          TrophyTier.legendary => TrophyShape.crown,
        };

    if (resolvedShape == TrophyShape.tripleCrown) {
      return TripleCrownBadge(
        target: target,
        tier: tier,
        achieved: achieved,
        size: size,
      );
    }

    final baseTop = !achieved
        ? colors.surface
        : switch (tier) {
            TrophyTier.common => TrophyPalette.commonStart,
            TrophyTier.rare => TrophyPalette.rareStart,
            TrophyTier.epic => TrophyPalette.epicStart,
            TrophyTier.mythic => TrophyPalette.mythicStart,
            TrophyTier.legendary => TrophyPalette.legendaryStart,
          };
    final baseBottom = !achieved
        ? colors.edgeSoft
        : switch (tier) {
            TrophyTier.common => TrophyPalette.commonEnd,
            TrophyTier.rare => TrophyPalette.rareEnd,
            TrophyTier.epic => TrophyPalette.epicEnd,
            TrophyTier.mythic => TrophyPalette.mythicEnd,
            TrophyTier.legendary => TrophyPalette.legendaryEnd,
          };
    final isKetupat =
        resolvedShape == TrophyShape.ketupat ||
        resolvedShape == TrophyShape.ketupatKhatam;
    final isKhatamCrown = resolvedShape == TrophyShape.khatamCrown;
    final resolvedCrownCount = isKhatamCrown
        ? (crownCount ?? target).clamp(1, 10)
        : crownCount;
    final isJuz = resolvedShape == TrophyShape.juz;
    final resolvedJuzLevel = isJuz
        ? (juzLevel ?? _inferJuzLevel(target)).clamp(1, 7)
        : juzLevel;
    final isActivity = resolvedShape == TrophyShape.activity;
    final resolvedActivityLevel = isActivity
        ? (activityLevel ?? _inferActivityLevel(target)).clamp(1, 17)
        : activityLevel;
    final isStreakRadiant = resolvedShape == TrophyShape.streakRadiant;
    final resolvedStreakLevel = isStreakRadiant
        ? (streakLevel ?? 7).clamp(1, 7)
        : streakLevel?.clamp(1, 7);
    final isStreakPolished =
        isStreakRadiant ||
        (resolvedStreakLevel != null &&
            (resolvedShape == TrophyShape.shield ||
                resolvedShape == TrophyShape.octagon ||
                resolvedShape == TrophyShape.rosette ||
                resolvedShape == TrophyShape.star));
    final isPioneer = resolvedShape == TrophyShape.pioneerMedallion;
    final isSupporterGem = resolvedShape == TrophyShape.supporterGem;
    final isSovereign = resolvedShape == TrophyShape.sovereign;
    final isCustomIllustratedSpecial =
        isKetupat ||
        resolvedShape == TrophyShape.dawnHorizon ||
        resolvedShape == TrophyShape.nightLantern;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rimTop = isKetupat || isKhatamCrown
        ? TrophyPalette.legendaryRim
        : switch (tier) {
            TrophyTier.common => white.withValues(alpha: 0.75),
            TrophyTier.rare => white.withValues(alpha: 0.60),
            TrophyTier.epic => TrophyPalette.epicRim,
            TrophyTier.mythic => TrophyPalette.mythicRim,
            TrophyTier.legendary => TrophyPalette.legendaryRim,
          };

    return SizedBox(
      width: size,
      height: size * 60 / 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _TrophyBadgePainter(
                shape: resolvedShape,
                tier: tier,
                achieved: achieved,
                isDark: isDark,
                mutedColor: colors.muted,
                base: _fill(baseTop, baseBottom),
                rim: _fill(
                  achieved ? rimTop : colors.muted.withValues(alpha: 0.40),
                  achieved
                      ? white.withValues(alpha: 0.04)
                      : colors.muted.withValues(alpha: 0.25),
                ),
                line: achieved ? white.withValues(alpha: 0.30) : colors.edge,
                inset: Colors.black.withValues(alpha: achieved ? 0.22 : 0.04),
                gloss: _fill(
                  white.withValues(alpha: achieved ? 0.20 : 0.30),
                  white.withValues(alpha: 0.0),
                ),
                shade: _fill(
                  Colors.transparent,
                  Colors.black.withValues(alpha: achieved ? 0.20 : 0.05),
                ),
                shadow: Colors.black.withValues(alpha: achieved ? 0.30 : 0.10),
                ornamented: ornamented,
                showLabel: showLabel,
                crownCount: resolvedCrownCount,
                juzLevel: resolvedJuzLevel,
                activityLevel: resolvedActivityLevel,
                streakLevel: resolvedStreakLevel,
              ),
            ),
          ),
          if (showLabel && isKhatamCrown)
            Transform.translate(
              offset: Offset(0.0, size * (14.0 / 52.0)),
              child: SizedBox(
                width: size * (23.0 / 52.0),
                height: size * (8.2 / 52.0),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Text(
                    customLabel ?? 'Ke-$target',
                    maxLines: 1,
                    style: typography.body.copyWith(
                      fontSize: size * 0.19,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: achieved ? const Color(0xFFFFFDF5) : colors.muted,
                      shadows: achieved
                          ? [
                              Shadow(
                                color: const Color(0xFF3B1702)
                                    .withValues(alpha: 0.68),
                                offset: const Offset(0.0, 0.8),
                                blurRadius: 1.5,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ),
            )
          else if (showLabel && isJuz)
            _buildJuzLabel(
              bodyStyle: typography.body,
              mutedColor: colors.muted,
              level: resolvedJuzLevel!,
            )
          else if (showLabel && isActivity)
            _buildActivityLabel(
              bodyStyle: typography.body,
              mutedColor: colors.muted,
              level: resolvedActivityLevel!,
            )
          else if (showLabel && isPioneer)
            _buildPioneerCenter(
              bodyStyle: typography.body,
              mutedColor: colors.muted,
              isDark: isDark,
            )
          else if (showLabel && isSupporterGem)
            _buildSupporterGemCenter(
              bodyStyle: typography.body,
              mutedColor: colors.muted,
            )
          else if (showLabel && isSovereign)
            _buildSovereignCenter(
              bodyStyle: typography.body,
              mutedColor: colors.muted,
              isDark: isDark,
            )
          else if (showLabel && isStreakPolished)
            _buildStreakLabel(
              bodyStyle: typography.body,
              mutedColor: colors.muted,
              level: resolvedStreakLevel!,
              isDark: isDark,
            )
          else if (showLabel && !isCustomIllustratedSpecial)
            Transform.translate(
              offset: Offset(
                0.0,
                resolvedShape == TrophyShape.crown ? size * 0.08 : 0.0,
              ),
              child: SizedBox(
                width: resolvedShape == TrophyShape.crown
                    ? size * 0.42
                    : size * 0.50,
                height: resolvedShape == TrophyShape.crown
                    ? size * 0.26
                    : size * 0.40,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: imageAsset != null
                      ? Container(
                          width: size * 0.44,
                          height: size * 0.44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: achieved
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.12),
                            boxShadow: achieved
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.22,
                                      ),
                                      blurRadius: 3.5,
                                      offset: const Offset(0.0, 1.0),
                                    ),
                                  ]
                                : null,
                            border: Border.all(
                              color: achieved
                                  ? const Color(0xFFF7C852)
                                  : Colors.white.withValues(alpha: 0.18),
                              width: 1.0,
                            ),
                          ),
                          padding: EdgeInsets.all(size * 0.05),
                          child: Image.asset(
                            imageAsset!,
                            fit: BoxFit.contain,
                            color: achieved
                                ? null
                                : colors.muted.withValues(alpha: 0.45),
                            colorBlendMode: achieved ? null : BlendMode.srcIn,
                          ),
                        )
                      : icon != null
                      ? Icon(
                          icon,
                          size: size * 0.34,
                          color: achieved ? white : colors.muted,
                          shadows: achieved
                              ? [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    offset: const Offset(0.0, 1.0),
                                    blurRadius: 2.0,
                                  ),
                                ]
                              : null,
                        )
                      : Text(
                          customLabel ?? '$target',
                          maxLines: 1,
                          style: typography.body.copyWith(
                            fontSize: resolvedShape == TrophyShape.crown
                                ? size * 0.30
                                : size * 0.34,
                            height: 1.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6,
                            color: achieved ? white : colors.muted,
                            shadows: achieved
                                ? [
                                    Shadow(
                                      color: Colors.black.withValues(
                                        alpha:
                                            (resolvedShape ==
                                                    TrophyShape.crown ||
                                                target == 8 ||
                                                target == 10 ||
                                                target == 30 ||
                                                target == 100 ||
                                                target == 500 ||
                                                target == 1000 ||
                                                target == 2026)
                                            ? 0.55
                                            : 0.40,
                                      ),
                                      offset: const Offset(0.0, 1.0),
                                      blurRadius:
                                          (resolvedShape == TrophyShape.crown ||
                                              target == 8 ||
                                              target == 10 ||
                                              target == 30 ||
                                              target == 100 ||
                                              target == 500 ||
                                              target == 1000 ||
                                              target == 2026)
                                          ? 2.0
                                          : 1.5,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Membangun label angka keluarga Juz agar posisi dan kontrasnya tepat di
  /// setiap tingkat ornamen (pusat medali untuk level 1–6, plak bawah untuk level 7).
  Widget _buildJuzLabel({
    required TextStyle bodyStyle,
    required Color mutedColor,
    required int level,
  }) {
    final isPeak = level == 7;
    final offsetY = switch (level) {
      7 => size * (14.5 / 52.0),
      3 => size * (5.0 / 52.0),
      1 || 2 => size * (1.8 / 52.0),
      _ => size * (0.2 / 52.0),
    };
    final boxWidth = switch (level) {
      7 => size * (21.0 / 52.0),
      3 => size * 0.42,
      1 || 2 => size * 0.44,
      _ => size * 0.42,
    };
    final boxHeight = switch (level) {
      7 => size * (8.2 / 52.0),
      3 => size * 0.28,
      1 || 2 => size * 0.34,
      _ => size * 0.32,
    };
    final fontSize = switch (level) {
      7 => size * 0.21,
      3 => size * 0.30,
      1 || 2 => size * 0.33,
      _ => size * 0.31,
    };

    return Transform.translate(
      offset: Offset(0.0, offsetY),
      child: SizedBox(
        width: boxWidth,
        height: boxHeight,
        child: FittedBox(
          fit: BoxFit.contain,
          child: Text(
            customLabel ?? '$target',
            maxLines: 1,
            style: bodyStyle.copyWith(
              fontSize: fontSize,
              height: 1.0,
              fontWeight: isPeak ? FontWeight.w800 : FontWeight.w700,
              letterSpacing: isPeak ? -0.2 : -0.5,
              color: achieved ? const Color(0xFFFFFDF5) : mutedColor,
              shadows: achieved
                  ? [
                      Shadow(
                        color: (isPeak ? const Color(0xFF022C22) : Colors.black)
                            .withValues(alpha: isPeak ? 0.72 : 0.48),
                        offset: const Offset(0.0, 0.9),
                        blurRadius: isPeak ? 1.6 : 1.8,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  /// Membangun label angka keluarga Activity agar posisi dan kontrasnya tepat
  /// di dalam badan kartu jadwal (level 1–16) maupun plak bawah puncak `1000` (level 17).
  Widget _buildActivityLabel({
    required TextStyle bodyStyle,
    required Color mutedColor,
    required int level,
  }) {
    final isPeak = level == 17;
    final isLegendary = level >= 12 && !isPeak;
    final offsetY = switch (level) {
      17 => size * (15.2 / 52.0),
      8 || 12 => size * (2.6 / 52.0),
      3 || 7 || 9 || 10 || 11 || 13 || 14 || 15 || 16 => size * (4.6 / 52.0),
      _ => size * (4.0 / 52.0),
    };
    final boxWidth = switch (level) {
      17 => size * (23.6 / 52.0),
      _ => size * 0.48,
    };
    final boxHeight = switch (level) {
      17 => size * (8.2 / 52.0),
      _ => size * 0.28,
    };
    final fontSize = switch (level) {
      17 => size * 0.195,
      >= 6 => size * 0.285,
      _ => size * 0.31,
    };

    return Transform.translate(
      offset: Offset(0.0, offsetY),
      child: SizedBox(
        width: boxWidth,
        height: boxHeight,
        child: FittedBox(
          fit: BoxFit.contain,
          child: Text(
            customLabel ?? '$target',
            maxLines: 1,
            style: bodyStyle.copyWith(
              fontSize: fontSize,
              height: 1.0,
              fontWeight: isPeak || isLegendary
                  ? FontWeight.w800
                  : FontWeight.w700,
              letterSpacing: isPeak ? -0.3 : -0.5,
              color: achieved ? const Color(0xFFFFFDF5) : mutedColor,
              shadows: achieved
                  ? [
                      Shadow(
                        color:
                            (isPeak
                                    ? const Color(0xFF022C22)
                                    : isLegendary
                                    ? const Color(0xFF4A1D03)
                                    : Colors.black)
                                .withValues(
                                  alpha: isPeak
                                      ? 0.78
                                      : isLegendary
                                      ? 0.74
                                      : 0.48,
                                ),
                        offset: const Offset(0.0, 0.9),
                        blurRadius: isPeak || isLegendary ? 2.0 : 1.7,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  /// Membangun pusat medali Perintis Qurafy yang menata logo di dalam
  /// sumur kameo perunggu-emas tanpa tampak seperti aset polos tanpa bingkai.
  Widget _buildPioneerCenter({
    required TextStyle bodyStyle,
    required Color mutedColor,
    required bool isDark,
  }) {
    final cameoSize = size * (21.6 / 52.0);
    final innerPad = size * (3.1 / 52.0);

    return Transform.translate(
      offset: Offset(0.0, -size * (1.0 / 52.0)),
      child: SizedBox(
        width: cameoSize,
        height: cameoSize,
        child: ClipOval(
          child: Padding(
            padding: EdgeInsets.all(innerPad),
            child: imageAsset != null
                ? Image.asset(
                    imageAsset!,
                    fit: BoxFit.contain,
                    color: achieved
                        ? null
                        : mutedColor.withValues(alpha: isDark ? 0.56 : 0.48),
                    colorBlendMode: achieved ? null : BlendMode.srcIn,
                  )
                : FittedBox(
                    fit: BoxFit.contain,
                    child: icon != null
                        ? Icon(
                            icon,
                            size: size * 0.24,
                            color: achieved
                                ? const Color(0xFF6B3912)
                                : mutedColor,
                          )
                        : Text(
                            customLabel ?? '$target',
                            maxLines: 1,
                            style: bodyStyle.copyWith(
                              fontSize: size * 0.22,
                              height: 1.0,
                              fontWeight: FontWeight.w800,
                              color: achieved
                                  ? const Color(0xFF6B3912)
                                  : mutedColor,
                            ),
                          ),
                  ),
          ),
        ),
      ),
    );
  }

  /// Membangun ikon hati-tangan di meja tengah permata Pendukung Qurafy agar
  /// kontras, proporsional, dan tetap terbaca jelas dari ukuran 48 hingga 168 px.
  Widget _buildSupporterGemCenter({
    required TextStyle bodyStyle,
    required Color mutedColor,
  }) {
    final centerBox = size * 0.42;

    return SizedBox(
      width: centerBox,
      height: centerBox,
      child: FittedBox(
        fit: BoxFit.contain,
        child: icon != null
            ? Icon(
                icon,
                size: size * 0.36,
                color: achieved ? const Color(0xFFFFFDF7) : mutedColor,
                shadows: achieved
                    ? [
                        Shadow(
                          color: const Color(0xFF4A1D03)
                              .withValues(alpha: 0.65),
                          offset: const Offset(0.0, 1.0),
                          blurRadius: 2.4,
                        ),
                      ]
                    : null,
              )
            : Text(
                customLabel ?? '$target',
                maxLines: 1,
                style: bodyStyle.copyWith(
                  fontSize: size * 0.28,
                  height: 1.0,
                  fontWeight: FontWeight.w700,
                  color: achieved ? const Color(0xFFFFFDF7) : mutedColor,
                ),
              ),
      ),
    );
  }

  /// Membangun ikon mahkota di pusat koin emas Anggota Pro (`sovereign`) agar
  /// proporsional di dalam bingkai untaian laurel pada ukuran penuh (>= 34 px)
  /// dan tetap besar serta terbaca tajam pada ukuran ringkas (16–30 px).
  Widget _buildSovereignCenter({
    required TextStyle bodyStyle,
    required Color mutedColor,
    required bool isDark,
  }) {
    final detailed = size >= _kSovereignDetailedMinSize;
    final centerBox = detailed ? size * 0.345 : size * 0.44;
    final iconColor = achieved
        ? const Color(0xFFFFFDF7)
        : (isDark ? mutedColor.withValues(alpha: 0.90) : mutedColor);

    return Transform.translate(
      offset: Offset(0.0, detailed ? -size * 0.008 : 0.0),
      child: SizedBox(
        width: centerBox,
        height: centerBox,
        child: FittedBox(
          fit: BoxFit.contain,
          child: icon != null
              ? Icon(
                  icon,
                  size: detailed ? size * 0.34 : size * 0.44,
                  color: iconColor,
                  shadows: achieved
                      ? [
                          Shadow(
                            color: const Color(0xFF4A1D03)
                                .withValues(alpha: 0.78),
                            offset: Offset(0.0, detailed ? 1.0 : 0.6),
                            blurRadius: detailed ? 2.2 : 1.1,
                          ),
                          if (detailed)
                            Shadow(
                              color: const Color(0xFF78350F)
                                  .withValues(alpha: 0.45),
                              offset: const Offset(0.0, 0.3),
                              blurRadius: 0.8,
                            ),
                        ]
                      : null,
                )
              : Text(
                  customLabel ?? '$target',
                  maxLines: 1,
                  style: bodyStyle.copyWith(
                    fontSize: size * 0.28,
                    height: 1.0,
                    fontWeight: FontWeight.w700,
                    color: iconColor,
                  ),
                ),
        ),
      ),
    );
  }

  /// Membangun label angka keluarga Streak (level 1–7) agar proporsional,
  /// kontras, dan tetap tajam di 48–168 px pada tema terang maupun gelap.
  Widget _buildStreakLabel({
    required TextStyle bodyStyle,
    required Color mutedColor,
    required int level,
    required bool isDark,
  }) {
    final offsetY = switch (level) {
      1 => -size * (1.2 / 52.0),
      5 => -size * (0.6 / 52.0),
      7 => size * (1.2 / 52.0),
      _ => 0.0,
    };
    final boxWidth = switch (level) {
      6 || 7 => size * 0.44,
      _ => size * 0.48,
    };
    final boxHeight = switch (level) {
      7 => size * 0.27,
      6 => size * 0.30,
      _ => size * 0.34,
    };
    final fontSize = switch (level) {
      7 => size * 0.29,
      6 => size * 0.31,
      4 || 5 => size * 0.32,
      _ => size * 0.33,
    };
    final shadowColor = switch (level) {
      7 => const Color(0xFF4A1D03),
      6 => const Color(0xFF022C22),
      4 || 5 => const Color(0xFF240812),
      2 || 3 => const Color(0xFF061624),
      _ => const Color(0xFF111827),
    };
    final textColor = achieved
        ? const Color(0xFFFFFDF7)
        : (isDark ? mutedColor.withValues(alpha: 0.90) : mutedColor);

    return Transform.translate(
      offset: Offset(0.0, offsetY),
      child: SizedBox(
        width: boxWidth,
        height: boxHeight,
        child: FittedBox(
          fit: BoxFit.contain,
          child: Text(
            customLabel ?? '$target',
            maxLines: 1,
            style: bodyStyle.copyWith(
              fontSize: fontSize,
              height: 1.0,
              fontWeight: level >= 6 ? FontWeight.w800 : FontWeight.w700,
              letterSpacing: level == 7 ? -0.4 : -0.5,
              color: textColor,
              shadows: achieved
                  ? [
                      Shadow(
                        color: shadowColor.withValues(
                          alpha: level == 7 ? 0.78 : 0.66,
                        ),
                        offset: const Offset(0.0, 1.0),
                        blurRadius: level >= 6 ? 2.1 : 1.7,
                      ),
                      if (level == 7)
                        Shadow(
                          color: const Color(0xFF78350F)
                              .withValues(alpha: 0.44),
                          offset: const Offset(0.0, 0.3),
                          blurRadius: 0.8,
                        ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  LinearGradient _fill(Color top, Color bottom) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [top, bottom],
  );
}

typedef QfTrophyBadge = TrophyBadge;

/// Lencana trofi tiga mahkota berjajar untuk tingkat pencapaian tertinggi.
class TripleCrownBadge extends StatelessWidget {
  final int target;
  final TrophyTier tier;
  final bool achieved;
  final double size;

  const TripleCrownBadge({
    super.key,
    required this.target,
    this.tier = TrophyTier.legendary,
    this.achieved = false,
    this.size = 64.0,
  });

  @override
  Widget build(BuildContext context) {
    const sideScale = 0.70;
    const centerScale = 0.92;
    final sideOffset = size * 0.34;

    return SizedBox(
      width: size * 1.28,
      // Tinggi mengikuti rasio lencana 52:60 supaya mahkota tidak terpotong
      // dan angka tetap di tengah.
      height: size * 60 / 52,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(-sideOffset, size * 0.05),
            child: Transform.rotate(
              angle: -0.22,
              child: Transform.scale(
                scale: sideScale,
                child: TrophyBadge(
                  target: target,
                  tier: tier,
                  achieved: achieved,
                  size: size,
                  shape: TrophyShape.crown,
                  showLabel: false,
                  ornamented: true,
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(sideOffset, size * 0.05),
            child: Transform.rotate(
              angle: 0.22,
              child: Transform.scale(
                scale: sideScale,
                child: TrophyBadge(
                  target: target,
                  tier: tier,
                  achieved: achieved,
                  size: size,
                  shape: TrophyShape.crown,
                  showLabel: false,
                  ornamented: true,
                ),
              ),
            ),
          ),
          Transform.scale(
            scale: centerScale,
            child: TrophyBadge(
              target: target,
              tier: tier,
              achieved: achieved,
              size: size,
              shape: TrophyShape.crown,
              showLabel: true,
              ornamented: true,
            ),
          ),
        ],
      ),
    );
  }
}

typedef QfTripleCrownBadge = TripleCrownBadge;

class _TrophyBadgePainter extends CustomPainter {
  final TrophyShape shape;
  final TrophyTier tier;
  final bool achieved;
  final bool isDark;
  final Color mutedColor;
  final Gradient base;
  final Gradient rim;
  final Color line;
  final Color inset;
  final Gradient gloss;
  final Gradient shade;
  final Color shadow;
  final bool ornamented;
  final bool showLabel;
  final int? crownCount;
  final int? juzLevel;
  final int? activityLevel;
  final int? streakLevel;

  const _TrophyBadgePainter({
    required this.shape,
    required this.tier,
    required this.achieved,
    required this.isDark,
    required this.mutedColor,
    required this.base,
    required this.rim,
    required this.line,
    required this.inset,
    required this.gloss,
    required this.shade,
    required this.shadow,
    this.ornamented = false,
    this.showLabel = true,
    this.crownCount,
    this.juzLevel,
    this.activityLevel,
    this.streakLevel,
  });

  static const LinearGradient _crownGoldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFF6D8),
      Color(0xFFF7C852),
      Color(0xFFD97706),
      Color(0xFF8C4702),
    ],
    stops: [0.0, 0.30, 0.70, 1.0],
  );

  static const Rect _bounds = Rect.fromLTWH(0.0, 0.0, 52.0, 60.0);
  static const Rect _glossBounds = Rect.fromLTWH(0.0, 0.0, 52.0, 36.0);
  static const Rect _shadeBounds = Rect.fromLTWH(0.0, 24.0, 52.0, 36.0);
  static const Rect _insetBounds = Rect.fromLTWH(0.0, 5.0, 52.0, 13.0);

  Path get _outline => switch (shape) {
    TrophyShape.shield => _shield,
    TrophyShape.octagon => _octagon,
    TrophyShape.rosette => _rosette,
    TrophyShape.crown => _crown,
    TrophyShape.star => _star,
    TrophyShape.crescent => _crescent,
    TrophyShape.dome => _dome,
    TrophyShape.mihrab => _mihrab,
    TrophyShape.lantern => _lantern,
    TrophyShape.shamsa => _shamsa,
    TrophyShape.gate => _gate,
    TrophyShape.gem => _gem,
    TrophyShape.celestial => _celestial,
    TrophyShape.ketupat => _ketupat,
    TrophyShape.ketupatKhatam => _ketupat,
    TrophyShape.sovereign => _sovereign,
    TrophyShape.khatamCrown => _khatamCushion,
    TrophyShape.juz => _juzBookmark,
    TrophyShape.pioneerMedallion => _pioneerCrest,
    TrophyShape.dawnHorizon => _dawnBody,
    TrophyShape.nightLantern => _nightLanternBody,
    TrophyShape.supporterGem => _supporterGemOuter,
    TrophyShape.activity => _activityCardRounded,
    TrophyShape.streakRadiant => _streakRadiantStar,
    TrophyShape.tripleCrown => _crown,
  };

  static final Path _shield = Path()
    ..moveTo(26.0, 3.0)
    ..cubicTo(21.0, 7.8, 12.5, 10.2, 6.0, 11.2)
    ..lineTo(6.0, 27.5)
    ..cubicTo(6.0, 41.5, 16.5, 51.0, 26.0, 57.5)
    ..cubicTo(35.5, 51.0, 46.0, 41.5, 46.0, 27.5)
    ..lineTo(46.0, 11.2)
    ..cubicTo(39.5, 10.2, 31.0, 7.8, 26.0, 3.0)
    ..close();

  static final Path _octagon = _buildOctagon();
  static final Path _octagonEchoOuter = _scaledOutline(_octagon, 0.86);
  static final Path _octagonEchoInner = _scaledOutline(_octagon, 0.77);
  static final Path _streakRadiantStar = _buildStreakRadiantStar();
  static final Path _streakRadiantFlameOuter = _buildStreakRadiantFlameOuter();
  static final Path _streakRadiantFlameInner = _buildStreakRadiantFlameInner();
  static final Path _streakRadiantSilhouette = _buildStreakRadiantSilhouette();
  static final Path _star = _buildStar();
  static final Path _starEcho = _buildStarEcho();
  static final Path _crown = _buildCrown();
  static final Path _crescent = _buildCrescent();
  static final Path _dome = _buildDome();
  static final Path _mihrab = _buildMihrab();
  static final Path _lantern = _buildLantern();
  static final Path _shamsa = _buildShamsa();
  static final Path _gate = _buildGate();
  static final Path _gem = _buildGem();
  static final Path _celestial = _buildCelestial();
  static final Path _ketupat = _buildKetupat();
  static final Path _sovereign = _buildSovereign();
  static final Path _rosette = _buildRosette();
  static final Path _khatamCushion = _buildKhatamCushion();
  static final Path _khatamRosette = _buildKhatamRosette();
  static final Path _khatamOctagram = _buildKhatamOctagram();
  static final Path _khatamFlutedCoin = _buildKhatamFlutedCoin();
  static final Path _khatamInnerDisc = Path()
    ..addOval(Rect.fromCircle(center: const Offset(26.0, 29.5), radius: 18.8));
  static final Path _khatamSunburst16 = _buildKhatamSunburst(16, 23.0, 19.3);
  static final Path _khatamSunburst20 = _buildKhatamSunburst(20, 23.4, 19.6);
  static final Path _khatamLeftWing = _buildKhatamWing(side: -1.0);
  static final Path _khatamRightWing = _buildKhatamWing(side: 1.0);
  static final Path _khatamLeftRibbon = _buildKhatamRibbonTail(side: -1.0);
  static final Path _khatamRightRibbon = _buildKhatamRibbonTail(side: 1.0);
  static final Path _khatamCrescent = _buildKhatamCrescent();
  static final Path _khatamTopStar = _buildKetupatStar(
    const Offset(26.0, 5.2),
    2.45,
    0.9,
  );
  static final Path _juzBookmark = _buildJuzBookmark();
  static final Path _juzScallopedBookmark = _buildJuzScallopedBookmark();
  static final Path _juzArchPlaque = _buildJuzArchPlaque();
  static final Path _juzQuatrefoil = _buildJuzQuatrefoil();
  static final Path _juzRubElHizb = _buildJuzRubElHizb(
    center: const Offset(26.0, 30.0),
    baseR: 19.6,
    amp: 2.25,
  );
  static final Path _juzShamsa = _buildJuzShamsa();
  static final Path _juzGrandFrame = _buildJuzRubElHizb(
    center: const Offset(26.0, 29.0),
    baseR: 21.1,
    amp: 2.25,
  );
  static final Path _juzGrandInnerDisc = Path()
    ..addOval(Rect.fromCircle(center: const Offset(26.0, 29.0), radius: 17.5));
  static final Path _juzPairRibbonLeft = _buildJuzPairRibbon(side: -1.0);
  static final Path _juzPairRibbonRight = _buildJuzPairRibbon(side: 1.0);
  static final Path _juzCenterRibbon = _buildJuzCenterRibbon();
  static final Path _activityCardRounded = _buildActivityCardRounded();
  static final Path _activityCardChamfered = _buildActivityCardChamfered();
  static final Path _activityFolioArched = _buildActivityFolioArched();
  static final Path _activityPlaqueNotched = _buildActivityPlaqueNotched();
  static final Path _activityLedgerSpiral = _buildActivityLedgerSpiral();
  static final Path _activityFolioScalloped = _buildActivityFolioScalloped();
  static final Path _activityGrandTablet = _buildActivityGrandTablet();
  static final Path _activitySteppedLedger = _buildActivitySteppedLedger();
  static final Path _activityPeakBookplate = _buildActivityPeakBookplate();
  static final Path _activityRibbonLeft = _buildActivityRibbon(side: -1.0);
  static final Path _activityRibbonRight = _buildActivityRibbon(side: 1.0);
  static final Path _activityWingLeft = _buildActivityPageWing(side: -1.0);
  static final Path _activityWingRight = _buildActivityPageWing(side: 1.0);
  static final Path _pioneerCrest = _buildPioneerCrest();
  static final Path _pioneerLeftTab = _buildPioneerRibbonTab(side: -1.0);
  static final Path _pioneerRightTab = _buildPioneerRibbonTab(side: 1.0);
  static final Path _pioneerTopStar = _buildKetupatStar(
    const Offset(26.0, 6.2),
    2.65,
    1.0,
  );
  static final Path _dawnBody = _buildDawnBody();
  static final Path _dawnSkyWindow = _buildDawnSkyWindow();
  static final Path _dawnCloudBase = _buildDawnCloudBase();
  static final Path _dawnCrescent = _buildDawnCrescent();
  static final Path _dawnMorningStar = _buildKetupatStar(
    const Offset(21.6, 13.8),
    1.55,
    0.58,
  );
  static final Path _dawnTopFinial = _buildKetupatStar(
    const Offset(26.0, 4.4),
    2.05,
    0.78,
  );
  static final Path _nightLanternBody = _buildNightLanternBody();
  static final Path _nightLanternDome = _buildNightLanternDome();
  static final Path _nightLanternGlass = _buildNightLanternGlass();
  static final Path _nightLanternBase = _buildNightLanternBase();
  static final Path _nightLanternFlame = _buildNightLanternFlame();
  static final Path _nightMoon = _buildNightMoon();
  static final Path _nightStarLeft = _buildKetupatStar(
    const Offset(8.6, 14.2),
    2.45,
    0.85,
  );
  static final Path _nightStarRight = _buildKetupatStar(
    const Offset(43.8, 34.4),
    1.85,
    0.66,
  );
  static final List<Offset> _supporterGemOuterVertices =
      _buildSupporterGemVertices(
        left: 5.5,
        right: 46.5,
        top: 4.5,
        bottom: 55.5,
        chamfer: 11.5,
      );
  static final List<Offset> _supporterGemGirdleVertices =
      _buildSupporterGemVertices(
        left: 8.1,
        right: 43.9,
        top: 7.1,
        bottom: 52.9,
        chamfer: 10.4,
      );
  static final List<Offset> _supporterGemTableVertices =
      _buildSupporterGemVertices(
        left: 13.1,
        right: 38.9,
        top: 12.1,
        bottom: 47.9,
        chamfer: 7.6,
      );
  static final Path _supporterGemOuter = _polygonPath(
    _supporterGemOuterVertices,
  );
  static final Path _supporterGemGirdle = _polygonPath(
    _supporterGemGirdleVertices,
  );
  static final Path _supporterGemTable = _polygonPath(
    _supporterGemTableVertices,
  );
  static final Path _supporterGemTableEcho = _scaledOutline(
    _supporterGemTable,
    0.86,
  );

  static final Path _crownBaseBand = Path()
    ..moveTo(10.0, 45.0)
    ..cubicTo(18.0, 48.0, 34.0, 48.0, 42.0, 45.0)
    ..lineTo(42.0, 50.0)
    ..cubicTo(34.0, 53.5, 18.0, 53.5, 10.0, 50.0)
    ..close();

  static Path _buildCrown() {
    return Path()
      ..moveTo(10.0, 49.5)
      ..cubicTo(18.0, 53.5, 34.0, 53.5, 42.0, 49.5)
      ..cubicTo(43.0, 48.0, 43.0, 46.0, 42.0, 44.5)
      ..cubicTo(40.0, 36.0, 41.5, 25.0, 47.0, 18.0)
      ..arcToPoint(
        const Offset(44.0, 16.5),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(42.5, 20.0, 40.5, 23.5, 38.5, 23.5)
      ..cubicTo(37.5, 23.5, 36.5, 19.5, 37.0, 15.5)
      ..arcToPoint(
        const Offset(33.5, 14.5),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(32.5, 18.0, 31.0, 21.0, 29.0, 21.0)
      ..cubicTo(27.8, 21.0, 27.2, 16.5, 27.5, 11.5)
      ..arcToPoint(
        const Offset(24.5, 11.5),
        radius: const Radius.circular(3.2),
        clockwise: false,
      )
      ..cubicTo(24.8, 16.5, 24.2, 21.0, 23.0, 21.0)
      ..cubicTo(21.0, 21.0, 19.5, 18.0, 18.5, 14.5)
      ..arcToPoint(
        const Offset(15.0, 15.5),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(15.5, 19.5, 14.5, 23.5, 13.5, 23.5)
      ..cubicTo(11.5, 23.5, 9.5, 20.0, 8.0, 16.5)
      ..arcToPoint(
        const Offset(5.0, 18.0),
        radius: const Radius.circular(2.5),
        clockwise: false,
      )
      ..cubicTo(10.5, 25.0, 12.0, 36.0, 10.0, 44.5)
      ..cubicTo(9.0, 46.0, 9.0, 48.0, 10.0, 49.5)
      ..close();
  }

  static Path _buildCrescent() {
    return Path()
      ..moveTo(26.0, 4.0)
      ..cubicTo(18.0, 7.5, 8.0, 14.0, 6.0, 28.0)
      ..cubicTo(5.0, 38.0, 12.0, 48.0, 26.0, 56.5)
      ..cubicTo(40.0, 48.0, 47.0, 38.0, 46.0, 28.0)
      ..cubicTo(44.0, 14.0, 34.0, 7.5, 26.0, 4.0)
      ..close();
  }

  static Path _buildDome() {
    return Path()
      ..moveTo(26.0, 3.0)
      ..lineTo(27.0, 7.0)
      ..cubicTo(29.0, 12.0, 37.0, 16.0, 43.0, 23.0)
      ..cubicTo(47.5, 28.0, 47.0, 36.0, 43.0, 42.0)
      ..lineTo(43.0, 52.0)
      ..cubicTo(35.0, 56.0, 17.0, 56.0, 9.0, 52.0)
      ..lineTo(9.0, 42.0)
      ..cubicTo(5.0, 36.0, 4.5, 28.0, 9.0, 23.0)
      ..cubicTo(15.0, 16.0, 23.0, 12.0, 25.0, 7.0)
      ..lineTo(26.0, 3.0)
      ..close();
  }

  static Path _buildMihrab() {
    return Path()
      ..moveTo(26.0, 3.0)
      ..cubicTo(20.0, 8.0, 12.0, 13.0, 8.0, 21.0)
      ..lineTo(6.0, 21.0)
      ..lineTo(6.0, 24.0)
      ..lineTo(8.0, 24.0)
      ..lineTo(8.0, 49.0)
      ..lineTo(5.0, 49.0)
      ..lineTo(5.0, 55.0)
      ..cubicTo(16.0, 57.5, 36.0, 57.5, 47.0, 55.0)
      ..lineTo(47.0, 49.0)
      ..lineTo(44.0, 49.0)
      ..lineTo(44.0, 24.0)
      ..lineTo(46.0, 24.0)
      ..lineTo(46.0, 21.0)
      ..lineTo(44.0, 21.0)
      ..cubicTo(40.0, 13.0, 32.0, 8.0, 26.0, 3.0)
      ..close();
  }

  static Path _buildLantern() {
    return Path()
      ..moveTo(26.0, 3.0)
      ..lineTo(28.0, 6.0)
      ..lineTo(25.0, 6.0)
      ..cubicTo(29.0, 10.0, 38.0, 14.0, 43.0, 18.0)
      ..lineTo(41.0, 20.0)
      ..lineTo(47.0, 33.0)
      ..lineTo(39.0, 46.0)
      ..lineTo(42.0, 48.0)
      ..lineTo(42.0, 54.0)
      ..cubicTo(35.0, 56.5, 17.0, 56.5, 10.0, 54.0)
      ..lineTo(10.0, 48.0)
      ..lineTo(13.0, 46.0)
      ..lineTo(5.0, 33.0)
      ..lineTo(11.0, 20.0)
      ..lineTo(9.0, 18.0)
      ..cubicTo(14.0, 14.0, 23.0, 10.0, 26.0, 6.0)
      ..close();
  }

  static Path _buildShamsa() {
    final path = Path();
    const center = Offset(26.0, 30.0);
    const outerR = 25.5;
    const innerR = 19.5;
    const points = 24;
    for (var i = 0; i < points; i++) {
      final angle = -math.pi / 2 + i * math.pi / 12;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * 1.05 * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildGate() {
    return Path()
      ..moveTo(26.0, 4.0)
      ..cubicTo(20.0, 7.5, 16.0, 12.0, 13.0, 18.0)
      ..lineTo(13.0, 11.0)
      ..cubicTo(10.0, 7.0, 8.0, 7.0, 6.0, 11.0)
      ..lineTo(6.0, 53.0)
      ..lineTo(4.0, 55.0)
      ..lineTo(48.0, 55.0)
      ..lineTo(46.0, 53.0)
      ..lineTo(46.0, 11.0)
      ..cubicTo(44.0, 7.0, 42.0, 7.0, 39.0, 11.0)
      ..lineTo(39.0, 18.0)
      ..cubicTo(36.0, 12.0, 32.0, 7.5, 26.0, 4.0)
      ..close();
  }

  static Path _buildGem() {
    return Path()
      ..moveTo(18.0, 5.0)
      ..lineTo(34.0, 5.0)
      ..lineTo(47.0, 17.0)
      ..lineTo(47.0, 43.0)
      ..lineTo(34.0, 55.0)
      ..lineTo(18.0, 55.0)
      ..lineTo(5.0, 43.0)
      ..lineTo(5.0, 17.0)
      ..close();
  }

  static final Path _ketupatBody = _buildKetupatBody();
  static final Path _ketupatLeftLoop = _buildKetupatLeftLoop();
  static final Path _ketupatRightLoop = _buildKetupatRightLoop();
  static final Path _ketupatLeftTail = _buildKetupatLeftTail();
  static final Path _ketupatRightTail = _buildKetupatRightTail();
  static final Path _ketupatCrescent = _buildKetupatCrescent();
  static final Path _ketupatStar = _buildKetupatStar(
    const Offset(28.6, 28.0),
    2.25,
    0.82,
  );
  static final Path _ketupatTopFinial = _buildKetupatStar(
    const Offset(26.0, 5.4),
    2.55,
    0.92,
  );

  /// Siluet gabungan ketupat chubby, pita daun atas, dan dua ekor pita bawah
  /// untuk bayangan utuh dan outline bentuk.
  static Path _buildKetupat() {
    return Path()
      ..addPath(_ketupatLeftLoop, Offset.zero)
      ..addPath(_ketupatRightLoop, Offset.zero)
      ..addPath(_ketupatLeftTail, Offset.zero)
      ..addPath(_ketupatRightTail, Offset.zero)
      ..addPath(_ketupatBody, Offset.zero);
  }

  /// Badan ketupat membulat dan sedikit chubby berpusat di `(26, 30)` agar
  /// ramah, proporsional, dan tetap terbaca jelas di ukuran 48-64 px.
  static Path _buildKetupatBody() {
    return Path()
      ..moveTo(26.0, 13.2)
      ..cubicTo(30.4, 13.2, 44.6, 25.8, 44.6, 30.0)
      ..cubicTo(44.6, 34.2, 30.4, 46.8, 26.0, 46.8)
      ..cubicTo(21.6, 46.8, 7.4, 34.2, 7.4, 30.0)
      ..cubicTo(7.4, 25.8, 21.6, 13.2, 26.0, 13.2)
      ..close();
  }

  /// Pita daun janur kiri di puncak ketupat yang melengkung manis seperti
  /// simpul pita perayaan.
  static Path _buildKetupatLeftLoop() {
    return Path()
      ..moveTo(25.0, 14.6)
      ..cubicTo(19.8, 13.8, 15.6, 9.5, 17.0, 5.4)
      ..cubicTo(18.3, 2.4, 23.0, 5.0, 25.3, 12.6)
      ..close();
  }

  /// Pita daun janur kanan di puncak ketupat, simetris dengan sisi kiri.
  static Path _buildKetupatRightLoop() {
    return Path()
      ..moveTo(27.0, 14.6)
      ..cubicTo(32.2, 13.8, 36.4, 9.5, 35.0, 5.4)
      ..cubicTo(33.7, 2.4, 29.0, 5.0, 26.7, 12.6)
      ..close();
  }

  /// Ekor pita janur kiri di bawah ketupat dengan potongan ujung diagonal rapi.
  static Path _buildKetupatLeftTail() {
    return Path()
      ..moveTo(24.6, 45.2)
      ..cubicTo(22.6, 49.4, 20.6, 52.8, 18.8, 55.6)
      ..lineTo(22.0, 56.4)
      ..cubicTo(23.8, 53.0, 25.4, 49.6, 26.4, 45.6)
      ..close();
  }

  /// Ekor pita janur kanan di bawah ketupat, simetris dengan sisi kiri.
  static Path _buildKetupatRightTail() {
    return Path()
      ..moveTo(27.4, 45.2)
      ..cubicTo(29.4, 49.4, 31.4, 52.8, 33.2, 55.6)
      ..lineTo(30.0, 56.4)
      ..cubicTo(28.2, 53.0, 26.6, 49.6, 25.6, 45.6)
      ..close();
  }

  /// Bulan sabit (hilal) miring halus untuk ornamen pusat lencana Khatam Ramadan.
  static Path _buildKetupatCrescent() {
    final outer = Path()
      ..addOval(Rect.fromCircle(center: const Offset(25.2, 30.2), radius: 4.5));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: const Offset(27.2, 29.0), radius: 3.7));
    return Path.combine(PathOperation.difference, outer, inner);
  }

  /// Bintang empat sudut ramping untuk pasangan bulan sabit dan mahkota puncak.
  static Path _buildKetupatStar(Offset center, double outerR, double innerR) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  static Path _buildCelestial() {
    final path = Path();
    const center = Offset(26.0, 31.0);
    const outerR = 26.0;
    const innerR = 20.8;
    const points = 32;
    for (var i = 0; i < points; i++) {
      final angle = -math.pi / 2 + i * math.pi / 16;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildSovereign() {
    final path = Path();
    const steps = 200;
    for (var i = 0; i <= steps; i++) {
      final angle = i * 2.0 * math.pi / steps;
      final radius = 23.2 + 1.3 * math.cos(20.0 * angle);
      final x = 26.0 + radius * math.cos(angle);
      final y = 30.0 + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  static Path _buildRosette() {
    final path = Path();
    for (var i = 0; i <= 96; i++) {
      final angle = i * math.pi / 48;
      final radius = 22.5 + 3.0 * math.cos(8 * angle);
      final x = 26.0 + radius * math.cos(angle);
      final y = 30.0 + radius * 1.05 * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildOctagon() {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = math.pi / 8 + i * math.pi / 4;
      final x = 26.0 + 26.0 * math.cos(angle);
      final y = 30.0 + 26.0 * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildStar() {
    final path = Path();
    const center = Offset(26.0, 30.0);
    const outerR = 25.0;
    const innerR = 17.5;
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _buildStarEcho() {
    final path = Path();
    const center = Offset(26.0, 30.0);
    const outerR = 20.5;
    const innerR = 14.5;
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  static Path _scaledOutline(Path outline, double factor) => outline.transform(
    (Matrix4.identity()
          ..translateByDouble(26.0, 30.0, 0.0, 1.0)
          ..scaleByDouble(factor, factor, 1.0, 1.0)
          ..translateByDouble(-26.0, -30.0, 0.0, 1.0))
        .storage,
  );

  static Path _echoOf(Path outline) => _scaledOutline(outline, 0.84);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 52.0);

    if (shape == TrophyShape.ketupat || shape == TrophyShape.ketupatKhatam) {
      _paintKetupatBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.khatamCrown) {
      _paintKhatamCrownBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.juz) {
      _paintJuzBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.activity) {
      _paintActivityBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.pioneerMedallion) {
      _paintPioneerMedallionBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.dawnHorizon) {
      _paintDawnHorizonBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.nightLantern) {
      _paintNightLanternBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.supporterGem) {
      _paintSupporterGemBadge(canvas);
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.sovereign) {
      _paintSovereignBadge(
        canvas,
        detailed: size.width >= _kSovereignDetailedMinSize,
      );
      canvas.restore();
      return;
    }

    if (shape == TrophyShape.streakRadiant) {
      _paintStreakRadiantBadge(canvas);
      canvas.restore();
      return;
    }

    if (streakLevel != null &&
        (shape == TrophyShape.shield ||
            shape == TrophyShape.octagon ||
            shape == TrophyShape.rosette ||
            shape == TrophyShape.star)) {
      _paintStreakPolishedBadge(canvas);
      canvas.restore();
      return;
    }

    final outline = _outline;
    final isGoldActive =
        achieved &&
        (tier == TrophyTier.legendary ||
            shape == TrophyShape.crown ||
            shape == TrophyShape.tripleCrown);

    if (isGoldActive) {
      canvas.drawCircle(
        const Offset(26.0, 31.0),
        27.0,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  const Color(0xFFFDE68A).withValues(alpha: 0.55),
                  const Color(0xFFF59E0B).withValues(alpha: 0.22),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ).createShader(
                Rect.fromCircle(center: const Offset(26.0, 31.0), radius: 27.0),
              ),
      );
    }

    canvas.drawShadow(outline, shadow, 2.8, true);

    final fillShader = isGoldActive
        ? _crownGoldGradient.createShader(_bounds)
        : base.createShader(_bounds);
    canvas.drawPath(outline, Paint()..shader = fillShader);

    canvas.save();
    canvas.clipPath(outline);
    canvas.drawRect(
      _glossBounds,
      Paint()..shader = gloss.createShader(_glossBounds),
    );
    canvas.drawRect(
      _shadeBounds,
      Paint()..shader = shade.createShader(_shadeBounds),
    );
    canvas.drawRect(
      _insetBounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [inset, Colors.transparent],
        ).createShader(_insetBounds),
    );

    if (isGoldActive) {
      canvas.drawRect(
        _bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.5, -1.5),
            end: Alignment(1.5, 1.5),
            colors: [
              Colors.transparent,
              Color(0x80FFFFFF),
              Color(0x18FFFFFF),
              Colors.transparent,
            ],
            stops: [0.20, 0.42, 0.54, 0.74],
          ).createShader(_bounds),
      );
    }
    canvas.restore();

    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin =
            (shape == TrophyShape.star ||
                shape == TrophyShape.shamsa ||
                shape == TrophyShape.gem ||
                shape == TrophyShape.ketupat ||
                shape == TrophyShape.celestial)
            ? StrokeJoin.miter
            : StrokeJoin.round
        ..strokeMiterLimit = 3.0
        ..shader = rim.createShader(_bounds),
    );
    if (shape != TrophyShape.crown &&
        shape != TrophyShape.tripleCrown &&
        shape != TrophyShape.star &&
        shape != TrophyShape.gem &&
        shape != TrophyShape.celestial &&
        shape != TrophyShape.ketupat) {
      canvas.drawPath(
        _echoOf(outline),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = (shape == TrophyShape.shamsa)
              ? StrokeJoin.miter
              : StrokeJoin.round
          ..color = line,
      );
    }

    if (shape == TrophyShape.star) {
      canvas.drawPath(
        _starEcho,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = StrokeJoin.miter
          ..strokeMiterLimit = 2.5
          ..color = line,
      );

      final rayPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..shader = rim.createShader(_bounds);
      const center = Offset(26.0, 30.0);
      for (var i = 0; i < 8; i++) {
        final angle = -math.pi / 2 + i * math.pi / 4;
        final outerX = center.dx + 25.0 * math.cos(angle);
        final outerY = center.dy + 25.0 * math.sin(angle);
        final innerX = center.dx + 20.5 * math.cos(angle);
        final innerY = center.dy + 20.5 * math.sin(angle);
        canvas.drawLine(
          Offset(innerX, innerY),
          Offset(outerX, outerY),
          rayPaint,
        );
      }
    }

    if (shape == TrophyShape.gem) {
      canvas.drawPath(
        _echoOf(outline),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = StrokeJoin.miter
          ..strokeMiterLimit = 2.5
          ..color = line,
      );
      final facetPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = line;
      canvas.drawLine(
        const Offset(5.0, 17.0),
        const Offset(12.0, 21.0),
        facetPaint,
      );
      canvas.drawLine(
        const Offset(47.0, 17.0),
        const Offset(40.0, 21.0),
        facetPaint,
      );
      canvas.drawLine(
        const Offset(47.0, 43.0),
        const Offset(40.0, 39.0),
        facetPaint,
      );
      canvas.drawLine(
        const Offset(5.0, 43.0),
        const Offset(12.0, 39.0),
        facetPaint,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(40.0, 16.0), 2.5);
      }
    }

    if (shape == TrophyShape.celestial) {
      canvas.drawPath(
        _echoOf(outline),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = StrokeJoin.miter
          ..strokeMiterLimit = 2.5
          ..color = line,
      );
      final rayPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..shader = rim.createShader(_bounds);
      const center = Offset(26.0, 31.0);
      for (var i = 0; i < 16; i++) {
        final angle = -math.pi / 2 + i * math.pi / 8;
        final outerX = center.dx + 25.5 * math.cos(angle);
        final outerY = center.dy + 25.5 * math.sin(angle);
        final innerX = center.dx + 21.0 * math.cos(angle);
        final innerY = center.dy + 21.0 * math.sin(angle);
        canvas.drawLine(
          Offset(innerX, innerY),
          Offset(outerX, outerY),
          rayPaint,
        );
      }
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 8.5), 3.2);
        _drawSparkle(canvas, const Offset(43.0, 21.0), 2.4);
        _drawSparkle(canvas, const Offset(9.0, 21.0), 2.4);
      }
    }

    if (shape == TrophyShape.shamsa) {
      final rayPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..shader = rim.createShader(_bounds);
      const center = Offset(26.0, 30.0);
      for (var i = 0; i < 12; i++) {
        final angle = -math.pi / 2 + i * math.pi / 6;
        final outerX = center.dx + 25.0 * math.cos(angle);
        final outerY = center.dy + 25.0 * 1.05 * math.sin(angle);
        final innerX = center.dx + 20.5 * math.cos(angle);
        final innerY = center.dy + 20.5 * 1.05 * math.sin(angle);
        canvas.drawLine(
          Offset(innerX, innerY),
          Offset(outerX, outerY),
          rayPaint,
        );
      }
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 7.5), 2.5);
      }
    }

    if (shape == TrophyShape.dome) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..shader = rim.createShader(_bounds);

      canvas.drawPath(
        Path()
          ..moveTo(10.0, 43.0)
          ..cubicTo(18.0, 46.0, 34.0, 46.0, 42.0, 43.0),
        arcPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(18.0, 16.0)
          ..cubicTo(20.0, 24.0, 20.0, 34.0, 18.0, 43.0),
        arcPaint..strokeWidth = 0.6,
      );
      canvas.drawPath(
        Path()
          ..moveTo(34.0, 16.0)
          ..cubicTo(32.0, 24.0, 32.0, 34.0, 34.0, 43.0),
        arcPaint..strokeWidth = 0.6,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 4.0), 3.0);
      }
    }

    if (shape == TrophyShape.lantern) {
      final lanternPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..shader = rim.createShader(_bounds);

      canvas.drawLine(
        const Offset(18.0, 20.0),
        const Offset(16.0, 46.0),
        lanternPaint,
      );
      canvas.drawLine(
        const Offset(34.0, 20.0),
        const Offset(36.0, 46.0),
        lanternPaint,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 14.0), 2.8);
      }
    }

    if (shape == TrophyShape.mihrab) {
      final mihrabPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..shader = rim.createShader(_bounds);

      canvas.drawLine(
        const Offset(10.0, 24.0),
        const Offset(10.0, 49.0),
        mihrabPaint,
      );
      canvas.drawLine(
        const Offset(42.0, 24.0),
        const Offset(42.0, 49.0),
        mihrabPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(12.0, 24.0)
          ..cubicTo(16.0, 12.0, 36.0, 12.0, 40.0, 24.0),
        mihrabPaint..strokeWidth = 0.65,
      );
      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 6.0), 2.8);
      }
    }

    if (shape == TrophyShape.rosette && achieved) {
      _drawSparkle(canvas, const Offset(26.0, 7.5), 2.6);
    }

    if (shape == TrophyShape.octagon && achieved) {
      _drawSparkle(canvas, const Offset(26.0, 6.5), 2.2);
    }

    if (shape == TrophyShape.crown) {
      if (ornamented) {
        final filigreeShaderPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85
          ..strokeCap = StrokeCap.round
          ..shader = rim.createShader(_bounds);

        final filigreeHighlightPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.45
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.55);

        void drawFlutedLine(Path p) {
          canvas.drawPath(p, filigreeShaderPaint);
          canvas.drawPath(p, filigreeHighlightPaint);
        }

        drawFlutedLine(
          Path()
            ..moveTo(26.0, 13.0)
            ..lineTo(26.0, showLabel ? 26.5 : 44.0),
        );

        drawFlutedLine(
          Path()
            ..moveTo(18.5, 16.0)
            ..cubicTo(19.0, 22.0, 20.0, 27.0, 20.5, showLabel ? 27.5 : 44.0),
        );
        drawFlutedLine(
          Path()
            ..moveTo(33.5, 16.0)
            ..cubicTo(33.0, 22.0, 32.0, 27.0, 31.5, showLabel ? 27.5 : 44.0),
        );

        drawFlutedLine(
          Path()
            ..moveTo(8.0, 18.0)
            ..cubicTo(9.5, 25.0, 12.0, 35.0, 13.5, 44.0),
        );
        drawFlutedLine(
          Path()
            ..moveTo(44.0, 18.0)
            ..cubicTo(42.5, 25.0, 40.0, 35.0, 38.5, 44.0),
        );

        drawFlutedLine(
          Path()
            ..moveTo(10.0, 24.5)
            ..cubicTo(18.0, 27.5, 34.0, 27.5, 42.0, 24.5),
        );

        if (!showLabel) {
          drawFlutedLine(
            Path()
              ..moveTo(11.0, 35.0)
              ..cubicTo(18.0, 38.5, 34.0, 38.5, 41.0, 35.0),
          );
        }

        drawFlutedLine(
          Path()
            ..moveTo(10.0, 47.0)
            ..cubicTo(18.0, 50.0, 34.0, 50.0, 42.0, 47.0),
        );

        const bandHatchXs = [15.0, 20.5, 31.5, 37.0];
        for (final x in bandHatchXs) {
          drawFlutedLine(
            Path()
              ..moveTo(x, 46.5)
              ..lineTo(x, 49.5),
          );
        }
      }

      canvas.drawPath(
        _crownBaseBand,
        Paint()..shader = rim.createShader(_bounds),
      );
      canvas.drawPath(
        _crownBaseBand,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = line,
      );

      canvas.drawCircle(
        const Offset(26.0, 48.0),
        1.5,
        Paint()..color = const Color(0xFF0C1017),
      );
      canvas.drawCircle(
        const Offset(26.0, 48.0),
        1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..shader = rim.createShader(_bounds),
      );
      canvas.drawCircle(
        const Offset(25.6, 47.6),
        0.4,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );

      if (achieved) {
        _drawSparkle(canvas, const Offset(26.0, 11.5), 3.2);
        _drawSparkle(canvas, const Offset(36.0, 13.5), 2.2);
        _drawSparkle(canvas, const Offset(6.5, 17.5), 1.8);
      }
    }

    canvas.restore();
  }

  /// Medali bantal membulat empuk untuk Khatam ke-1 dan ke-2.
  static Path _buildKhatamCushion() {
    return Path()
      ..moveTo(26.0, 8.2)
      ..cubicTo(36.8, 8.2, 46.2, 16.0, 46.2, 29.5)
      ..cubicTo(46.2, 42.6, 36.8, 50.8, 26.0, 50.8)
      ..cubicTo(15.2, 50.8, 5.8, 42.6, 5.8, 29.5)
      ..cubicTo(5.8, 16.0, 15.2, 8.2, 26.0, 8.2)
      ..close();
  }

  /// Medali bunga 12 kelopak lembut untuk Khatam ke-3, ke-5, dan ke-6.
  static Path _buildKhatamRosette() {
    final path = Path();
    const steps = 120;
    for (var i = 0; i <= steps; i++) {
      final angle = i * 2.0 * math.pi / steps;
      final radius = 19.6 + 1.45 * math.cos(12.0 * angle);
      final x = 26.0 + radius * math.cos(angle);
      final y = 29.5 + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Medali oktagram Islami 8 lekuk membulat untuk Khatam ke-4.
  static Path _buildKhatamOctagram() {
    final path = Path();
    const steps = 112;
    for (var i = 0; i <= steps; i++) {
      final angle = i * 2.0 * math.pi / steps;
      final radius = 19.7 + 1.85 * math.cos(8.0 * angle);
      final x = 26.0 + radius * math.cos(angle);
      final y = 29.5 + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Koin bertepi galur 20 gelombang untuk Khatam ke-9 bermahkota laurel penuh.
  static Path _buildKhatamFlutedCoin() {
    final path = Path();
    const steps = 140;
    for (var i = 0; i <= steps; i++) {
      final angle = i * 2.0 * math.pi / steps;
      final radius = 20.5 + 1.05 * math.cos(20.0 * angle);
      final x = 26.0 + radius * math.cos(angle);
      final y = 29.5 + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Sinar surya membulat di balik medali untuk Khatam ke-7 dan ke-10.
  static Path _buildKhatamSunburst(int rays, double outerR, double innerR) {
    final path = Path();
    final total = rays * 2;
    const center = Offset(26.0, 29.5);
    for (var i = 0; i < total; i++) {
      final angle = -math.pi / 2.0 + i * math.pi / rays;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Sayap emas heraldis di sisi kiri atau kanan medali Khatam ke-8 dan ke-10.
  static Path _buildKhatamWing({required double side}) {
    double px(double dx) => 26.0 + side * dx;
    return Path()
      ..moveTo(px(16.0), 19.8)
      ..cubicTo(px(19.8), 16.0, px(22.6), 15.8, px(23.8), 18.6)
      ..cubicTo(px(24.2), 20.4, px(22.4), 22.4, px(20.8), 23.4)
      ..cubicTo(px(23.4), 23.6, px(24.0), 26.2, px(22.6), 28.0)
      ..cubicTo(px(21.4), 29.4, px(19.8), 29.8, px(19.0), 30.2)
      ..cubicTo(px(21.4), 31.2, px(21.6), 34.0, px(19.8), 35.4)
      ..cubicTo(px(18.0), 36.8, px(15.6), 36.4, px(14.4), 35.2)
      ..close();
  }

  /// Ekor pita perayaan emas di bawah medali Khatam ke-6 dan ke-10.
  static Path _buildKhatamRibbonTail({required double side}) {
    double px(double dx) => 26.0 + side * dx;
    return Path()
      ..moveTo(px(2.4), 46.2)
      ..cubicTo(px(5.4), 50.2, px(7.8), 53.6, px(10.0), 56.6)
      ..lineTo(px(6.4), 56.2)
      ..lineTo(px(4.8), 57.6)
      ..cubicTo(px(3.2), 54.0, px(1.6), 50.4, px(0.4), 46.6)
      ..close();
  }

  /// Bulan sabit mungil di atas mahkota kembar Khatam ke-8.
  static Path _buildKhatamCrescent() {
    final outer = Path()
      ..addOval(Rect.fromCircle(center: const Offset(25.4, 15.6), radius: 3.1));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: const Offset(26.9, 14.8), radius: 2.5));
    return Path.combine(PathOperation.difference, outer, inner);
  }

  /// Mengembalikan bentuk badan anyaman medali untuk tingkat Khatam 1–10.
  Path _khatamBodyPath(int level) => switch (level) {
    1 || 2 => _khatamCushion,
    3 || 5 || 6 => _khatamRosette,
    4 => _khatamOctagram,
    9 => _khatamFlutedCoin,
    _ => _khatamInnerDisc,
  };

  /// Melukis seluruh lencana tangga Khatam 1x–10x bernuansa emas dengan bahasa
  /// visual ketupat: aura hangat, anyaman halus, mahkota membulat sesuai tingkat
  /// khatam, plak label 'Ke-N', dan kilau adaptif tema terang/gelap.
  void _paintKhatamCrownBadge(Canvas canvas) {
    final level = (crownCount ?? 1).clamp(1, 10);
    final bodyPath = _khatamBodyPath(level);

    if (achieved) {
      const auraCenter = Offset(26.0, 29.5);
      final auraRadius = level >= 7 ? 27.5 : 26.0;
      canvas.drawCircle(
        auraCenter,
        auraRadius,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  const Color(0xFFFDE68A).withValues(alpha: 0.56),
                  const Color(0xFFF59E0B).withValues(alpha: 0.22),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ).createShader(
                Rect.fromCircle(center: auraCenter, radius: auraRadius),
              ),
      );
    }

    _paintKhatamOuterRegalia(canvas, level);
    canvas.drawShadow(bodyPath, shadow, 2.8, true);
    _paintKhatamWeaveBody(canvas, bodyPath);
    _paintKhatamRimAndFlourishes(canvas, bodyPath, level);
    _paintKhatamCrowns(canvas, level);
    _paintKhatamPlaque(canvas);
    _paintKhatamFinialAndSparkles(canvas, level);
  }

  /// Melukis ornamen luar di belakang badan medali: sinar surya (7, 10), sayap
  /// emas heraldis (8, 10), dan ekor pita perayaan (6, 10).
  void _paintKhatamOuterRegalia(Canvas canvas, int level) {
    final frontGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF2B2B2B), Color(0xFF1A1A1A)]
                : const [Color(0xFFF4F4F4), Color(0xFFDFDFDF)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF6D8), Color(0xFFF5C445), Color(0xFFB45309)],
          );

    final backGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF222222), Color(0xFF141414)]
                : const [Color(0xFFEAEAEA), Color(0xFFD2D2D2)],
          )
        : const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFFDE68A), Color(0xFFD97706), Color(0xFF92400E)],
          );

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeJoin = StrokeJoin.round
      ..color = !achieved
          ? mutedColor.withValues(alpha: 0.44)
          : const Color(0xFF78350F).withValues(alpha: 0.52);

    if (level == 7 || level == 10) {
      final sunburst = level == 10 ? _khatamSunburst20 : _khatamSunburst16;
      canvas.drawShadow(sunburst, shadow, 2.4, true);
      canvas.drawPath(
        sunburst,
        Paint()..shader = backGrad.createShader(_bounds),
      );
      canvas.drawPath(sunburst, strokePaint);
    }

    if (level == 8 || level == 10) {
      for (final wing in [_khatamLeftWing, _khatamRightWing]) {
        canvas.drawShadow(wing, shadow, 2.0, true);
        canvas.drawPath(
          wing,
          Paint()..shader = frontGrad.createShader(_bounds),
        );
        canvas.drawPath(wing, strokePaint);
      }
      final featherPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..strokeCap = StrokeCap.round
        ..color = achieved
            ? const Color(0xFFFFFBEB).withValues(alpha: 0.58)
            : mutedColor.withValues(alpha: 0.30);
      for (final side in const [-1.0, 1.0]) {
        canvas.drawLine(
          Offset(26.0 + side * 17.5, 22.0),
          Offset(26.0 + side * 22.2, 19.6),
          featherPaint,
        );
        canvas.drawLine(
          Offset(26.0 + side * 18.0, 27.0),
          Offset(26.0 + side * 21.8, 26.2),
          featherPaint,
        );
      }
    }

    if (level == 6 || level == 10) {
      canvas.drawPath(
        _khatamRightRibbon,
        Paint()..shader = backGrad.createShader(_bounds),
      );
      canvas.drawPath(_khatamRightRibbon, strokePaint);
      canvas.drawPath(
        _khatamLeftRibbon,
        Paint()..shader = frontGrad.createShader(_bounds),
      );
      canvas.drawPath(_khatamLeftRibbon, strokePaint);
    }
  }

  /// Melukis badan medali emas dengan pola anyaman belah ketupat lembut,
  /// kilau kubah, bayangan kedalaman, dan sapuan kilap logam diagonal.
  void _paintKhatamWeaveBody(Canvas canvas, Path bodyPath) {
    const cx = 26.0;
    const cy = 29.5;
    const dx = 6.2;
    const dy = 5.6;

    final baseFill = !achieved
        ? (isDark ? const Color(0xFF1E1E1E) : const Color(0xFFEAEAEA))
        : const Color(0xFFD97706);

    final lightTileColors = !achieved
        ? (isDark
              ? const [
                  Color(0xFF252525),
                  Color(0xFF303030),
                  Color(0xFF2B2B2B),
                  Color(0xFF202020),
                ]
              : const [
                  Color(0xFFECECEC),
                  Color(0xFFFAFAFA),
                  Color(0xFFF3F3F3),
                  Color(0xFFE4E4E4),
                ])
        : const [
            Color(0xFFE6A72A),
            Color(0xFFFFF6D1),
            Color(0xFFF7CA4C),
            Color(0xFFCF7E10),
          ];

    final darkTileColors = !achieved
        ? (isDark
              ? const [
                  Color(0xFF181818),
                  Color(0xFF222222),
                  Color(0xFF1E1E1E),
                  Color(0xFF151515),
                ]
              : const [
                  Color(0xFFDDDDDD),
                  Color(0xFFE8E8E8),
                  Color(0xFFE2E2E2),
                  Color(0xFFD2D2D2),
                ])
        : const [
            Color(0xFFB35D08),
            Color(0xFFEBA92B),
            Color(0xFFD7820E),
            Color(0xFF944805),
          ];

    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawPath(bodyPath, Paint()..color = baseFill);

    for (var u = -3; u <= 3; u++) {
      for (var v = -3; v <= 3; v++) {
        final tx = cx + (u - v) * dx;
        final ty = cy + (u + v) * dy;
        final isLight = (u + v).isEven;

        final tile = Path()
          ..moveTo(tx, ty - dy)
          ..lineTo(tx + dx, ty)
          ..lineTo(tx, ty + dy)
          ..lineTo(tx - dx, ty)
          ..close();

        final tileRect = Rect.fromCenter(
          center: Offset(tx, ty),
          width: dx * 2.0,
          height: dy * 2.0,
        );

        final tileGradient = LinearGradient(
          begin: isLight ? Alignment.topLeft : Alignment.topRight,
          end: isLight ? Alignment.bottomRight : Alignment.bottomLeft,
          colors: isLight ? lightTileColors : darkTileColors,
          stops: const [0.0, 0.25, 0.75, 1.0],
        );

        canvas.drawPath(
          tile,
          Paint()..shader = tileGradient.createShader(tileRect),
        );
      }
    }

    final seamPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = !achieved
          ? (isDark
                ? Colors.black.withValues(alpha: 0.36)
                : mutedColor.withValues(alpha: 0.22))
          : const Color(0xFF6B3404).withValues(alpha: 0.28);

    final bevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.45
      ..color = !achieved
          ? (isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.48))
          : const Color(0xFFFFFBEB).withValues(alpha: 0.30);

    for (var i = -3; i <= 3; i++) {
      final s = i + 0.5;
      final aStart = Offset(cx + (s - 4.0) * dx, cy + (s + 4.0) * dy);
      final aEnd = Offset(cx + (s + 4.0) * dx, cy + (s - 4.0) * dy);
      canvas.drawLine(aStart, aEnd, seamPaint);
      canvas.drawLine(
        aStart + const Offset(0.5, 0.5),
        aEnd + const Offset(0.5, 0.5),
        bevelPaint,
      );

      final bStart = Offset(cx + (-4.0 - s) * dx, cy + (-4.0 + s) * dy);
      final bEnd = Offset(cx + (4.0 - s) * dx, cy + (4.0 + s) * dy);
      canvas.drawLine(bStart, bEnd, seamPaint);
      canvas.drawLine(
        bStart + const Offset(-0.5, 0.5),
        bEnd + const Offset(-0.5, 0.5),
        bevelPaint,
      );
    }

    canvas.drawCircle(
      const Offset(18.5, 20.0),
      19.0,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(
                  alpha: achieved ? 0.24 : (isDark ? 0.07 : 0.30),
                ),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(18.5, 20.0), radius: 19.0),
            ),
    );

    canvas.drawRect(
      _bounds,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-0.3, -0.3),
          end: const Alignment(0.9, 1.0),
          colors: [
            Colors.transparent,
            Colors.black.withValues(
              alpha: achieved ? 0.16 : (isDark ? 0.22 : 0.07),
            ),
          ],
          stops: const [0.48, 1.0],
        ).createShader(_bounds),
    );

    if (achieved) {
      canvas.drawRect(
        _bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.4, -1.4),
            end: Alignment(1.4, 1.4),
            colors: [
              Colors.transparent,
              Color(0x5AFFFFFF),
              Color(0x16FFFFFF),
              Colors.transparent,
            ],
            stops: [0.18, 0.40, 0.52, 0.72],
          ).createShader(_bounds),
      );
    }

    canvas.restore();
  }

  /// Melukis bingkai tepi emas, alur dalam, ranting laurel (5), karangan bunga
  /// laurel penuh (9), manik samping (2), dan lengkung mutiara tiara (9).
  void _paintKhatamRimAndFlourishes(Canvas canvas, Path bodyPath, int level) {
    final rimGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              mutedColor.withValues(alpha: 0.48),
              mutedColor.withValues(alpha: 0.28),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFBEB), Color(0xFFF7C852), Color(0xFF8C4702)],
            stops: [0.0, 0.45, 1.0],
          );

    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..shader = rimGradient.createShader(_bounds),
    );

    canvas.drawPath(
      _scaledOutline(bodyPath, 0.88),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFF6B3404).withValues(alpha: 0.34)
            : mutedColor.withValues(alpha: 0.22),
    );

    if (level == 2) {
      final beadFill = achieved
          ? const Color(0xFFFFFBEB)
          : mutedColor.withValues(alpha: 0.48);
      final beadStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..color = achieved
            ? const Color(0xFF92400E)
            : mutedColor.withValues(alpha: 0.40);
      for (final pos in const [Offset(5.8, 29.5), Offset(46.2, 29.5)]) {
        canvas.drawCircle(pos, 1.65, Paint()..color = beadFill);
        canvas.drawCircle(pos, 1.65, beadStroke);
      }
    }

    if (level == 5) {
      _paintKhatamLaurel(canvas, fullWreath: false);
    } else if (level == 9) {
      _paintKhatamLaurel(canvas, fullWreath: true);
      final pearlFill = achieved
          ? const Color(0xFFFFFDF5)
          : mutedColor.withValues(alpha: 0.55);
      final pearlStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.55
        ..color = achieved
            ? const Color(0xFF92400E)
            : mutedColor.withValues(alpha: 0.40);
      for (var i = 0; i < 9; i++) {
        final t = i / 8.0;
        final angle = -math.pi * 0.84 + t * (math.pi * 0.68);
        final pos = Offset(
          26.0 + 18.6 * math.cos(angle),
          29.5 + 18.6 * math.sin(angle),
        );
        final r = i == 4 ? 1.35 : 0.95;
        canvas.drawCircle(pos, r, Paint()..color = pearlFill);
        canvas.drawCircle(pos, r, pearlStroke);
      }
    }
  }

  /// Melukis untaian daun laurel emas di sekeliling sisi medali (ranting bawah
  /// untuk Khatam ke-5, karangan penuh untuk Khatam ke-9).
  void _paintKhatamLaurel(Canvas canvas, {required bool fullWreath}) {
    const center = Offset(26.0, 29.5);
    final radius = fullWreath ? 18.0 : 20.6;
    final span = fullWreath ? 2.05 : 1.08;
    final startOffset = fullWreath ? 0.22 : 0.42;
    final leafCount = fullWreath ? 5 : 3;

    final leafColor = achieved
        ? const Color(0xFFFFFBEB).withValues(alpha: 0.92)
        : mutedColor.withValues(alpha: 0.52);
    final leafShadow = achieved
        ? const Color(0xFF6B3404).withValues(alpha: 0.46)
        : Colors.transparent;

    for (final side in const [-1.0, 1.0]) {
      final stem = Path();
      const steps = 16;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final a = math.pi / 2.0 + side * (startOffset + t * span);
        final px = center.dx + radius * math.cos(a);
        final py = center.dy + radius * math.sin(a);
        if (i == 0) {
          stem.moveTo(px, py);
        } else {
          stem.lineTo(px, py);
        }
      }
      if (achieved) {
        canvas.drawPath(
          stem.shift(const Offset(0.0, 0.45)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.85
            ..strokeCap = StrokeCap.round
            ..color = leafShadow,
        );
      }
      canvas.drawPath(
        stem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..strokeCap = StrokeCap.round
          ..color = leafColor,
      );

      for (var k = 0; k < leafCount; k++) {
        final t = (k + 0.6) / leafCount;
        final a = math.pi / 2.0 + side * (startOffset + t * span);
        final bx = center.dx + radius * math.cos(a);
        final by = center.dy + radius * math.sin(a);
        final tangent = a + side * (math.pi / 2.0) - side * 0.38;
        final tx = bx + 3.0 * math.cos(tangent);
        final ty = by + 3.0 * math.sin(tangent);
        final cx1 = bx + 1.7 * math.cos(tangent - side * 0.55);
        final cy1 = by + 1.7 * math.sin(tangent - side * 0.55);
        final cx2 = bx + 1.7 * math.cos(tangent + side * 0.55);
        final cy2 = by + 1.7 * math.sin(tangent + side * 0.55);
        final leaf = Path()
          ..moveTo(bx, by)
          ..quadraticBezierTo(cx1, cy1, tx, ty)
          ..quadraticBezierTo(cx2, cy2, bx, by)
          ..close();
        if (achieved) {
          canvas.drawPath(
            leaf.shift(const Offset(0.0, 0.45)),
            Paint()..color = leafShadow,
          );
        }
        canvas.drawPath(leaf, Paint()..color = leafColor);
      }
    }
  }

  /// Melukis formasi mahkota emas sesuai hitungan khatam ke-1 hingga ke-10 agar
  /// setiap tingkat mudah dibedakan dan tetap terbaca bersih di ukuran 48–64 px.
  void _paintKhatamCrowns(Canvas canvas, int level) {
    switch (level) {
      case 1:
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 24.5),
          width: 22.5,
          height: 15.2,
          grand: true,
        );
      case 2:
        _drawMiniCrown(
          canvas,
          center: const Offset(17.8, 25.0),
          width: 14.4,
          height: 10.2,
          rotation: -0.11,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(34.2, 25.0),
          width: 14.4,
          height: 10.2,
          rotation: 0.11,
        );
        _drawKhatamStarAccent(canvas, const Offset(26.0, 15.4), 2.1);
      case 3:
        _drawMiniCrown(
          canvas,
          center: const Offset(14.2, 28.4),
          width: 11.4,
          height: 8.2,
          rotation: -0.15,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(37.8, 28.4),
          width: 11.4,
          height: 8.2,
          rotation: 0.15,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 20.6),
          width: 14.4,
          height: 10.2,
        );
      case 4:
        _drawMiniCrown(
          canvas,
          center: const Offset(19.4, 18.8),
          width: 11.0,
          height: 7.8,
          rotation: -0.07,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(32.6, 18.8),
          width: 11.0,
          height: 7.8,
          rotation: 0.07,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(14.4, 29.0),
          width: 11.0,
          height: 7.8,
          rotation: -0.13,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(37.6, 29.0),
          width: 11.0,
          height: 7.8,
          rotation: 0.13,
        );
        _drawKhatamStarAccent(canvas, const Offset(26.0, 26.2), 1.9);
      case 5:
        _drawMiniCrown(
          canvas,
          center: const Offset(14.2, 20.2),
          width: 9.8,
          height: 7.0,
          rotation: -0.16,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(37.8, 20.2),
          width: 9.8,
          height: 7.0,
          rotation: 0.16,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 16.4),
          width: 11.2,
          height: 8.0,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(19.0, 30.2),
          width: 10.2,
          height: 7.3,
          rotation: -0.07,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(33.0, 30.2),
          width: 10.2,
          height: 7.3,
          rotation: 0.07,
        );
      case 6:
        _drawMiniCrown(
          canvas,
          center: const Offset(14.4, 19.6),
          width: 9.4,
          height: 6.8,
          rotation: -0.13,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(37.6, 19.6),
          width: 9.4,
          height: 6.8,
          rotation: 0.13,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 17.2),
          width: 9.6,
          height: 7.0,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(14.4, 30.0),
          width: 9.4,
          height: 6.8,
          rotation: -0.10,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(37.6, 30.0),
          width: 9.4,
          height: 6.8,
          rotation: 0.10,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 28.0),
          width: 9.6,
          height: 7.0,
        );
      case 7:
        for (var i = 0; i < 7; i++) {
          final t = i / 6.0;
          final angle = -math.pi * 0.86 + t * (math.pi * 0.72);
          final pos = Offset(
            26.0 + 13.8 * math.cos(angle),
            27.8 + 13.8 * math.sin(angle),
          );
          if (i == 3) {
            _drawKhatamStarAccent(canvas, pos, 2.25);
          } else if (i.isOdd) {
            _drawKhatamStarAccent(canvas, pos, 1.6);
          } else {
            canvas.drawCircle(
              pos,
              1.1,
              Paint()
                ..color = achieved
                    ? const Color(0xFFFFFDF5)
                    : mutedColor.withValues(alpha: 0.56),
            );
          }
        }
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 27.0),
          width: 21.0,
          height: 14.5,
          grand: true,
        );
      case 8:
        canvas.drawPath(
          _khatamCrescent.shift(const Offset(0.0, 0.45)),
          Paint()
            ..color = Colors.black.withValues(alpha: achieved ? 0.30 : 0.10),
        );
        canvas.drawPath(
          _khatamCrescent,
          Paint()
            ..color = achieved
                ? const Color(0xFFFFFDF5)
                : mutedColor.withValues(alpha: 0.62),
        );
        _drawKhatamStarAccent(canvas, const Offset(28.0, 14.8), 1.55);
        _drawMiniCrown(
          canvas,
          center: const Offset(18.0, 26.8),
          width: 14.8,
          height: 10.6,
          rotation: -0.10,
          grand: true,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(34.0, 26.8),
          width: 14.8,
          height: 10.6,
          rotation: 0.10,
          grand: true,
        );
      case 9:
        _drawMiniCrown(
          canvas,
          center: const Offset(14.8, 28.8),
          width: 11.4,
          height: 8.2,
          rotation: -0.15,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(37.2, 28.8),
          width: 11.4,
          height: 8.2,
          rotation: 0.15,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 21.8),
          width: 14.8,
          height: 10.6,
          grand: true,
        );
      default:
        _drawMiniCrown(
          canvas,
          center: const Offset(13.8, 28.4),
          width: 11.8,
          height: 8.6,
          rotation: -0.18,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(38.2, 28.4),
          width: 11.8,
          height: 8.6,
          rotation: 0.18,
        );
        _drawMiniCrown(
          canvas,
          center: const Offset(26.0, 20.6),
          width: 16.5,
          height: 12.2,
          grand: true,
        );
    }
  }

  /// Melukis satu mahkota emas membulat yang ramah namun megah dengan puncak
  /// bermutiara, pita bawah berpermata, bayangan halus, dan garis tepi tegas.
  void _drawMiniCrown(
    Canvas canvas, {
    required Offset center,
    required double width,
    required double height,
    double rotation = 0.0,
    bool grand = false,
  }) {
    final hw = width / 2.0;
    final hh = height / 2.0;
    final bandTopY = hh * 0.54;
    final pearlR = (width * 0.082).clamp(0.78, 1.55);
    final leftTip = Offset(-hw * 0.90, -hh * 0.44);
    final rightTip = Offset(hw * 0.90, -hh * 0.44);
    final centerTip = Offset(0.0, -hh * 0.88);

    final body = Path()
      ..moveTo(-hw * 0.72, hh * 0.86)
      ..quadraticBezierTo(0.0, hh * 1.12, hw * 0.72, hh * 0.86)
      ..cubicTo(
        hw * 0.78,
        hh * 0.34,
        hw * 0.86,
        -hh * 0.06,
        rightTip.dx,
        rightTip.dy,
      )
      ..cubicTo(
        hw * 0.64,
        -hh * 0.12,
        hw * 0.44,
        hh * 0.06,
        hw * 0.36,
        -hh * 0.04,
      )
      ..cubicTo(
        hw * 0.24,
        -hh * 0.26,
        hw * 0.14,
        -hh * 0.64,
        centerTip.dx,
        centerTip.dy,
      )
      ..cubicTo(
        -hw * 0.14,
        -hh * 0.64,
        -hw * 0.24,
        -hh * 0.26,
        -hw * 0.36,
        -hh * 0.04,
      )
      ..cubicTo(
        -hw * 0.44,
        hh * 0.06,
        -hw * 0.64,
        -hh * 0.12,
        leftTip.dx,
        leftTip.dy,
      )
      ..cubicTo(
        -hw * 0.86,
        -hh * 0.06,
        -hw * 0.78,
        hh * 0.34,
        -hw * 0.72,
        hh * 0.86,
      )
      ..close();

    final band = Path()
      ..moveTo(-hw * 0.70, bandTopY)
      ..quadraticBezierTo(0.0, bandTopY + hh * 0.26, hw * 0.70, bandTopY)
      ..lineTo(hw * 0.72, hh * 0.86)
      ..quadraticBezierTo(0.0, hh * 1.12, -hw * 0.72, hh * 0.86)
      ..close();

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: height * 1.15,
    );

    final fillGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF3E3E3E), Color(0xFF282828)]
                : const [Color(0xFFFAFAFA), Color(0xFFD6D6D6)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFDF5),
              Color(0xFFFEF08A),
              Color(0xFFF59E0B),
              Color(0xFFB45309),
            ],
            stops: [0.0, 0.32, 0.74, 1.0],
          );

    final bandGradient = !achieved
        ? LinearGradient(
            colors: isDark
                ? const [Color(0xFF2C2C2C), Color(0xFF1E1E1E)]
                : const [Color(0xFFE5E5E5), Color(0xFFCCCCCC)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFB45309), Color(0xFF6B2D04)],
          );

    final strokeColor = !achieved
        ? mutedColor.withValues(alpha: 0.62)
        : const Color(0xFF5C2804).withValues(alpha: 0.86);
    final strokeW = (width * 0.068).clamp(0.68, 1.08);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (rotation != 0.0) {
      canvas.rotate(rotation);
    }

    canvas.drawPath(
      body.shift(const Offset(0.0, 0.75)),
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.34 : 0.14),
    );

    canvas.drawPath(body, Paint()..shader = fillGradient.createShader(rect));
    canvas.drawPath(band, Paint()..shader = bandGradient.createShader(rect));

    if (grand && achieved) {
      canvas.drawLine(
        Offset(0.0, -hh * 0.68),
        Offset(0.0, bandTopY - 0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.65
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFFFDF5).withValues(alpha: 0.75),
      );
    }

    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeJoin = StrokeJoin.round
        ..color = strokeColor,
    );

    final pearlFill = Paint()
      ..color = achieved
          ? const Color(0xFFFFFDF5)
          : mutedColor.withValues(alpha: 0.56);
    final pearlStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 0.72
      ..color = strokeColor;

    for (final tip in [leftTip, rightTip, centerTip]) {
      final r = tip == centerTip ? pearlR * 1.15 : pearlR;
      canvas.drawCircle(tip, r, pearlFill);
      canvas.drawCircle(tip, r, pearlStroke);
    }

    final jewelR = (width * 0.072).clamp(0.7, 1.35);
    canvas.drawCircle(
      Offset(0.0, (bandTopY + hh * 0.96) * 0.5),
      jewelR,
      Paint()
        ..color = achieved
            ? const Color(0xFFFFFBEB)
            : mutedColor.withValues(alpha: 0.58),
    );
    if (grand) {
      for (final side in const [-1.0, 1.0]) {
        canvas.drawCircle(
          Offset(side * hw * 0.38, (bandTopY + hh * 0.92) * 0.5),
          jewelR * 0.68,
          Paint()
            ..color = achieved
                ? const Color(0xFFFDE68A)
                : mutedColor.withValues(alpha: 0.45),
        );
      }
    }

    canvas.restore();
  }

  /// Melukis aksen bintang 4 sudut mungil di antara mahkota Khatam.
  void _drawKhatamStarAccent(Canvas canvas, Offset center, double outerR) {
    final star = _buildKetupatStar(center, outerR, outerR * 0.36);
    canvas.drawPath(
      star.shift(const Offset(0.0, 0.4)),
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.32 : 0.12),
    );
    canvas.drawPath(
      star,
      Paint()
        ..color = achieved
            ? const Color(0xFFFFFDF5)
            : mutedColor.withValues(alpha: 0.58),
    );
  }

  /// Melukis plak label 'Ke-N' bernuansa emas tua berbingkai 24K agar angka
  /// khatam kontras dan terbaca tajam di semua ukuran.
  void _paintKhatamPlaque(Canvas canvas) {
    const center = Offset(26.0, 44.0);
    final plaqueRect = Rect.fromCenter(
      center: center,
      width: 31.0,
      height: 10.6,
    );
    final plaqueRRect = RRect.fromRectAndRadius(
      plaqueRect,
      const Radius.circular(5.3),
    );

    canvas.drawRRect(
      plaqueRRect.shift(const Offset(0.0, 0.85)),
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.34 : 0.14),
    );

    final fillGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF282828), Color(0xFF1A1A1A)]
                : const [Color(0xFFF3F3F3), Color(0xFFE0E0E0)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF6B2F06), Color(0xFF3E1802)],
          );

    final borderGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              mutedColor.withValues(alpha: 0.55),
              mutedColor.withValues(alpha: 0.32),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFBEB), Color(0xFFF7C852), Color(0xFFB45309)],
          );

    canvas.drawRRect(
      plaqueRRect,
      Paint()..shader = fillGradient.createShader(plaqueRect),
    );
    canvas.drawRRect(
      plaqueRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = borderGradient.createShader(plaqueRect),
    );

    final rivetColor = achieved
        ? const Color(0xFFFDE68A)
        : mutedColor.withValues(alpha: 0.45);
    canvas.drawCircle(
      const Offset(12.8, 44.0),
      0.85,
      Paint()..color = rivetColor,
    );
    canvas.drawCircle(
      const Offset(39.2, 44.0),
      0.85,
      Paint()..color = rivetColor,
    );
  }

  /// Melukis mahkota/bintang puncak serta kilau emas yang tetap jelas di tema
  /// terang maupun gelap.
  void _paintKhatamFinialAndSparkles(Canvas canvas, int level) {
    if (level == 3 || level == 7 || level == 10) {
      canvas.drawPath(
        _khatamTopStar,
        Paint()
          ..color = achieved
              ? (isDark ? const Color(0xFFFFFBEB) : const Color(0xFFF59E0B))
              : mutedColor.withValues(alpha: 0.50),
      );
      if (achieved) {
        canvas.drawPath(
          _khatamTopStar,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.55
            ..color = isDark
                ? const Color(0xFFD97706).withValues(alpha: 0.70)
                : const Color(0xFFB45309).withValues(alpha: 0.55),
        );
        canvas.drawCircle(
          const Offset(26.0, 5.2),
          0.7,
          Paint()..color = const Color(0xFFFFFDF5),
        );
      }
    } else if (level == 1 || level == 5 || level == 6) {
      final jewelCenter = const Offset(26.0, 7.6);
      canvas.drawCircle(
        jewelCenter,
        1.75,
        Paint()
          ..color = achieved
              ? const Color(0xFFFFFBEB)
              : mutedColor.withValues(alpha: 0.52),
      );
      canvas.drawCircle(
        jewelCenter,
        1.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..color = achieved
              ? const Color(0xFFB45309)
              : mutedColor.withValues(alpha: 0.44),
      );
    }

    if (!achieved) return;

    _drawKetupatSparkle(
      canvas,
      const Offset(41.2, 11.4),
      level >= 7 ? 2.45 : 2.15,
      isKhatam: true,
    );
    _drawKetupatSparkle(
      canvas,
      const Offset(10.8, 13.0),
      level >= 7 ? 1.85 : 1.6,
      isKhatam: true,
    );
    if (level >= 3) {
      _drawKetupatSparkle(
        canvas,
        const Offset(42.4, 38.6),
        1.55,
        isKhatam: true,
      );
    }
    if (level >= 8) {
      _drawKetupatSparkle(canvas, const Offset(9.6, 38.6), 1.5, isKhatam: true);
    }
  }

  /// Siluet pembatas mushaf membulat lembut dengan lekuk pita bawah untuk level 1 (1 juz).
  static Path _buildJuzBookmark() {
    return Path()
      ..moveTo(26.0, 9.2)
      ..cubicTo(34.2, 9.2, 41.6, 13.6, 41.6, 21.8)
      ..lineTo(41.0, 47.4)
      ..cubicTo(40.9, 50.6, 38.6, 52.2, 36.2, 50.8)
      ..quadraticBezierTo(30.4, 47.4, 26.0, 46.8)
      ..quadraticBezierTo(21.6, 47.4, 15.8, 50.8)
      ..cubicTo(13.4, 52.2, 11.1, 50.6, 11.0, 47.4)
      ..lineTo(10.4, 21.8)
      ..cubicTo(10.4, 13.6, 17.8, 9.2, 26.0, 9.2)
      ..close();
  }

  /// Siluet pembatas mushaf berlekuk bahu lembut dengan ujung rumbai untuk level 2 (5 juz).
  static Path _buildJuzScallopedBookmark() {
    return Path()
      ..moveTo(26.0, 8.2)
      ..cubicTo(32.5, 8.6, 38.2, 13.0, 39.2, 19.6)
      ..cubicTo(42.2, 22.8, 43.8, 26.4, 43.8, 30.2)
      ..cubicTo(43.8, 35.6, 41.2, 39.6, 38.4, 43.0)
      ..cubicTo(35.0, 47.2, 30.8, 50.4, 26.0, 52.2)
      ..cubicTo(21.2, 50.4, 17.0, 47.2, 13.6, 43.0)
      ..cubicTo(10.8, 39.6, 8.2, 35.6, 8.2, 30.2)
      ..cubicTo(8.2, 26.4, 9.8, 22.8, 12.8, 19.6)
      ..cubicTo(13.8, 13.0, 19.5, 8.6, 26.0, 8.2)
      ..close();
  }

  /// Siluet plak lengkung Islami (ogee arch) membulat untuk level 3 (10 juz).
  static Path _buildJuzArchPlaque() {
    return Path()
      ..moveTo(26.0, 7.2)
      ..cubicTo(29.8, 10.6, 36.2, 12.6, 41.0, 18.6)
      ..cubicTo(44.4, 23.0, 44.8, 30.4, 44.2, 38.6)
      ..cubicTo(43.6, 46.2, 38.4, 51.4, 26.0, 52.6)
      ..cubicTo(13.6, 51.4, 8.4, 46.2, 7.8, 38.6)
      ..cubicTo(7.2, 30.4, 7.6, 23.0, 11.0, 18.6)
      ..cubicTo(15.8, 12.6, 22.2, 10.6, 26.0, 7.2)
      ..close();
  }

  /// Siluet kartus 4-kelopak (quatrefoil) iluminasi tepi mushaf untuk level 4 (15 juz).
  static Path _buildJuzQuatrefoil() {
    final path = Path();
    const steps = 112;
    for (var i = 0; i <= steps; i++) {
      final angle = -math.pi / 2.0 + i * 2.0 * math.pi / steps;
      final radius = 18.8 + 2.85 * math.cos(4.0 * (angle + math.pi / 2.0));
      final x = 26.0 + radius * math.cos(angle);
      final y = 30.0 + radius * 1.03 * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Siluet medali Rub el-Hizb 8 puncak membulat ramah untuk level 5 (20 juz)
  /// dan bingkai luar puncak level 7 (30 juz).
  static Path _buildJuzRubElHizb({
    required Offset center,
    required double baseR,
    required double amp,
  }) {
    final path = Path();
    const steps = 128;
    for (var i = 0; i <= steps; i++) {
      final angle = -math.pi / 2.0 + i * 2.0 * math.pi / steps;
      final radius = baseR + amp * math.cos(8.0 * (angle + math.pi / 2.0));
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Siluet medali shamsa mushaf 12 kelopak lembut untuk level 6 (25 juz).
  static Path _buildJuzShamsa() {
    final path = Path();
    const steps = 144;
    for (var i = 0; i <= steps; i++) {
      final angle = -math.pi / 2.0 + i * 2.0 * math.pi / steps;
      final radius = 19.9 + 1.85 * math.cos(12.0 * (angle + math.pi / 2.0));
      final x = 26.0 + radius * math.cos(angle);
      final y = 30.0 + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Ekor pita pembatas kitab berpasangan di bawah medali Juz level 4, 6, dan 7.
  static Path _buildJuzPairRibbon({required double side}) {
    double px(double dx) => 26.0 + side * dx;
    return Path()
      ..moveTo(px(2.0), 46.2)
      ..cubicTo(px(4.8), 50.0, px(7.2), 53.4, px(9.4), 56.8)
      ..lineTo(px(5.8), 55.8)
      ..lineTo(px(4.0), 57.4)
      ..cubicTo(px(2.4), 53.6, px(1.0), 50.0, px(0.2), 46.6)
      ..close();
  }

  /// Pita pembatas kitab tunggal berekor belah di bawah Rub el-Hizb level 5 (20 juz).
  static Path _buildJuzCenterRibbon() {
    return Path()
      ..moveTo(19.6, 46.8)
      ..lineTo(32.4, 46.8)
      ..lineTo(31.4, 57.2)
      ..lineTo(26.0, 54.4)
      ..lineTo(20.6, 57.2)
      ..close();
  }

  /// Mengembalikan siluet badan utama keluarga Juz untuk level 1–6.
  Path _juzBodyPath(int level) => switch (level) {
    1 => _juzBookmark,
    2 => _juzScallopedBookmark,
    3 => _juzArchPlaque,
    4 => _juzQuatrefoil,
    5 => _juzRubElHizb,
    _ => _juzShamsa,
  };

  /// Melukis seluruh lencana keluarga Juz (1–30 juz) dengan bahasa visual
  /// pembatas mushaf dan iluminasi Rub el-Hizb yang makin kaya tiap tingkat.
  void _paintJuzBadge(Canvas canvas) {
    final level = (juzLevel ?? 1).clamp(1, 7);
    if (level == 7) {
      _paintJuzKhatamPeak(canvas);
      return;
    }

    if (achieved && level >= 5) {
      final auraCenter = const Offset(26.0, 30.0);
      final auraRadius = level == 6 ? 26.8 : 25.0;
      final innerColor = level == 6
          ? const Color(0xFF6EE7B7).withValues(alpha: 0.42)
          : const Color(0xFFD3B072).withValues(alpha: 0.34);
      final midColor = level == 6
          ? const Color(0xFF10B981).withValues(alpha: 0.14)
          : const Color(0xFF9F1239).withValues(alpha: 0.12);
      canvas.drawCircle(
        auraCenter,
        auraRadius,
        Paint()
          ..shader =
              RadialGradient(
                colors: [innerColor, midColor, Colors.transparent],
                stops: const [0.0, 0.56, 1.0],
              ).createShader(
                Rect.fromCircle(center: auraCenter, radius: auraRadius),
              ),
      );
    }

    _paintJuzBackRibbons(canvas, level);

    final bodyPath = _juzBodyPath(level);
    canvas.drawShadow(bodyPath, shadow, 2.6, true);
    _paintJuzBodySurface(canvas, bodyPath, level);
    _paintJuzOrnaments(canvas, level);
  }

  /// Melukis pita pembatas kitab di belakang medali Juz (level 4, 5, dan 6).
  void _paintJuzBackRibbons(Canvas canvas, int level) {
    if (level < 4) return;

    final ribbonGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF2A2A2A), Color(0xFF191919)]
                : const [Color(0xFFEFEFEF), Color(0xFFD8D8D8)],
          )
        : switch (level) {
            4 => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF60A5FA), Color(0xFF1E4E79), Color(0xFF0A2337)],
            ),
            5 => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF9F2B52), Color(0xFF4C1125)],
            ),
            _ => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF34D399), Color(0xFF065F46), Color(0xFF022C22)],
            ),
          };

    final strokeColor = !achieved
        ? mutedColor.withValues(alpha: 0.45)
        : switch (level) {
            4 => const Color(0xFFDBEAFE).withValues(alpha: 0.58),
            5 => TrophyPalette.epicRim.withValues(alpha: 0.78),
            _ => TrophyPalette.mythicRim.withValues(alpha: 0.76),
          };

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeJoin = StrokeJoin.round
      ..color = strokeColor;

    if (level == 5) {
      canvas.drawShadow(_juzCenterRibbon, shadow, 1.8, true);
      canvas.drawPath(
        _juzCenterRibbon,
        Paint()..shader = ribbonGrad.createShader(_bounds),
      );
      canvas.drawPath(_juzCenterRibbon, strokePaint);
      return;
    }

    for (final ribbon in [_juzPairRibbonRight, _juzPairRibbonLeft]) {
      canvas.drawShadow(ribbon, shadow, 1.8, true);
      canvas.drawPath(
        ribbon,
        Paint()..shader = ribbonGrad.createShader(_bounds),
      );
      canvas.drawPath(ribbon, strokePaint);
    }
  }

  /// Melukis permukaan medali Juz (gradasi tier, tekstur lembut, kilau kubah,
  /// bayangan tepi, dan bingkai logam).
  void _paintJuzBodySurface(Canvas canvas, Path bodyPath, int level) {
    final fillShader = base.createShader(_bounds);
    canvas.drawPath(bodyPath, Paint()..shader = fillShader);

    canvas.save();
    canvas.clipPath(bodyPath);

    if (level >= 4) {
      final meshColor = achieved
          ? Colors.white.withValues(alpha: level >= 5 ? 0.08 : 0.06)
          : (isDark
                ? Colors.white.withValues(alpha: 0.04)
                : mutedColor.withValues(alpha: 0.07));
      final meshPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.55
        ..color = meshColor;
      for (var d = -36.0; d <= 36.0; d += 7.5) {
        canvas.drawLine(
          Offset(26.0 + d - 24.0, 6.0),
          Offset(26.0 + d + 24.0, 54.0),
          meshPaint,
        );
        canvas.drawLine(
          Offset(26.0 + d + 24.0, 6.0),
          Offset(26.0 + d - 24.0, 54.0),
          meshPaint,
        );
      }
    }

    canvas.drawCircle(
      const Offset(19.0, 20.5),
      18.5,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(
                  alpha: achieved ? 0.22 : (isDark ? 0.06 : 0.28),
                ),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(19.0, 20.5), radius: 18.5),
            ),
    );

    canvas.drawRect(
      _shadeBounds,
      Paint()..shader = shade.createShader(_shadeBounds),
    );
    canvas.drawRect(
      _insetBounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [inset, Colors.transparent],
        ).createShader(_insetBounds),
    );

    canvas.restore();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..shader = rim.createShader(_bounds),
    );

    if (level <= 3) {
      canvas.drawPath(
        _scaledOutline(bodyPath, 0.84),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85
          ..strokeJoin = StrokeJoin.round
          ..color = line,
      );
    } else {
      final ringRadius = level == 4 ? 14.2 : (level == 5 ? 15.0 : 15.6);
      final ringColor = !achieved
          ? mutedColor.withValues(alpha: 0.30)
          : switch (level) {
              4 => Colors.white.withValues(alpha: 0.44),
              5 => TrophyPalette.epicRim.withValues(alpha: 0.82),
              _ => TrophyPalette.mythicRim.withValues(alpha: 0.82),
            };
      canvas.drawCircle(
        const Offset(26.0, 30.0),
        ringRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.95
          ..color = ringColor,
      );
      if (level >= 5) {
        canvas.drawCircle(
          const Offset(26.0, 30.0),
          ringRadius - 2.0,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.55
            ..color = ringColor.withValues(alpha: achieved ? 0.45 : 0.22),
        );
      }
    }
  }

  /// Melukis ornamen pembeda tiap tingkat keluarga Juz (level 1–6) agar
  /// progres visual dari 1 juz hingga 25 juz terasa bertahap dan mudah dibedakan.
  void _paintJuzOrnaments(Canvas canvas, int level) {
    final accentFill = !achieved
        ? mutedColor.withValues(alpha: 0.54)
        : switch (level) {
            1 || 2 => const Color(0xFFF1F5F9),
            3 || 4 => const Color(0xFFE0F2FE),
            5 => const Color(0xFFFDE68A),
            _ => const Color(0xFFA7F3D0),
          };
    final accentStroke = !achieved
        ? mutedColor.withValues(alpha: 0.42)
        : switch (level) {
            1 || 2 => const Color(0xFF334155),
            3 || 4 => const Color(0xFF0A2337),
            5 => const Color(0xFF58142B),
            _ => const Color(0xFF022C22),
          };

    switch (level) {
      case 1:
        _drawJuzBead(
          canvas,
          const Offset(26.0, 8.2),
          1.9,
          accentFill,
          accentStroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(22.6, 17.8)
            ..quadraticBezierTo(24.3, 16.5, 26.0, 17.8)
            ..quadraticBezierTo(27.7, 16.5, 29.4, 17.8),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.05
            ..strokeCap = StrokeCap.round
            ..color = achieved
                ? Colors.white.withValues(alpha: 0.58)
                : mutedColor.withValues(alpha: 0.36),
        );
      case 2:
        _drawJuzStarFinial(
          canvas,
          const Offset(26.0, 7.2),
          2.6,
          fill: accentFill,
          stroke: accentStroke,
        );
        _drawJuzBead(
          canvas,
          const Offset(8.2, 30.2),
          1.6,
          accentFill,
          accentStroke,
        );
        _drawJuzBead(
          canvas,
          const Offset(43.8, 30.2),
          1.6,
          accentFill,
          accentStroke,
        );
        final tassel = Path()
          ..moveTo(26.0, 51.8)
          ..cubicTo(27.8, 53.8, 28.0, 55.8, 26.0, 57.0)
          ..cubicTo(24.0, 55.8, 24.2, 53.8, 26.0, 51.8)
          ..close();
        canvas.drawPath(tassel, Paint()..color = accentFill);
        canvas.drawPath(
          tassel,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.65
            ..color = accentStroke,
        );
      case 3:
        _drawJuzBead(
          canvas,
          const Offset(26.0, 6.8),
          2.0,
          accentFill,
          accentStroke,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(16.0, 12.2),
          1.8,
          fill: accentFill,
          stroke: accentStroke,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(36.0, 12.2),
          1.8,
          fill: accentFill,
          stroke: accentStroke,
        );
        _paintMiniOpenMushaf(canvas, const Offset(26.0, 20.6));
        _drawJuzBead(
          canvas,
          const Offset(26.0, 52.0),
          1.5,
          accentFill,
          accentStroke,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(41.5, 13.5),
            1.7,
            haloColor: const Color(0xFF38BDF8),
            lightRayColor: const Color(0xFF0369A1),
          );
        }
      case 4:
        _drawJuzBead(
          canvas,
          const Offset(22.4, 7.6),
          1.3,
          accentFill,
          accentStroke,
        );
        _drawJuzBead(
          canvas,
          const Offset(29.6, 7.6),
          1.3,
          accentFill,
          accentStroke,
        );
        _drawJuzBead(
          canvas,
          const Offset(26.0, 6.0),
          2.1,
          accentFill,
          accentStroke,
        );
        _drawJuzBead(
          canvas,
          const Offset(6.2, 30.0),
          1.6,
          accentFill,
          accentStroke,
        );
        _drawJuzBead(
          canvas,
          const Offset(45.8, 30.0),
          1.6,
          accentFill,
          accentStroke,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(41.8, 13.0),
            1.9,
            haloColor: const Color(0xFF38BDF8),
            lightRayColor: const Color(0xFF0369A1),
          );
        }
      case 5:
        _drawJuzStarFinial(
          canvas,
          const Offset(26.0, 5.8),
          2.8,
          fill: accentFill,
          stroke: accentStroke,
        );
        for (var i = 0; i < 8; i++) {
          final angle = -math.pi / 2.0 + i * math.pi / 4.0;
          final pos = Offset(
            26.0 + 18.6 * math.cos(angle),
            30.0 + 18.6 * math.sin(angle),
          );
          canvas.drawCircle(
            pos,
            i == 0 ? 1.15 : 0.9,
            Paint()..color = accentFill.withValues(alpha: achieved ? 0.9 : 0.5),
          );
        }
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.2, 12.2),
            2.1,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFB45309),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.8, 14.0),
            1.5,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFB45309),
          );
        }
      default:
        _drawJuzStarFinial(
          canvas,
          const Offset(26.0, 5.4),
          2.9,
          fill: achieved ? const Color(0xFFFFFDF5) : accentFill,
          stroke: accentStroke,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(16.6, 8.8),
          1.85,
          fill: accentFill,
          stroke: accentStroke,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(35.4, 8.8),
          1.85,
          fill: accentFill,
          stroke: accentStroke,
        );
        _paintJuzLaurelSprigs(
          canvas,
          center: const Offset(26.0, 30.0),
          radius: 17.6,
          leafColor: achieved
              ? const Color(0xFFA7F3D0).withValues(alpha: 0.92)
              : mutedColor.withValues(alpha: 0.50),
          shadowColor: achieved
              ? const Color(0xFF022C22).withValues(alpha: 0.45)
              : Colors.transparent,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.6, 12.0),
            2.25,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.4, 13.6),
            1.65,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(42.0, 40.6),
            1.45,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
        }
    }
  }

  /// Melukis lencana puncak keluarga Juz (`juz_30`): medali zamrud berbingkai
  /// Rub el-Hizb emas 24K dengan mushaf Al-Qur'an terbuka, bintang puncak
  /// (tanpa mahkota), dan plak angka 30 agar terpisah tegas dari `khatam_1`.
  void _paintJuzKhatamPeak(Canvas canvas) {
    const center = Offset(26.0, 29.0);

    if (achieved) {
      canvas.drawCircle(
        center,
        27.6,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF6EE7B7).withValues(alpha: 0.42),
              const Color(0xFFF59E0B).withValues(alpha: 0.24),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 27.6)),
      );
    }

    final ribbonGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF282828), Color(0xFF171717)]
                : const [Color(0xFFEDEDED), Color(0xFFD6D6D6)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF10B981), Color(0xFF065F46), Color(0xFF022C22)],
          );
    final ribbonStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeJoin = StrokeJoin.round
      ..color = achieved
          ? const Color(0xFFF7C852)
          : mutedColor.withValues(alpha: 0.45);
    for (final ribbon in [_juzPairRibbonRight, _juzPairRibbonLeft]) {
      canvas.drawShadow(ribbon, shadow, 2.0, true);
      canvas.drawPath(
        ribbon,
        Paint()..shader = ribbonGrad.createShader(_bounds),
      );
      canvas.drawPath(ribbon, ribbonStroke);
    }

    canvas.drawShadow(_juzGrandFrame, shadow, 3.0, true);
    final outerFrameGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF333333), Color(0xFF1E1E1E)]
                : const [Color(0xFFF3F3F3), Color(0xFFD9D9D9)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFF8DC),
              Color(0xFFF7C852),
              Color(0xFFD97706),
              Color(0xFF92400E),
            ],
            stops: [0.0, 0.34, 0.72, 1.0],
          );
    canvas.drawPath(
      _juzGrandFrame,
      Paint()..shader = outerFrameGrad.createShader(_bounds),
    );
    canvas.drawPath(
      _juzGrandFrame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFF78350F).withValues(alpha: 0.56)
            : mutedColor.withValues(alpha: 0.48),
    );

    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2.0 + i * math.pi / 4.0;
      final tip = Offset(
        center.dx + 20.6 * math.cos(angle),
        center.dy + 20.6 * math.sin(angle),
      );
      canvas.drawCircle(
        tip,
        0.95,
        Paint()
          ..color = achieved
              ? const Color(0xFFFFFDF5)
              : mutedColor.withValues(alpha: 0.48),
      );
    }

    final discRect = Rect.fromCircle(center: center, radius: 17.5);
    final innerDiscGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF232323), Color(0xFF141414)]
                : const [Color(0xFFE7E7E7), Color(0xFFD4D4D4)],
          )
        : const RadialGradient(
            center: Alignment(-0.25, -0.35),
            radius: 1.12,
            colors: [Color(0xFF10996B), Color(0xFF065F46), Color(0xFF022C22)],
            stops: [0.0, 0.62, 1.0],
          );

    canvas.save();
    canvas.clipPath(_juzGrandInnerDisc);
    canvas.drawPath(
      _juzGrandInnerDisc,
      Paint()..shader = innerDiscGrad.createShader(discRect),
    );
    final patternPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = achieved
          ? const Color(0xFF6EE7B7).withValues(alpha: 0.16)
          : mutedColor.withValues(alpha: 0.14);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4.0;
      canvas.drawLine(
        center,
        Offset(
          center.dx + 17.5 * math.cos(angle),
          center.dy + 17.5 * math.sin(angle),
        ),
        patternPaint,
      );
    }
    canvas.drawCircle(center, 12.2, patternPaint);
    canvas.restore();

    canvas.drawPath(
      _juzGrandInnerDisc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFBEB),
                          Color(0xFFF7C852),
                          Color(0xFF92400E),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.52),
                          mutedColor.withValues(alpha: 0.30),
                        ],
                      ))
                .createShader(discRect),
    );

    _paintJuzLaurelSprigs(
      canvas,
      center: center,
      radius: 15.2,
      leafColor: achieved
          ? const Color(0xFFFDE68A).withValues(alpha: 0.85)
          : mutedColor.withValues(alpha: 0.44),
      shadowColor: achieved
          ? const Color(0xFF022C22).withValues(alpha: 0.48)
          : Colors.transparent,
    );

    _paintOpenMushaf(canvas, const Offset(26.0, 26.8));
    _paintJuzPeakPlaque(canvas);

    _drawJuzBead(
      canvas,
      const Offset(21.4, 6.2),
      1.15,
      achieved ? const Color(0xFFFFFDF5) : mutedColor.withValues(alpha: 0.50),
      achieved ? const Color(0xFF92400E) : mutedColor.withValues(alpha: 0.40),
    );
    _drawJuzBead(
      canvas,
      const Offset(30.6, 6.2),
      1.15,
      achieved ? const Color(0xFFFFFDF5) : mutedColor.withValues(alpha: 0.50),
      achieved ? const Color(0xFF92400E) : mutedColor.withValues(alpha: 0.40),
    );
    _drawJuzStarFinial(
      canvas,
      const Offset(26.0, 4.7),
      2.8,
      fill: achieved
          ? (isDark ? const Color(0xFFFFFBEB) : const Color(0xFFF59E0B))
          : mutedColor.withValues(alpha: 0.52),
      stroke: achieved
          ? const Color(0xFF92400E).withValues(alpha: 0.65)
          : mutedColor.withValues(alpha: 0.42),
    );

    if (achieved) {
      _drawJuzSparkle(
        canvas,
        const Offset(43.2, 11.4),
        2.35,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
      _drawJuzSparkle(
        canvas,
        const Offset(8.8, 12.8),
        1.75,
        haloColor: const Color(0xFF10B981),
        lightRayColor: const Color(0xFF059669),
      );
      _drawJuzSparkle(
        canvas,
        const Offset(42.4, 39.0),
        1.55,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
    }
  }

  /// Melukis ikon mushaf Al-Qur'an terbuka yang ramah, tebal, dan tajam di
  /// tengah lencana `juz_30`: sampul emas-zamrud, dua halaman gading melengkung,
  /// garis ayat halus, pita pembatas, dan bintang cahaya di atas punggung kitab.
  void _paintOpenMushaf(Canvas canvas, Offset center) {
    final cx = center.dx;
    final cy = center.dy;

    final coverPath = Path()
      ..moveTo(cx, cy - 5.4)
      ..quadraticBezierTo(cx - 6.6, cy - 8.2, cx - 12.2, cy - 5.8)
      ..lineTo(cx - 11.4, cy + 5.6)
      ..quadraticBezierTo(cx - 5.8, cy + 4.2, cx, cy + 7.2)
      ..quadraticBezierTo(cx + 5.8, cy + 4.2, cx + 11.4, cy + 5.6)
      ..lineTo(cx + 12.2, cy - 5.8)
      ..quadraticBezierTo(cx + 6.6, cy - 8.2, cx, cy - 5.4)
      ..close();

    canvas.drawPath(
      coverPath.shift(const Offset(0.0, 0.9)),
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.36 : 0.14),
    );

    final coverGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF3A3A3A), Color(0xFF232323)]
                : const [Color(0xFFDFDFDF), Color(0xFFC8C8C8)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFDE68A), Color(0xFFD97706), Color(0xFF92400E)],
          );
    canvas.drawPath(
      coverPath,
      Paint()
        ..shader = coverGrad.createShader(
          Rect.fromCenter(center: center, width: 25.0, height: 15.0),
        ),
    );
    canvas.drawPath(
      coverPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFF5C2804).withValues(alpha: 0.78)
            : mutedColor.withValues(alpha: 0.56),
    );

    final leftPage = Path()
      ..moveTo(cx, cy - 5.6)
      ..cubicTo(cx - 3.0, cy - 8.0, cx - 7.6, cy - 7.8, cx - 10.6, cy - 6.0)
      ..lineTo(cx - 10.0, cy + 3.8)
      ..cubicTo(cx - 7.0, cy + 2.4, cx - 2.8, cy + 2.8, cx, cy + 5.4)
      ..close();

    final rightPage = Path()
      ..moveTo(cx, cy - 5.6)
      ..cubicTo(cx + 3.0, cy - 8.0, cx + 7.6, cy - 7.8, cx + 10.6, cy - 6.0)
      ..lineTo(cx + 10.0, cy + 3.8)
      ..cubicTo(cx + 7.0, cy + 2.4, cx + 2.8, cy + 2.8, cx, cy + 5.4)
      ..close();

    final leftPageGrad = !achieved
        ? LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: isDark
                ? const [Color(0xFF474747), Color(0xFF313131)]
                : const [Color(0xFFFAFAFA), Color(0xFFE2E2E2)],
          )
        : const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFFFFFDF7), Color(0xFFFEF3C7)],
          );
    final rightPageGrad = !achieved
        ? LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: isDark
                ? const [Color(0xFF424242), Color(0xFF2C2C2C)]
                : const [Color(0xFFF6F6F6), Color(0xFFDCDCDC)],
          )
        : const LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [Color(0xFFFFFBEB), Color(0xFFFDE68A)],
          );

    final pageRect = Rect.fromCenter(center: center, width: 22.0, height: 14.0);
    canvas.drawPath(
      leftPage,
      Paint()..shader = leftPageGrad.createShader(pageRect),
    );
    canvas.drawPath(
      rightPage,
      Paint()..shader = rightPageGrad.createShader(pageRect),
    );

    final pageBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.72
      ..strokeJoin = StrokeJoin.round
      ..color = achieved
          ? const Color(0xFFB45309).withValues(alpha: 0.72)
          : mutedColor.withValues(alpha: 0.55);
    canvas.drawPath(leftPage, pageBorder);
    canvas.drawPath(rightPage, pageBorder);

    final textLinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.72
      ..strokeCap = StrokeCap.round
      ..color = achieved
          ? const Color(0xFF065F46).withValues(alpha: 0.55)
          : mutedColor.withValues(alpha: 0.44);

    for (var row = 0; row < 3; row++) {
      final dy = -3.4 + row * 2.55;
      canvas.drawPath(
        Path()
          ..moveTo(cx - 8.1, cy + dy)
          ..quadraticBezierTo(cx - 5.2, cy + dy - 0.8, cx - 2.3, cy + dy + 0.3),
        textLinePaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(cx + 2.3, cy + dy + 0.3)
          ..quadraticBezierTo(cx + 5.2, cy + dy - 0.8, cx + 8.1, cy + dy),
        textLinePaint,
      );
    }

    canvas.drawLine(
      Offset(cx, cy - 5.6),
      Offset(cx, cy + 5.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = achieved
            ? const Color(0xFF92400E).withValues(alpha: 0.82)
            : mutedColor.withValues(alpha: 0.62),
    );

    final bookmark = Path()
      ..moveTo(cx - 1.25, cy + 5.0)
      ..lineTo(cx + 1.25, cy + 5.0)
      ..lineTo(cx + 1.25, cy + 9.4)
      ..lineTo(cx, cy + 8.2)
      ..lineTo(cx - 1.25, cy + 9.4)
      ..close();
    canvas.drawPath(
      bookmark,
      Paint()
        ..color = achieved
            ? const Color(0xFFF59E0B)
            : mutedColor.withValues(alpha: 0.55),
    );
    canvas.drawPath(
      bookmark,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.45
        ..color = achieved
            ? const Color(0xFFFFFDF5).withValues(alpha: 0.85)
            : mutedColor.withValues(alpha: 0.40),
    );

    _drawJuzStarFinial(
      canvas,
      Offset(cx, cy - 10.6),
      2.05,
      fill: achieved
          ? const Color(0xFFFFFDF5)
          : mutedColor.withValues(alpha: 0.56),
      stroke: achieved
          ? const Color(0xFFD97706).withValues(alpha: 0.65)
          : mutedColor.withValues(alpha: 0.38),
    );
  }

  /// Melukis ikon mushaf terbuka mungil untuk hiasan atas pada lencana level 3 (10 juz).
  void _paintMiniOpenMushaf(Canvas canvas, Offset center) {
    final cx = center.dx;
    final cy = center.dy;
    final pageFill = achieved
        ? const Color(0xFFF0F9FF)
        : mutedColor.withValues(alpha: 0.52);
    final pageStroke = achieved
        ? const Color(0xFF0A2337).withValues(alpha: 0.68)
        : mutedColor.withValues(alpha: 0.42);

    final left = Path()
      ..moveTo(cx, cy - 1.8)
      ..quadraticBezierTo(cx - 3.2, cy - 3.6, cx - 6.2, cy - 2.0)
      ..lineTo(cx - 5.8, cy + 2.6)
      ..quadraticBezierTo(cx - 3.0, cy + 1.5, cx, cy + 3.1)
      ..close();
    final right = Path()
      ..moveTo(cx, cy - 1.8)
      ..quadraticBezierTo(cx + 3.2, cy - 3.6, cx + 6.2, cy - 2.0)
      ..lineTo(cx + 5.8, cy + 2.6)
      ..quadraticBezierTo(cx + 3.0, cy + 1.5, cx, cy + 3.1)
      ..close();

    final fillPaint = Paint()..color = pageFill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65
      ..strokeJoin = StrokeJoin.round
      ..color = pageStroke;
    canvas.drawPath(left, fillPaint);
    canvas.drawPath(right, fillPaint);
    canvas.drawPath(left, strokePaint);
    canvas.drawPath(right, strokePaint);
  }

  /// Melukis plak angka 30 bernuansa zamrud gelap berbingkai emas 24K pada
  /// lencana puncak `juz_30` agar angka 30 terbaca kontras di ukuran 48–64 px.
  void _paintJuzPeakPlaque(Canvas canvas) {
    const center = Offset(26.0, 44.5);
    final plaqueRect = Rect.fromCenter(
      center: center,
      width: 27.0,
      height: 10.6,
    );
    final plaqueRRect = RRect.fromRectAndRadius(
      plaqueRect,
      const Radius.circular(5.3),
    );

    canvas.drawRRect(
      plaqueRRect.shift(const Offset(0.0, 0.85)),
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.36 : 0.14),
    );

    final fillGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF282828), Color(0xFF1A1A1A)]
                : const [Color(0xFFF3F3F3), Color(0xFFE0E0E0)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF065F46), Color(0xFF022C22)],
          );

    final borderGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              mutedColor.withValues(alpha: 0.55),
              mutedColor.withValues(alpha: 0.32),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFBEB), Color(0xFFF7C852), Color(0xFFB45309)],
          );

    canvas.drawRRect(
      plaqueRRect,
      Paint()..shader = fillGradient.createShader(plaqueRect),
    );
    canvas.drawRRect(
      plaqueRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = borderGradient.createShader(plaqueRect),
    );

    final rivetColor = achieved
        ? const Color(0xFFFDE68A)
        : mutedColor.withValues(alpha: 0.45);
    canvas.drawCircle(
      const Offset(15.2, 44.5),
      0.85,
      Paint()..color = rivetColor,
    );
    canvas.drawCircle(
      const Offset(36.8, 44.5),
      0.85,
      Paint()..color = rivetColor,
    );
  }

  /// Melukis sepasang ranting laurel mungil di tepi bawah-samping medali Juz
  /// tingkat atas (level 6 dan 7).
  void _paintJuzLaurelSprigs(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color leafColor,
    required Color shadowColor,
  }) {
    for (final side in const [-1.0, 1.0]) {
      final stem = Path();
      const steps = 14;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final a = math.pi / 2.0 + side * (0.48 + t * 0.96);
        final px = center.dx + radius * math.cos(a);
        final py = center.dy + radius * math.sin(a);
        if (i == 0) {
          stem.moveTo(px, py);
        } else {
          stem.lineTo(px, py);
        }
      }
      if (achieved) {
        canvas.drawPath(
          stem.shift(const Offset(0.0, 0.4)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.75
            ..strokeCap = StrokeCap.round
            ..color = shadowColor,
        );
      }
      canvas.drawPath(
        stem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.72
          ..strokeCap = StrokeCap.round
          ..color = leafColor,
      );

      for (var k = 0; k < 3; k++) {
        final t = (k + 0.55) / 3.0;
        final a = math.pi / 2.0 + side * (0.48 + t * 0.96);
        final bx = center.dx + radius * math.cos(a);
        final by = center.dy + radius * math.sin(a);
        final tangent = a + side * (math.pi / 2.0) - side * 0.36;
        final tx = bx + 2.6 * math.cos(tangent);
        final ty = by + 2.6 * math.sin(tangent);
        final cx1 = bx + 1.45 * math.cos(tangent - side * 0.55);
        final cy1 = by + 1.45 * math.sin(tangent - side * 0.55);
        final cx2 = bx + 1.45 * math.cos(tangent + side * 0.55);
        final cy2 = by + 1.45 * math.sin(tangent + side * 0.55);
        final leaf = Path()
          ..moveTo(bx, by)
          ..quadraticBezierTo(cx1, cy1, tx, ty)
          ..quadraticBezierTo(cx2, cy2, bx, by)
          ..close();
        if (achieved) {
          canvas.drawPath(
            leaf.shift(const Offset(0.0, 0.4)),
            Paint()..color = shadowColor,
          );
        }
        canvas.drawPath(leaf, Paint()..color = leafColor);
      }
    }
  }

  /// Melukis mutiara/manik kecil berbingkai halus untuk ornamen keluarga Juz.
  void _drawJuzBead(
    Canvas canvas,
    Offset center,
    double radius,
    Color fill,
    Color stroke,
  ) {
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..color = stroke,
    );
  }

  /// Melukis bintang 4-sudut puncak untuk mahkota hias keluarga Juz.
  void _drawJuzStarFinial(
    Canvas canvas,
    Offset center,
    double outerR, {
    required Color fill,
    required Color stroke,
  }) {
    final star = _buildKetupatStar(center, outerR, outerR * 0.37);
    canvas.drawPath(star, Paint()..color = fill);
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.55
        ..strokeJoin = StrokeJoin.round
        ..color = stroke,
    );
    if (achieved) {
      canvas.drawCircle(
        center,
        outerR * 0.25,
        Paint()..color = const Color(0xFFFFFDF5),
      );
    }
  }

  /// Melukis kilau bintang 4-sudut keluarga Juz yang adaptif di tema terang dan gelap.
  void _drawJuzSparkle(
    Canvas canvas,
    Offset center,
    double r, {
    required Color haloColor,
    required Color lightRayColor,
  }) {
    final rayColor = isDark
        ? Colors.white.withValues(alpha: 0.95)
        : lightRayColor;
    canvas.drawCircle(
      center,
      r * 1.15,
      Paint()
        ..shader = RadialGradient(
          colors: [
            haloColor.withValues(alpha: isDark ? 0.50 : 0.32),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.15)),
    );
    final rayPath = Path()
      ..moveTo(center.dx, center.dy - r * 1.55)
      ..lineTo(center.dx + r * 0.28, center.dy)
      ..lineTo(center.dx, center.dy + r * 1.55)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close()
      ..moveTo(center.dx - r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.28)
      ..lineTo(center.dx + r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy - r * 0.28)
      ..close();
    canvas.drawPath(rayPath, Paint()..color = rayColor);
    canvas.drawCircle(
      center,
      r * 0.34,
      Paint()..color = const Color(0xFFFFFDF5),
    );
  }

  /// Membangun siluet kartu jadwal membulat dasar untuk tahap awal keluarga Activity (level 1–4).
  static Path _buildActivityCardRounded() => Path()
    ..addRRect(
      RRect.fromLTRBR(7.2, 10.6, 44.8, 52.2, const Radius.circular(7.2)),
    );

  /// Membangun siluet papan jadwal bersudut serong (*chamfered*) untuk level 5 (75 jadwal).
  static Path _buildActivityCardChamfered() {
    const l = 7.0;
    const r = 45.0;
    const t = 10.6;
    const b = 52.6;
    const c = 5.6;
    return Path()
      ..moveTo(l + c, t)
      ..lineTo(r - c, t)
      ..lineTo(r, t + c)
      ..lineTo(r, b - c)
      ..lineTo(r - c, b)
      ..lineTo(l + c, b)
      ..lineTo(l, b - c)
      ..lineTo(l, t + c)
      ..close();
  }

  /// Membangun siluet folio jadwal berkubah halus di bagian atas untuk level 6 (100) dan 12 (500).
  static Path _buildActivityFolioArched() => Path()
    ..moveTo(7.0, 14.2)
    ..cubicTo(12.2, 8.8, 19.2, 7.6, 26.0, 7.6)
    ..cubicTo(32.8, 7.6, 39.8, 8.8, 45.0, 14.2)
    ..lineTo(45.0, 46.8)
    ..quadraticBezierTo(45.0, 52.8, 39.0, 52.8)
    ..lineTo(13.0, 52.8)
    ..quadraticBezierTo(7.0, 52.8, 7.0, 46.8)
    ..close();

  /// Membangun siluet plak jadwal berlekuk pinggang (*notched*) untuk level 7 (150) dan 11 (400).
  static Path _buildActivityPlaqueNotched() => Path()
    ..moveTo(12.2, 9.6)
    ..quadraticBezierTo(26.0, 6.8, 39.8, 9.6)
    ..quadraticBezierTo(44.4, 10.6, 44.4, 15.6)
    ..lineTo(44.4, 24.4)
    ..quadraticBezierTo(41.2, 30.8, 44.4, 37.2)
    ..lineTo(44.4, 46.4)
    ..quadraticBezierTo(44.4, 52.4, 38.4, 52.4)
    ..quadraticBezierTo(26.0, 54.6, 13.6, 52.4)
    ..quadraticBezierTo(7.6, 52.4, 7.6, 46.4)
    ..lineTo(7.6, 37.2)
    ..quadraticBezierTo(10.8, 30.8, 7.6, 24.4)
    ..lineTo(7.6, 15.6)
    ..quadraticBezierTo(7.6, 10.6, 12.2, 9.6)
    ..close();

  /// Membangun siluet buku jadwal berjilid spiral yang lebar untuk level 8 (200 jadwal).
  static Path _buildActivityLedgerSpiral() => Path()
    ..addRRect(
      RRect.fromLTRBR(6.4, 11.4, 45.6, 52.0, const Radius.circular(5.6)),
    );

  /// Membangun siluet folio jadwal berlekuk bahu lembut (*scalloped*) untuk level 9 (250) dan 15 (800).
  static Path _buildActivityFolioScalloped() => Path()
    ..moveTo(26.0, 7.0)
    ..cubicTo(31.2, 7.0, 34.4, 9.6, 38.6, 10.0)
    ..cubicTo(42.8, 10.4, 45.2, 13.4, 45.2, 17.8)
    ..lineTo(45.2, 44.8)
    ..cubicTo(45.2, 49.4, 42.2, 52.4, 37.2, 52.8)
    ..quadraticBezierTo(26.0, 54.6, 14.8, 52.8)
    ..cubicTo(9.8, 52.4, 6.8, 49.4, 6.8, 44.8)
    ..lineTo(6.8, 17.8)
    ..cubicTo(6.8, 13.4, 9.2, 10.4, 13.4, 10.0)
    ..cubicTo(17.6, 9.6, 20.8, 7.0, 26.0, 7.0)
    ..close();

  /// Membangun siluet papan kitab jadwal bersudut kuping (*flared bookplate*) untuk level 10, 14, dan 16.
  static Path _buildActivityGrandTablet() => Path()
    ..moveTo(26.0, 6.8)
    ..cubicTo(30.4, 6.8, 33.4, 9.2, 37.2, 9.8)
    ..lineTo(42.0, 9.8)
    ..quadraticBezierTo(45.6, 10.2, 45.6, 14.2)
    ..cubicTo(44.2, 23.0, 44.2, 38.0, 45.6, 46.8)
    ..quadraticBezierTo(45.6, 51.6, 40.8, 52.2)
    ..quadraticBezierTo(26.0, 54.8, 11.2, 52.2)
    ..quadraticBezierTo(6.4, 51.6, 6.4, 46.8)
    ..cubicTo(7.8, 38.0, 7.8, 23.0, 6.4, 14.2)
    ..quadraticBezierTo(6.4, 10.2, 10.0, 9.8)
    ..lineTo(14.8, 9.8)
    ..cubicTo(18.6, 9.2, 21.6, 6.8, 26.0, 6.8)
    ..close();

  /// Membangun siluet kitab jadwal berbahu bertingkat (*stepped ledger*) untuk level 13 (600 jadwal).
  static Path _buildActivitySteppedLedger() => Path()
    ..moveTo(15.2, 8.2)
    ..lineTo(36.8, 8.2)
    ..quadraticBezierTo(39.4, 8.2, 40.2, 11.4)
    ..lineTo(42.6, 12.2)
    ..quadraticBezierTo(45.4, 13.0, 45.4, 16.2)
    ..lineTo(45.4, 46.4)
    ..quadraticBezierTo(45.4, 50.6, 41.4, 51.6)
    ..lineTo(37.4, 53.2)
    ..lineTo(14.6, 53.2)
    ..lineTo(10.6, 51.6)
    ..quadraticBezierTo(6.6, 50.6, 6.6, 46.4)
    ..lineTo(6.6, 16.2)
    ..quadraticBezierTo(6.6, 13.0, 9.4, 12.2)
    ..lineTo(11.8, 11.4)
    ..quadraticBezierTo(12.6, 8.2, 15.2, 8.2)
    ..close();

  /// Membangun bingkai kitab jadwal agung bersudut berlekuk untuk puncak `activity_1000` (level 17).
  static Path _buildActivityPeakBookplate() => Path()
    ..moveTo(26.0, 6.8)
    ..cubicTo(31.4, 6.8, 35.0, 8.8, 39.4, 9.2)
    ..quadraticBezierTo(43.2, 9.6, 44.2, 13.0)
    ..quadraticBezierTo(47.2, 14.6, 47.2, 18.6)
    ..lineTo(47.2, 39.8)
    ..quadraticBezierTo(47.2, 44.2, 43.4, 45.6)
    ..quadraticBezierTo(41.8, 49.6, 37.6, 50.6)
    ..quadraticBezierTo(26.0, 53.2, 14.4, 50.6)
    ..quadraticBezierTo(10.2, 49.6, 8.6, 45.6)
    ..quadraticBezierTo(4.8, 44.2, 4.8, 39.8)
    ..lineTo(4.8, 18.6)
    ..quadraticBezierTo(4.8, 14.6, 7.8, 13.0)
    ..quadraticBezierTo(8.8, 9.6, 12.6, 9.2)
    ..cubicTo(17.0, 8.8, 20.6, 6.8, 26.0, 6.8)
    ..close();

  /// Membangun pita pembatas jadwal menggantung di sisi kiri atau kanan bawah lencana Activity.
  static Path _buildActivityRibbon({required double side}) {
    final xTop = 26.0 + side * 8.6;
    final xOuter = 26.0 + side * 14.8;
    final xInner = 26.0 + side * 6.8;
    final xNotch = 26.0 + side * 10.6;
    return Path()
      ..moveTo(xTop, 45.6)
      ..lineTo(xOuter, 47.4)
      ..lineTo(xOuter + side * 1.4, 57.8)
      ..lineTo(xNotch, 55.2)
      ..lineTo(xInner, 58.2)
      ..lineTo(xInner + side * 0.4, 46.2)
      ..close();
  }

  /// Membangun sepasang sayap halaman melengkung di belakang folio untuk level 15 (800 jadwal).
  static Path _buildActivityPageWing({required double side}) {
    final xBase = 26.0 + side * 17.5;
    final xTip = 26.0 + side * 24.4;
    final xMid = 26.0 + side * 23.0;
    return Path()
      ..moveTo(xBase, 19.6)
      ..cubicTo(xBase + side * 3.8, 17.2, xTip, 18.2, xTip, 22.8)
      ..cubicTo(xMid, 27.6, xMid + side * 0.8, 32.8, xBase + side * 4.8, 37.6)
      ..cubicTo(xBase + side * 2.4, 39.4, xBase + side * 0.6, 38.2, xBase, 35.8)
      ..close();
  }

  /// Memilih siluet badan kartu/kitab jadwal sesuai tingkat keluarga Activity (1–16).
  Path _activityBodyPath(int level) => switch (level) {
    1 || 2 || 3 || 4 => _activityCardRounded,
    5 => _activityCardChamfered,
    6 || 12 => _activityFolioArched,
    7 || 11 => _activityPlaqueNotched,
    8 => _activityLedgerSpiral,
    9 || 15 => _activityFolioScalloped,
    13 => _activitySteppedLedger,
    _ => _activityGrandTablet,
  };

  /// Melukis seluruh lencana keluarga Activity (1–1000 jadwal) dengan identitas
  /// visual lembar hingga kitab jadwal tilawah yang ornamennya tumbuh tiap tingkat.
  void _paintActivityBadge(Canvas canvas) {
    final level = (activityLevel ?? 1).clamp(1, 17);
    if (level == 17) {
      _paintActivityPeak(canvas);
      return;
    }

    _paintActivityBackLayer(canvas, level);

    final bodyPath = _activityBodyPath(level);
    canvas.drawShadow(bodyPath, shadow, level >= 12 ? 3.0 : 2.5, true);
    _paintActivityBodySurface(canvas, bodyPath, level);
    _paintActivityBinderRings(canvas, level);
    _paintActivityOrnaments(canvas, level);
  }

  /// Melukis elemen belakang badan kartu jadwal: aura tingkat atas, sinar latar
  /// level 16, sayap halaman level 15, pita pembatas, tab indeks samping, dan
  /// tumpukan lembar kertas yang mengintip di bawah kartu.
  void _paintActivityBackLayer(Canvas canvas, int level) {
    if (achieved && level >= 9) {
      const auraCenter = Offset(26.0, 31.0);
      final auraRadius = level >= 12 ? 27.2 : (level == 11 ? 26.2 : 24.8);
      final innerColor = level >= 12
          ? const Color(0xFFFDE68A).withValues(alpha: 0.46)
          : level == 11
          ? const Color(0xFF6EE7B7).withValues(alpha: 0.40)
          : const Color(0xFFD3B072).withValues(alpha: 0.30);
      final midColor = level >= 12
          ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
          : level == 11
          ? const Color(0xFF10B981).withValues(alpha: 0.14)
          : const Color(0xFF9F1239).withValues(alpha: 0.10);
      canvas.drawCircle(
        auraCenter,
        auraRadius,
        Paint()
          ..shader =
              RadialGradient(
                colors: [innerColor, midColor, Colors.transparent],
                stops: const [0.0, 0.56, 1.0],
              ).createShader(
                Rect.fromCircle(center: auraCenter, radius: auraRadius),
              ),
      );
    }

    if (level == 16) {
      const rayCenter = Offset(26.0, 30.5);
      final rayPaint = Paint()
        ..color = achieved
            ? const Color(0xFFFDE68A).withValues(alpha: isDark ? 0.46 : 0.62)
            : mutedColor.withValues(alpha: 0.24);
      for (var i = 0; i < 12; i++) {
        final angle = i * math.pi / 6.0;
        final innerR = 17.0;
        final outerR = i.isEven ? 25.0 : 22.8;
        final ray = Path()
          ..moveTo(
            rayCenter.dx + innerR * math.cos(angle - 0.11),
            rayCenter.dy + innerR * math.sin(angle - 0.11),
          )
          ..lineTo(
            rayCenter.dx + outerR * math.cos(angle),
            rayCenter.dy + outerR * math.sin(angle),
          )
          ..lineTo(
            rayCenter.dx + innerR * math.cos(angle + 0.11),
            rayCenter.dy + innerR * math.sin(angle + 0.11),
          )
          ..close();
        canvas.drawPath(ray, rayPaint);
      }
    }

    if (level == 15) {
      final wingGrad = !achieved
          ? LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFF343434), Color(0xFF1F1F1F)]
                  : const [Color(0xFFF0F0F0), Color(0xFFD6D6D6)],
            )
          : const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF8DC), Color(0xFFF7C852), Color(0xFFB45309)],
            );
      final wingStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFF78350F).withValues(alpha: 0.62)
            : mutedColor.withValues(alpha: 0.44);
      for (final wing in [_activityWingLeft, _activityWingRight]) {
        canvas.drawShadow(wing, shadow, 1.6, true);
        canvas.drawPath(wing, Paint()..shader = wingGrad.createShader(_bounds));
        canvas.drawPath(wing, wingStroke);
      }
    }

    if (level == 9 || level == 10 || level == 14 || level == 16) {
      final ribbonGrad = !achieved
          ? LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFF2A2A2A), Color(0xFF191919)]
                  : const [Color(0xFFEFEFEF), Color(0xFFD7D7D7)],
            )
          : level <= 10
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF9F2B52), Color(0xFF4C1125)],
            )
          : const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF10B981), Color(0xFF065F46), Color(0xFF022C22)],
            );
      final ribbonStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round
        ..color = !achieved
            ? mutedColor.withValues(alpha: 0.44)
            : level <= 10
            ? TrophyPalette.epicRim.withValues(alpha: 0.82)
            : const Color(0xFFF7C852).withValues(alpha: 0.88);
      final ribbons = level == 9
          ? [_activityRibbonLeft]
          : [_activityRibbonLeft, _activityRibbonRight];
      for (final ribbon in ribbons) {
        canvas.drawShadow(ribbon, shadow, 1.8, true);
        canvas.drawPath(
          ribbon,
          Paint()..shader = ribbonGrad.createShader(_bounds),
        );
        canvas.drawPath(ribbon, ribbonStroke);
      }
    }

    if (level == 4 || level == 5 || level == 7 || level == 13) {
      final tabFill = !achieved
          ? (isDark ? const Color(0xFF2B2B2B) : const Color(0xFFE5E5E5))
          : switch (level) {
              4 || 5 => const Color(0xFF64748B),
              7 => const Color(0xFF2563EB),
              _ => const Color(0xFF059669),
            };
      final tabBorder = !achieved
          ? mutedColor.withValues(alpha: 0.42)
          : level == 13
          ? const Color(0xFFFDE68A)
          : Colors.white.withValues(alpha: 0.65);

      void drawTab({required bool rightSide, required double yTop}) {
        final rect = rightSide
            ? RRect.fromLTRBAndCorners(
                43.0,
                yTop,
                48.6,
                yTop + 8.8,
                topRight: const Radius.circular(2.8),
                bottomRight: const Radius.circular(2.8),
              )
            : RRect.fromLTRBAndCorners(
                3.4,
                yTop,
                9.0,
                yTop + 8.8,
                topLeft: const Radius.circular(2.8),
                bottomLeft: const Radius.circular(2.8),
              );
        canvas.drawRRect(rect, Paint()..color = tabFill);
        canvas.drawRRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.85
            ..color = tabBorder,
        );
      }

      drawTab(rightSide: true, yTop: level == 7 ? 17.0 : 22.8);
      if (level == 5 || level == 7 || level == 13) {
        drawTab(rightSide: false, yTop: level == 7 ? 36.2 : 22.8);
      }
    }

    if (level == 3 || level == 4 || level == 5 || level == 8) {
      final stackCount = level == 5 ? 2 : 1;
      for (var s = stackCount; s >= 1; s--) {
        final dy = s * 2.1;
        final insetX = s * 1.4;
        final sheet = RRect.fromLTRBR(
          7.6 + insetX,
          44.0 + dy,
          44.4 - insetX,
          52.4 + dy,
          const Radius.circular(4.8),
        );
        canvas.drawRRect(
          sheet,
          Paint()
            ..color = !achieved
                ? (isDark ? const Color(0xFF242424) : const Color(0xFFDFDFDF))
                : level == 8
                ? const Color(0xFF93C5FD).withValues(alpha: 0.65)
                : const Color(0xFF94A3B8).withValues(alpha: 0.62),
        );
        canvas.drawRRect(
          sheet,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.85
            ..color = !achieved
                ? mutedColor.withValues(alpha: 0.42)
                : Colors.white.withValues(alpha: 0.55),
        );
      }
    }
  }

  /// Melukis permukaan kartu/kitab jadwal: gradasi tier, pita kepala jadwal,
  /// tekstur titik kalender/garis jadwal halus, sudut lipat level 2, kilau
  /// kubah, bayangan tepi, dan bingkai logam bertingkat.
  void _paintActivityBodySurface(Canvas canvas, Path bodyPath, int level) {
    final isLegendary = level >= 12;
    final fillShader = (achieved && isLegendary)
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFF3C4),
              Color(0xFFF5B935),
              Color(0xFFD47B0A),
              Color(0xFF8C4303),
            ],
            stops: [0.0, 0.30, 0.70, 1.0],
          ).createShader(_bounds)
        : base.createShader(_bounds);
    canvas.drawPath(bodyPath, Paint()..shader = fillShader);

    canvas.save();
    canvas.clipPath(bodyPath);

    final headerBottom = level >= 9 ? 20.6 : 19.6;
    final headerRect = Rect.fromLTWH(0.0, 5.0, 52.0, headerBottom - 5.0);
    final headerColor = !achieved
        ? (isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.06))
        : isLegendary
        ? const Color(0xFF78350F).withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.14);
    canvas.drawRect(headerRect, Paint()..color = headerColor);

    canvas.drawLine(
      Offset(5.0, headerBottom),
      Offset(47.0, headerBottom),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = !achieved
            ? mutedColor.withValues(alpha: 0.28)
            : isLegendary
            ? const Color(0xFFFFFBEB).withValues(alpha: 0.55)
            : Colors.white.withValues(alpha: 0.28),
    );

    if (level == 6 || level == 11) {
      final dotColor = achieved
          ? Colors.white.withValues(alpha: 0.14)
          : mutedColor.withValues(alpha: 0.14);
      final dotPaint = Paint()..color = dotColor;
      for (var row = 0; row < 3; row++) {
        for (var col = 0; col < 4; col++) {
          canvas.drawCircle(
            Offset(14.0 + col * 8.0, 25.0 + row * 8.0),
            0.85,
            dotPaint,
          );
        }
      }
    } else if (level == 7 || level == 9 || level == 13 || level == 14) {
      final rulePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.55
        ..color = achieved
            ? Colors.white.withValues(alpha: isLegendary ? 0.20 : 0.12)
            : mutedColor.withValues(alpha: 0.14);
      for (var y = 26.5; y <= 46.5; y += 6.5) {
        canvas.drawLine(Offset(11.0, y), Offset(41.0, y), rulePaint);
      }
    }

    if (achieved && isLegendary) {
      canvas.drawRRect(
        RRect.fromLTRBR(11.2, 23.0, 40.8, 46.6, const Radius.circular(5.2)),
        Paint()..color = const Color(0xFF78350F).withValues(alpha: 0.22),
      );
    }

    canvas.drawCircle(
      const Offset(18.5, 20.0),
      19.0,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(
                  alpha: achieved ? 0.22 : (isDark ? 0.05 : 0.24),
                ),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(18.5, 20.0), radius: 19.0),
            ),
    );

    canvas.drawRect(
      _shadeBounds,
      Paint()..shader = shade.createShader(_shadeBounds),
    );
    canvas.drawRect(
      _insetBounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [inset, Colors.transparent],
        ).createShader(_insetBounds),
    );

    if (level == 2) {
      final fold = Path()
        ..moveTo(37.6, 52.2)
        ..lineTo(37.6, 45.4)
        ..lineTo(44.8, 45.4)
        ..close();
      canvas.drawPath(
        fold,
        Paint()
          ..color = achieved
              ? Colors.white.withValues(alpha: 0.34)
              : mutedColor.withValues(alpha: 0.26),
      );
      canvas.drawPath(
        Path()
          ..moveTo(37.6, 52.2)
          ..lineTo(37.6, 45.4)
          ..lineTo(44.8, 45.4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..color = achieved
              ? Colors.white.withValues(alpha: 0.60)
              : mutedColor.withValues(alpha: 0.40),
      );
    }

    if (achieved && isLegendary) {
      canvas.drawRect(
        _bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.4, -1.4),
            end: Alignment(1.4, 1.4),
            colors: [
              Colors.transparent,
              Color(0x58FFFFFF),
              Color(0x14FFFFFF),
              Colors.transparent,
            ],
            stops: [0.22, 0.44, 0.54, 0.72],
          ).createShader(_bounds),
      );
    }

    canvas.restore();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLegendary ? 1.65 : 1.5
        ..strokeJoin = StrokeJoin.round
        ..shader = rim.createShader(_bounds),
    );

    final innerOutline = _scaledOutline(bodyPath, 0.85);
    canvas.drawPath(
      innerOutline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = level >= 8 ? 0.95 : 0.75
        ..strokeJoin = StrokeJoin.round
        ..color = !achieved
            ? mutedColor.withValues(alpha: 0.28)
            : isLegendary
            ? const Color(0xFFFFFBEB).withValues(alpha: 0.58)
            : level == 11
            ? TrophyPalette.mythicRim.withValues(alpha: 0.68)
            : level >= 9
            ? TrophyPalette.epicRim.withValues(alpha: 0.70)
            : line,
    );
  }

  /// Melukis cincin pengikat kalender/jadwal di puncak kartu sesuai tingkat
  /// (1 cincin untuk awal, 2–3 cincin menengah, hingga 4 jilid spiral penuh).
  void _paintActivityBinderRings(Canvas canvas, int level) {
    final ringXs = switch (level) {
      1 => const [26.0],
      2 || 3 || 6 || 11 || 12 => const [16.8, 35.2],
      4 || 5 || 14 => const [15.4, 26.0, 36.6],
      8 || 16 => const [13.2, 21.7, 30.3, 38.8],
      _ => const <double>[],
    };
    if (ringXs.isEmpty) return;

    final isLegendary = level >= 12;
    final topY = (level == 6 || level == 12 || level == 14 || level == 16)
        ? 5.8
        : 6.8;
    final ringHeight = 7.0;
    final ringWidth = ringXs.length >= 4 ? 3.2 : 3.8;

    final fillGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF424242), Color(0xFF262626)]
                : const [Color(0xFFF5F5F5), Color(0xFFD0D0D0)],
          )
        : isLegendary
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFBEB), Color(0xFFF7C852), Color(0xFFB45309)],
          )
        : level == 11
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFD1FAE5), Color(0xFF34D399), Color(0xFF065F46)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFE2E8F0), Color(0xFF94A3B8)],
          );

    final strokeColor = !achieved
        ? mutedColor.withValues(alpha: 0.48)
        : isLegendary
        ? const Color(0xFF78350F).withValues(alpha: 0.72)
        : const Color(0xFF1E293B).withValues(alpha: 0.56);

    for (final x in ringXs) {
      final holeCenter = Offset(x, topY + ringHeight + 0.6);
      canvas.drawCircle(
        holeCenter,
        1.55,
        Paint()
          ..color = achieved
              ? Colors.black.withValues(alpha: 0.34)
              : mutedColor.withValues(alpha: 0.32),
      );
      final ringRect = Rect.fromCenter(
        center: Offset(x, topY + ringHeight / 2.0),
        width: ringWidth,
        height: ringHeight,
      );
      final ringRRect = RRect.fromRectAndRadius(
        ringRect,
        Radius.circular(ringWidth / 2.0),
      );
      canvas.drawRRect(
        ringRRect,
        Paint()..shader = fillGrad.createShader(ringRect),
      );
      canvas.drawRRect(
        ringRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..color = strokeColor,
      );
    }
  }

  /// Melukis ornamen pembeda khusus tiap tingkat keluarga Activity (level 1–16)
  /// sehingga tidak ada dua lencana jadwal yang kembar bentuk maupun hiasannya.
  void _paintActivityOrnaments(Canvas canvas, int level) {
    final accentFill = !achieved
        ? mutedColor.withValues(alpha: 0.52)
        : switch (level) {
            <= 5 => const Color(0xFFF1F5F9),
            <= 8 => const Color(0xFFE0F2FE),
            <= 10 => const Color(0xFFFDE68A),
            11 => const Color(0xFFA7F3D0),
            _ => const Color(0xFFFFFDF5),
          };
    final accentStroke = !achieved
        ? mutedColor.withValues(alpha: 0.44)
        : switch (level) {
            <= 5 => const Color(0xFF334155),
            <= 8 => const Color(0xFF0A2337),
            <= 10 => const Color(0xFF58142B),
            11 => const Color(0xFF022C22),
            _ => const Color(0xFF78350F),
          };
    final emeraldSealFill = achieved
        ? const Color(0xFF059669)
        : (isDark ? const Color(0xFF323232) : const Color(0xFFE0E0E0));
    final emeraldSealStroke = achieved
        ? const Color(0xFFFFFBEB)
        : mutedColor.withValues(alpha: 0.52);

    switch (level) {
      case 1:
        _drawActivityCheckGlyph(
          canvas,
          const Offset(38.2, 15.2),
          1.0,
          achieved
              ? Colors.white.withValues(alpha: 0.78)
              : mutedColor.withValues(alpha: 0.48),
          strokeWidth: 1.2,
        );
      case 2:
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(
            Offset(22.4 + i * 3.6, 15.6),
            0.95,
            Paint()
              ..color = accentFill.withValues(alpha: achieved ? 0.80 : 0.45),
          );
        }
      case 3:
        _drawActivityCheckGlyph(
          canvas,
          const Offset(26.0, 16.0),
          1.25,
          achieved
              ? const Color(0xFFF8FAFC)
              : mutedColor.withValues(alpha: 0.54),
          strokeWidth: 1.45,
        );
      case 4:
        for (final pos in const [Offset(11.4, 48.2), Offset(40.6, 48.2)]) {
          _drawJuzBead(canvas, pos, 1.25, accentFill, accentStroke);
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: const Offset(26.0, 16.2),
              width: 11.2,
              height: 4.4,
            ),
            const Radius.circular(2.2),
          ),
          Paint()
            ..color = achieved
                ? Colors.white.withValues(alpha: 0.22)
                : mutedColor.withValues(alpha: 0.20),
        );
        _drawActivityCheckGlyph(
          canvas,
          const Offset(26.0, 16.2),
          0.92,
          achieved
              ? const Color(0xFFF8FAFC)
              : mutedColor.withValues(alpha: 0.52),
          strokeWidth: 1.2,
        );
      case 5:
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 16.2),
          4.1,
          fill: achieved
              ? const Color(0xFF475569)
              : (isDark ? const Color(0xFF333333) : const Color(0xFFE2E2E2)),
          stroke: accentFill,
          checkColor: achieved ? Colors.white : mutedColor,
        );
      case 6:
        _drawActivityCheckSeal(
          canvas,
          const Offset(41.2, 46.6),
          4.5,
          fill: achieved
              ? const Color(0xFF0284C7)
              : (isDark ? const Color(0xFF323232) : const Color(0xFFE0E0E0)),
          stroke: accentFill,
          checkColor: achieved ? Colors.white : mutedColor,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.2, 12.6),
            1.7,
            haloColor: const Color(0xFF38BDF8),
            lightRayColor: const Color(0xFF0369A1),
          );
        }
      case 7:
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 12.0),
          4.6,
          fill: achieved
              ? const Color(0xFF0369A1)
              : (isDark ? const Color(0xFF323232) : const Color(0xFFE0E0E0)),
          stroke: accentFill,
          checkColor: achieved ? Colors.white : mutedColor,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(16.6, 12.2),
          1.75,
          fill: accentFill,
          stroke: accentStroke,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(35.4, 12.2),
          1.75,
          fill: accentFill,
          stroke: accentStroke,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.0, 11.4),
            1.8,
            haloColor: const Color(0xFF38BDF8),
            lightRayColor: const Color(0xFF0369A1),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.8, 13.0),
            1.35,
            haloColor: const Color(0xFF38BDF8),
            lightRayColor: const Color(0xFF0369A1),
          );
        }
      case 8:
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 49.4),
          4.5,
          fill: achieved
              ? const Color(0xFF0284C7)
              : (isDark ? const Color(0xFF323232) : const Color(0xFFE0E0E0)),
          stroke: accentFill,
          checkColor: achieved ? Colors.white : mutedColor,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.6, 14.0),
            1.85,
            haloColor: const Color(0xFF38BDF8),
            lightRayColor: const Color(0xFF0369A1),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.6, 46.2),
            1.4,
            haloColor: const Color(0xFF38BDF8),
            lightRayColor: const Color(0xFF0369A1),
          );
        }
      case 9:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: const Offset(26.0, 12.6),
              width: 24.0,
              height: 4.0,
            ),
            const Radius.circular(2.0),
          ),
          Paint()
            ..color = achieved
                ? TrophyPalette.epicRim.withValues(alpha: 0.42)
                : mutedColor.withValues(alpha: 0.24),
        );
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 12.6),
          4.8,
          fill: achieved
              ? const Color(0xFF7F1D3A)
              : (isDark ? const Color(0xFF323232) : const Color(0xFFE0E0E0)),
          stroke: accentFill,
          checkColor: achieved ? const Color(0xFFFFFBEB) : mutedColor,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.4, 12.0),
            2.0,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFB45309),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.6, 13.8),
            1.45,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFB45309),
          );
        }
      case 10:
        final cornerPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.05
          ..strokeCap = StrokeCap.round
          ..color = achieved
              ? TrophyPalette.epicRim.withValues(alpha: 0.85)
              : mutedColor.withValues(alpha: 0.42);
        for (final signX in const [-1.0, 1.0]) {
          final xOut = 26.0 + signX * 15.2;
          final xIn = 26.0 + signX * 11.4;
          canvas.drawPath(
            Path()
              ..moveTo(xOut, 44.2)
              ..lineTo(xOut, 48.0)
              ..lineTo(xIn, 48.0),
            cornerPaint,
          );
        }
        _drawJuzStarFinial(
          canvas,
          const Offset(15.6, 12.8),
          1.95,
          fill: accentFill,
          stroke: accentStroke,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(36.4, 12.8),
          1.95,
          fill: accentFill,
          stroke: accentStroke,
        );
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 12.0),
          5.0,
          fill: achieved
              ? const Color(0xFF7F1D3A)
              : (isDark ? const Color(0xFF323232) : const Color(0xFFE0E0E0)),
          stroke: accentFill,
          checkColor: achieved ? const Color(0xFFFFFBEB) : mutedColor,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.8, 11.6),
            2.1,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFB45309),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.2, 13.0),
            1.55,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFB45309),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(42.2, 41.2),
            1.4,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFB45309),
          );
        }
      case 11:
        final diamond = Path()
          ..moveTo(26.0, 6.2)
          ..lineTo(31.6, 12.2)
          ..lineTo(26.0, 18.2)
          ..lineTo(20.4, 12.2)
          ..close();
        canvas.drawPath(diamond, Paint()..color = emeraldSealFill);
        canvas.drawPath(
          diamond,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.05
            ..strokeJoin = StrokeJoin.round
            ..color = achieved
                ? TrophyPalette.mythicRim
                : mutedColor.withValues(alpha: 0.48),
        );
        _drawActivityCheckGlyph(
          canvas,
          const Offset(26.0, 12.2),
          1.15,
          achieved ? const Color(0xFFFFFDF5) : mutedColor,
          strokeWidth: 1.4,
        );
        _paintJuzLaurelSprigs(
          canvas,
          center: const Offset(26.0, 32.8),
          radius: 17.4,
          leafColor: achieved
              ? const Color(0xFFA7F3D0).withValues(alpha: 0.90)
              : mutedColor.withValues(alpha: 0.48),
          shadowColor: achieved
              ? const Color(0xFF022C22).withValues(alpha: 0.45)
              : Colors.transparent,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.6, 12.0),
            2.15,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.4, 13.4),
            1.6,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(42.0, 41.0),
            1.45,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
        }
      case 12:
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 49.4),
          4.8,
          fill: emeraldSealFill,
          stroke: emeraldSealStroke,
          checkColor: achieved ? const Color(0xFFFFFDF5) : mutedColor,
        );
        _drawJuzBead(
          canvas,
          const Offset(26.0, 13.8),
          1.6,
          accentFill,
          accentStroke,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.4, 12.2),
            2.1,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.6, 14.0),
            1.55,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
        }
      case 13:
        _drawActivityClockEmblem(
          canvas,
          const Offset(26.0, 12.6),
          5.1,
          faceFill: achieved
              ? const Color(0xFF065F46)
              : (isDark ? const Color(0xFF303030) : const Color(0xFFE0E0E0)),
          ringColor: achieved
              ? const Color(0xFFFFFBEB)
              : mutedColor.withValues(alpha: 0.54),
          handColor: achieved ? const Color(0xFFFDE68A) : mutedColor,
        );
        for (final pos in const [Offset(12.2, 48.0), Offset(39.8, 48.0)]) {
          _drawJuzBead(canvas, pos, 1.3, accentFill, accentStroke);
        }
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(42.8, 12.0),
            2.15,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.2, 13.2),
            1.6,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(42.2, 40.4),
            1.4,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
        }
      case 14:
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 15.6),
          4.5,
          fill: emeraldSealFill,
          stroke: emeraldSealStroke,
          checkColor: achieved ? const Color(0xFFFFFDF5) : mutedColor,
        );
        for (var i = 0; i < 3; i++) {
          _drawJuzBead(
            canvas,
            Offset(21.4 + i * 4.6, 48.2),
            1.15,
            achieved ? const Color(0xFFA7F3D0) : accentFill,
            accentStroke,
          );
        }
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(43.0, 11.6),
            2.2,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.0, 13.0),
            1.65,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(42.2, 41.0),
            1.45,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
        }
      case 15:
        _drawActivityCheckSeal(
          canvas,
          const Offset(26.0, 12.2),
          4.9,
          fill: emeraldSealFill,
          stroke: emeraldSealStroke,
          checkColor: achieved ? const Color(0xFFFFFDF5) : mutedColor,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(26.0, 5.2),
          2.2,
          fill: achieved ? const Color(0xFFFFFDF5) : accentFill,
          stroke: accentStroke,
        );
        _paintJuzLaurelSprigs(
          canvas,
          center: const Offset(26.0, 33.4),
          radius: 17.6,
          leafColor: achieved
              ? const Color(0xFFFFFBEB).withValues(alpha: 0.88)
              : mutedColor.withValues(alpha: 0.46),
          shadowColor: achieved
              ? const Color(0xFF78350F).withValues(alpha: 0.48)
              : Colors.transparent,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(43.2, 11.4),
            2.25,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(8.8, 12.8),
            1.7,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(42.6, 40.6),
            1.5,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
        }
      default:
        _drawActivityClockEmblem(
          canvas,
          const Offset(26.0, 14.8),
          4.8,
          faceFill: achieved
              ? const Color(0xFF065F46)
              : (isDark ? const Color(0xFF303030) : const Color(0xFFE0E0E0)),
          ringColor: achieved
              ? const Color(0xFFFFFBEB)
              : mutedColor.withValues(alpha: 0.54),
          handColor: achieved ? const Color(0xFFFDE68A) : mutedColor,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(16.6, 15.2),
          1.95,
          fill: accentFill,
          stroke: accentStroke,
        );
        _drawJuzStarFinial(
          canvas,
          const Offset(35.4, 15.2),
          1.95,
          fill: accentFill,
          stroke: accentStroke,
        );
        _paintJuzLaurelSprigs(
          canvas,
          center: const Offset(26.0, 33.4),
          radius: 17.8,
          leafColor: achieved
              ? const Color(0xFFFFFBEB).withValues(alpha: 0.90)
              : mutedColor.withValues(alpha: 0.46),
          shadowColor: achieved
              ? const Color(0xFF78350F).withValues(alpha: 0.48)
              : Colors.transparent,
        );
        if (achieved) {
          _drawJuzSparkle(
            canvas,
            const Offset(43.2, 11.0),
            2.3,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(8.8, 12.4),
            1.75,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(42.4, 40.4),
            1.5,
            haloColor: const Color(0xFFF59E0B),
            lightRayColor: const Color(0xFFD97706),
          );
          _drawJuzSparkle(
            canvas,
            const Offset(9.4, 40.4),
            1.35,
            haloColor: const Color(0xFF10B981),
            lightRayColor: const Color(0xFF059669),
          );
        }
    }
  }

  /// Melukis lencana puncak khas keluarga Activity (`activity_1000`): bingkai
  /// kitab jadwal agung emas 24K beralas zamrud gelap dengan kitab jadwal
  /// tilawah terbuka (daftar centang + jam tilawah), segel centang-bintang di
  /// puncak (tanpa mahkota), untaian laurel, pita kembar, dan plak angka `1000`.
  void _paintActivityPeak(Canvas canvas) {
    const center = Offset(26.0, 29.0);

    if (achieved) {
      canvas.drawCircle(
        center,
        28.0,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: 0.48),
              const Color(0xFF10B981).withValues(alpha: 0.22),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 28.0)),
      );
    }

    final ribbonGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF282828), Color(0xFF171717)]
                : const [Color(0xFFEDEDED), Color(0xFFD6D6D6)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF10B981), Color(0xFF065F46), Color(0xFF022C22)],
          );
    final ribbonStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeJoin = StrokeJoin.round
      ..color = achieved
          ? const Color(0xFFF7C852)
          : mutedColor.withValues(alpha: 0.45);
    for (final ribbon in [_activityRibbonRight, _activityRibbonLeft]) {
      canvas.drawShadow(ribbon, shadow, 2.0, true);
      canvas.drawPath(
        ribbon,
        Paint()..shader = ribbonGrad.createShader(_bounds),
      );
      canvas.drawPath(ribbon, ribbonStroke);
    }

    canvas.drawShadow(_activityPeakBookplate, shadow, 3.2, true);
    final outerFrameGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF343434), Color(0xFF1E1E1E)]
                : const [Color(0xFFF3F3F3), Color(0xFFD9D9D9)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFF8DC),
              Color(0xFFF7C852),
              Color(0xFFD97706),
              Color(0xFF92400E),
            ],
            stops: [0.0, 0.34, 0.72, 1.0],
          );
    canvas.drawPath(
      _activityPeakBookplate,
      Paint()..shader = outerFrameGrad.createShader(_bounds),
    );
    canvas.drawPath(
      _activityPeakBookplate,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFF78350F).withValues(alpha: 0.60)
            : mutedColor.withValues(alpha: 0.48),
    );

    final innerPanel = _scaledOutline(_activityPeakBookplate, 0.84);
    final panelRect = const Rect.fromLTWH(8.0, 10.0, 36.0, 38.0);
    final innerGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF232323), Color(0xFF141414)]
                : const [Color(0xFFE7E7E7), Color(0xFFD4D4D4)],
          )
        : const RadialGradient(
            center: Alignment(-0.20, -0.35),
            radius: 1.15,
            colors: [Color(0xFF0F766E), Color(0xFF065F46), Color(0xFF022C22)],
            stops: [0.0, 0.58, 1.0],
          );

    canvas.save();
    canvas.clipPath(innerPanel);
    canvas.drawPath(
      innerPanel,
      Paint()..shader = innerGrad.createShader(panelRect),
    );
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = achieved
          ? const Color(0xFF6EE7B7).withValues(alpha: 0.16)
          : mutedColor.withValues(alpha: 0.14);
    for (var y = 16.0; y <= 40.0; y += 6.0) {
      canvas.drawLine(Offset(8.0, y), Offset(44.0, y), gridPaint);
    }
    canvas.restore();

    canvas.drawPath(
      innerPanel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFBEB),
                          Color(0xFFF7C852),
                          Color(0xFF92400E),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.52),
                          mutedColor.withValues(alpha: 0.30),
                        ],
                      ))
                .createShader(panelRect),
    );

    _paintJuzLaurelSprigs(
      canvas,
      center: const Offset(26.0, 30.8),
      radius: 16.2,
      leafColor: achieved
          ? const Color(0xFFFDE68A).withValues(alpha: 0.86)
          : mutedColor.withValues(alpha: 0.44),
      shadowColor: achieved
          ? const Color(0xFF022C22).withValues(alpha: 0.48)
          : Colors.transparent,
    );

    _paintActivityOpenLedger(canvas, const Offset(26.0, 28.0));
    _paintActivityPeakPlaque(canvas);

    _drawJuzBead(
      canvas,
      const Offset(18.6, 8.6),
      1.2,
      achieved ? const Color(0xFFFFFDF5) : mutedColor.withValues(alpha: 0.50),
      achieved ? const Color(0xFF92400E) : mutedColor.withValues(alpha: 0.40),
    );
    _drawJuzBead(
      canvas,
      const Offset(33.4, 8.6),
      1.2,
      achieved ? const Color(0xFFFFFDF5) : mutedColor.withValues(alpha: 0.50),
      achieved ? const Color(0xFF92400E) : mutedColor.withValues(alpha: 0.40),
    );
    _drawActivityCheckSeal(
      canvas,
      const Offset(26.0, 10.6),
      4.5,
      fill: achieved
          ? const Color(0xFF059669)
          : (isDark ? const Color(0xFF323232) : const Color(0xFFE0E0E0)),
      stroke: achieved
          ? const Color(0xFFFFFBEB)
          : mutedColor.withValues(alpha: 0.54),
      checkColor: achieved ? const Color(0xFFFFFDF5) : mutedColor,
    );
    _drawJuzStarFinial(
      canvas,
      const Offset(26.0, 4.4),
      2.4,
      fill: achieved
          ? (isDark ? const Color(0xFFFFFBEB) : const Color(0xFFF59E0B))
          : mutedColor.withValues(alpha: 0.52),
      stroke: achieved
          ? const Color(0xFF92400E).withValues(alpha: 0.65)
          : mutedColor.withValues(alpha: 0.42),
    );

    if (achieved) {
      _drawJuzSparkle(
        canvas,
        const Offset(43.8, 10.8),
        2.35,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
      _drawJuzSparkle(
        canvas,
        const Offset(8.2, 12.0),
        1.75,
        haloColor: const Color(0xFF10B981),
        lightRayColor: const Color(0xFF059669),
      );
      _drawJuzSparkle(
        canvas,
        const Offset(43.0, 38.6),
        1.55,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
    }
  }

  /// Melukis kitab jadwal tilawah terbuka di tengah puncak `activity_1000`:
  /// halaman kiri berisi tiga baris jadwal tercentang zamrud dan halaman kanan
  /// berisi baris tilawah serta lencana jam ketepatan waktu.
  void _paintActivityOpenLedger(Canvas canvas, Offset center) {
    final cx = center.dx;
    final cy = center.dy;

    final cover = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy + 0.6), width: 25.4, height: 15.2),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(
      cover.shift(const Offset(0.0, 0.9)),
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.36 : 0.14),
    );
    final coverGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF3A3A3A), Color(0xFF232323)]
                : const [Color(0xFFDFDFDF), Color(0xFFC8C8C8)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFDE68A), Color(0xFFD97706), Color(0xFF92400E)],
          );
    canvas.drawRRect(
      cover,
      Paint()..shader = coverGrad.createShader(cover.outerRect),
    );
    canvas.drawRRect(
      cover,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = achieved
            ? const Color(0xFF5C2804).withValues(alpha: 0.78)
            : mutedColor.withValues(alpha: 0.54),
    );

    final leftPage = RRect.fromLTRBAndCorners(
      cx - 11.2,
      cy - 6.0,
      cx - 0.35,
      cy + 6.4,
      topLeft: const Radius.circular(2.0),
      bottomLeft: const Radius.circular(2.0),
    );
    final rightPage = RRect.fromLTRBAndCorners(
      cx + 0.35,
      cy - 6.0,
      cx + 11.2,
      cy + 6.4,
      topRight: const Radius.circular(2.0),
      bottomRight: const Radius.circular(2.0),
    );
    final leftGrad = !achieved
        ? LinearGradient(
            colors: isDark
                ? const [Color(0xFF474747), Color(0xFF323232)]
                : const [Color(0xFFFAFAFA), Color(0xFFE3E3E3)],
          )
        : const LinearGradient(colors: [Color(0xFFFFFDF7), Color(0xFFFEF3C7)]);
    final rightGrad = !achieved
        ? LinearGradient(
            colors: isDark
                ? const [Color(0xFF323232), Color(0xFF424242)]
                : const [Color(0xFFE0E0E0), Color(0xFFF7F7F7)],
          )
        : const LinearGradient(colors: [Color(0xFFFDE68A), Color(0xFFFFFBEB)]);

    canvas.drawRRect(
      leftPage,
      Paint()..shader = leftGrad.createShader(leftPage.outerRect),
    );
    canvas.drawRRect(
      rightPage,
      Paint()..shader = rightGrad.createShader(rightPage.outerRect),
    );

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65
      ..color = achieved
          ? const Color(0xFFB45309).withValues(alpha: 0.72)
          : mutedColor.withValues(alpha: 0.54);
    canvas.drawRRect(leftPage, borderPaint);
    canvas.drawRRect(rightPage, borderPaint);

    final checkColor = achieved
        ? const Color(0xFF059669)
        : mutedColor.withValues(alpha: 0.55);
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round
      ..color = achieved
          ? const Color(0xFF065F46).withValues(alpha: 0.62)
          : mutedColor.withValues(alpha: 0.44);

    for (var row = 0; row < 3; row++) {
      final y = cy - 3.3 + row * 3.3;
      _drawActivityCheckGlyph(
        canvas,
        Offset(cx - 8.8, y),
        0.58,
        checkColor,
        strokeWidth: 0.95,
      );
      canvas.drawLine(Offset(cx - 6.6, y), Offset(cx - 2.1, y), linePaint);
    }

    canvas.drawLine(
      Offset(cx + 2.2, cy - 3.4),
      Offset(cx + 9.2, cy - 3.4),
      linePaint,
    );
    _drawActivityClockEmblem(
      canvas,
      Offset(cx + 5.7, cy + 1.8),
      3.15,
      faceFill: achieved
          ? const Color(0xFFF59E0B)
          : (isDark ? const Color(0xFF3A3A3A) : const Color(0xFFDCDCDC)),
      ringColor: achieved
          ? const Color(0xFF92400E)
          : mutedColor.withValues(alpha: 0.55),
      handColor: achieved ? const Color(0xFFFFFDF5) : mutedColor,
    );

    final bookmark = Path()
      ..moveTo(cx - 1.15, cy + 6.0)
      ..lineTo(cx + 1.15, cy + 6.0)
      ..lineTo(cx + 1.15, cy + 10.0)
      ..lineTo(cx, cy + 8.8)
      ..lineTo(cx - 1.15, cy + 10.0)
      ..close();
    canvas.drawPath(
      bookmark,
      Paint()
        ..color = achieved
            ? const Color(0xFFF59E0B)
            : mutedColor.withValues(alpha: 0.55),
    );
  }

  /// Melukis plak pil zamrud berbingkai emas 24K di bawah puncak `activity_1000`
  /// agar angka `1000` terbaca tegas di ukuran 48–64 px.
  void _paintActivityPeakPlaque(Canvas canvas) {
    const center = Offset(26.0, 45.2);
    final plaqueRect = Rect.fromCenter(
      center: center,
      width: 30.4,
      height: 10.8,
    );
    final plaqueRRect = RRect.fromRectAndRadius(
      plaqueRect,
      const Radius.circular(5.4),
    );

    canvas.drawRRect(
      plaqueRRect.shift(const Offset(0.0, 0.85)),
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.36 : 0.14),
    );

    final fillGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF282828), Color(0xFF1A1A1A)]
                : const [Color(0xFFF3F3F3), Color(0xFFE0E0E0)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF065F46), Color(0xFF022C22)],
          );

    final borderGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              mutedColor.withValues(alpha: 0.55),
              mutedColor.withValues(alpha: 0.32),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFBEB), Color(0xFFF7C852), Color(0xFFB45309)],
          );

    canvas.drawRRect(
      plaqueRRect,
      Paint()..shader = fillGradient.createShader(plaqueRect),
    );
    canvas.drawRRect(
      plaqueRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = borderGradient.createShader(plaqueRect),
    );

    final rivetColor = achieved
        ? const Color(0xFFFDE68A)
        : mutedColor.withValues(alpha: 0.45);
    canvas.drawCircle(
      const Offset(13.4, 45.2),
      0.85,
      Paint()..color = rivetColor,
    );
    canvas.drawCircle(
      const Offset(38.6, 45.2),
      0.85,
      Paint()..color = rivetColor,
    );
  }

  /// Melukis segel bundar berisi ikon centang jadwal untuk menandai konsistensi
  /// penyelesaian tilawah harian pada lencana keluarga Activity.
  void _drawActivityCheckSeal(
    Canvas canvas,
    Offset center,
    double radius, {
    required Color fill,
    required Color stroke,
    required Color checkColor,
  }) {
    canvas.drawCircle(
      center.translate(0.0, 0.7),
      radius,
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.28 : 0.10),
    );
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..color = stroke,
    );
    _drawActivityCheckGlyph(
      canvas,
      center,
      radius / 4.4,
      checkColor,
      strokeWidth: 1.35,
    );
  }

  /// Melukis emblem jam tilawah mungil yang menandai kedisiplinan jadwal pada
  /// tingkat legendary keluarga Activity (600, 900, dan puncak 1000).
  void _drawActivityClockEmblem(
    Canvas canvas,
    Offset center,
    double radius, {
    required Color faceFill,
    required Color ringColor,
    required Color handColor,
  }) {
    canvas.drawCircle(
      center.translate(0.0, 0.6),
      radius,
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.26 : 0.10),
    );
    canvas.drawCircle(center, radius, Paint()..color = faceFill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..color = ringColor,
    );
    final handPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (radius * 0.24).clamp(0.8, 1.25)
      ..strokeCap = StrokeCap.round
      ..color = handColor;
    canvas.drawLine(
      center,
      Offset(center.dx, center.dy - radius * 0.56),
      handPaint,
    );
    canvas.drawLine(
      center,
      Offset(center.dx + radius * 0.44, center.dy + radius * 0.16),
      handPaint,
    );
    canvas.drawCircle(center, radius * 0.14, Paint()..color = handColor);
  }

  /// Melukis guratan tanda centang membulat yang tajam dan terbaca di 48 px.
  void _drawActivityCheckGlyph(
    Canvas canvas,
    Offset center,
    double scale,
    Color color, {
    double strokeWidth = 1.35,
  }) {
    final path = Path()
      ..moveTo(center.dx - 2.1 * scale, center.dy + 0.1 * scale)
      ..lineTo(center.dx - 0.55 * scale, center.dy + 1.65 * scale)
      ..lineTo(center.dx + 2.35 * scale, center.dy - 1.55 * scale);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  /// Melukis kedua lencana ketupat Ramadan: bentuk chubby yang elegan dengan
  /// anyaman 3x3 tegas, pita daun atas-bawah, serta aksen khusus per varian
  /// (wajah ceria untuk Ramadan, bulan-bintang emas untuk Khatam Ramadan).
  void _paintKetupatBadge(Canvas canvas) {
    final isKhatam = shape == TrophyShape.ketupatKhatam;

    if (achieved) {
      final auraCenter = const Offset(26.0, 30.5);
      final auraRadius = isKhatam ? 27.0 : 25.5;
      canvas.drawCircle(
        auraCenter,
        auraRadius,
        Paint()
          ..shader =
              RadialGradient(
                colors: isKhatam
                    ? [
                        const Color(0xFFFDE68A).withValues(alpha: 0.56),
                        const Color(0xFFF59E0B).withValues(alpha: 0.22),
                        Colors.transparent,
                      ]
                    : [
                        const Color(0xFF6EE7B7).withValues(alpha: 0.36),
                        const Color(0xFF10B981).withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                stops: const [0.0, 0.55, 1.0],
              ).createShader(
                Rect.fromCircle(center: auraCenter, radius: auraRadius),
              ),
      );
    }

    canvas.drawShadow(_ketupat, shadow, 2.8, true);

    _paintKetupatRibbons(canvas, isKhatam: isKhatam);
    _paintKetupatWeave(canvas, isKhatam: isKhatam);
    _paintKetupatRim(canvas, isKhatam: isKhatam);
    _paintKetupatKnot(canvas, isKhatam: isKhatam);

    if (isKhatam) {
      _paintKetupatKhatamEmblem(canvas);
    } else {
      _paintKetupatFace(canvas);
    }
  }

  /// Melukis pita daun janur atas dan dua ekor pita bawah di belakang badan
  /// ketupat agar terselip rapi pada puncak dan alas anyaman.
  void _paintKetupatRibbons(Canvas canvas, {required bool isKhatam}) {
    final frontRibbonGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF2B2B2B), Color(0xFF1A1A1A)]
                : const [Color(0xFFF4F4F4), Color(0xFFDFDFDF)],
          )
        : isKhatam
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF6D8), Color(0xFFF5C445), Color(0xFFB45309)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF86EFAC), Color(0xFF22C55E), Color(0xFF15803D)],
          );

    final backRibbonGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF232323), Color(0xFF151515)]
                : const [Color(0xFFEBEBEB), Color(0xFFD4D4D4)],
          )
        : isKhatam
        ? const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFFDE68A), Color(0xFFD97706), Color(0xFF92400E)],
          )
        : const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF4ADE80), Color(0xFF16A34A), Color(0xFF065F46)],
          );

    final ribbonStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..strokeJoin = StrokeJoin.round
      ..color = !achieved
          ? mutedColor.withValues(alpha: 0.42)
          : isKhatam
          ? const Color(0xFF78350F).withValues(alpha: 0.48)
          : const Color(0xFF064E3B).withValues(alpha: 0.44);

    final veinPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round
      ..color = !achieved
          ? (isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.55))
          : Colors.white.withValues(alpha: 0.48);

    void drawPart(Path path, LinearGradient gradient) {
      canvas.drawPath(path, Paint()..shader = gradient.createShader(_bounds));
      canvas.drawPath(path, ribbonStroke);
    }

    drawPart(_ketupatRightTail, backRibbonGradient);
    drawPart(_ketupatLeftTail, frontRibbonGradient);
    drawPart(_ketupatRightLoop, backRibbonGradient);
    drawPart(_ketupatLeftLoop, frontRibbonGradient);

    canvas.drawPath(
      Path()
        ..moveTo(23.8, 12.2)
        ..quadraticBezierTo(20.6, 8.8, 19.4, 6.2),
      veinPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(28.2, 12.2)
        ..quadraticBezierTo(31.4, 8.8, 32.6, 6.2),
      veinPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(24.2, 47.2)
        ..quadraticBezierTo(22.4, 51.0, 20.8, 54.4),
      veinPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(27.8, 47.2)
        ..quadraticBezierTo(29.6, 51.0, 31.2, 54.4),
      veinPaint,
    );
  }

  /// Melukis anyaman 3x3 diagonal di dalam badan ketupat chubby dengan efek
  /// selang-seling tumpang-tindih (over/under), garis celah, dan shading 3D.
  void _paintKetupatWeave(Canvas canvas, {required bool isKhatam}) {
    const cx = 26.0;
    const cy = 30.0;
    const dx = 6.3;
    const dy = 5.7;

    final baseFill = !achieved
        ? (isDark ? const Color(0xFF1E1E1E) : const Color(0xFFEAEAEA))
        : isKhatam
        ? const Color(0xFFD97706)
        : const Color(0xFF16A34A);

    final lightStripColors = !achieved
        ? (isDark
              ? const [
                  Color(0xFF242424),
                  Color(0xFF313131),
                  Color(0xFF2B2B2B),
                  Color(0xFF202020),
                ]
              : const [
                  Color(0xFFEBEBEB),
                  Color(0xFFFAFAFA),
                  Color(0xFFF3F3F3),
                  Color(0xFFE3E3E3),
                ])
        : isKhatam
        ? const [
            Color(0xFFE09F24),
            Color(0xFFFFF5CC),
            Color(0xFFF7C948),
            Color(0xFFC9780C),
          ]
        : const [
            Color(0xFF34C768),
            Color(0xFFBBF7D0),
            Color(0xFF4ADE80),
            Color(0xFF1E9E4E),
          ];

    final darkStripColors = !achieved
        ? (isDark
              ? const [
                  Color(0xFF161616),
                  Color(0xFF212121),
                  Color(0xFF1D1D1D),
                  Color(0xFF141414),
                ]
              : const [
                  Color(0xFFD8D8D8),
                  Color(0xFFE6E6E6),
                  Color(0xFFDFDFDF),
                  Color(0xFFCECECE),
                ])
        : isKhatam
        ? const [
            Color(0xFF9A4D06),
            Color(0xFFE8A425),
            Color(0xFFD07A0A),
            Color(0xFF7D3B03),
          ]
        : const [
            Color(0xFF0E6B38),
            Color(0xFF22A957),
            Color(0xFF15803D),
            Color(0xFF0A542C),
          ];

    canvas.save();
    canvas.clipPath(_ketupatBody);
    canvas.drawPath(_ketupatBody, Paint()..color = baseFill);

    for (var u = -2; u <= 2; u++) {
      for (var v = -2; v <= 2; v++) {
        final tx = cx + (u - v) * dx;
        final ty = cy + (u + v) * dy;
        final isLightStrip = (u + v).isEven;

        final tile = Path()
          ..moveTo(tx, ty - dy)
          ..lineTo(tx + dx, ty)
          ..lineTo(tx, ty + dy)
          ..lineTo(tx - dx, ty)
          ..close();

        final tileRect = Rect.fromCenter(
          center: Offset(tx, ty),
          width: dx * 2.0,
          height: dy * 2.0,
        );

        final stripGradient = LinearGradient(
          begin: isLightStrip ? Alignment.topLeft : Alignment.topRight,
          end: isLightStrip ? Alignment.bottomRight : Alignment.bottomLeft,
          colors: isLightStrip ? lightStripColors : darkStripColors,
          stops: const [0.0, 0.24, 0.76, 1.0],
        );

        canvas.drawPath(
          tile,
          Paint()..shader = stripGradient.createShader(tileRect),
        );
      }
    }

    final seamPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..color = !achieved
          ? (isDark
                ? Colors.black.withValues(alpha: 0.45)
                : mutedColor.withValues(alpha: 0.28))
          : isKhatam
          ? const Color(0xFF5C2D05).withValues(alpha: 0.44)
          : const Color(0xFF052E16).withValues(alpha: 0.36);

    final bevelHighlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.55
      ..color = !achieved
          ? (isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.60))
          : isKhatam
          ? const Color(0xFFFFFBEB).withValues(alpha: 0.44)
          : const Color(0xFFECFDF5).withValues(alpha: 0.38);

    for (var i = -2; i <= 2; i++) {
      final s = i + 0.5;
      final aStart = Offset(cx + (s - 3.5) * dx, cy + (s + 3.5) * dy);
      final aEnd = Offset(cx + (s + 3.5) * dx, cy + (s - 3.5) * dy);
      canvas.drawLine(aStart, aEnd, seamPaint);
      canvas.drawLine(
        aStart + const Offset(0.55, 0.55),
        aEnd + const Offset(0.55, 0.55),
        bevelHighlightPaint,
      );

      final bStart = Offset(cx + (-3.5 - s) * dx, cy + (-3.5 + s) * dy);
      final bEnd = Offset(cx + (3.5 - s) * dx, cy + (3.5 + s) * dy);
      canvas.drawLine(bStart, bEnd, seamPaint);
      canvas.drawLine(
        bStart + const Offset(-0.55, 0.55),
        bEnd + const Offset(-0.55, 0.55),
        bevelHighlightPaint,
      );
    }

    canvas.drawCircle(
      const Offset(19.5, 22.0),
      18.0,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(
                  alpha: achieved ? 0.24 : (isDark ? 0.07 : 0.32),
                ),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(19.5, 22.0), radius: 18.0),
            ),
    );

    canvas.drawRect(
      _bounds,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-0.3, -0.3),
          end: const Alignment(0.9, 1.0),
          colors: [
            Colors.transparent,
            Colors.black.withValues(
              alpha: achieved ? 0.18 : (isDark ? 0.24 : 0.08),
            ),
          ],
          stops: const [0.45, 1.0],
        ).createShader(_bounds),
    );

    if (achieved && isKhatam) {
      canvas.drawRect(
        _bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.4, -1.4),
            end: Alignment(1.4, 1.4),
            colors: [
              Colors.transparent,
              Color(0x66FFFFFF),
              Color(0x16FFFFFF),
              Colors.transparent,
            ],
            stops: [0.18, 0.40, 0.52, 0.72],
          ).createShader(_bounds),
      );
    }

    canvas.restore();
  }

  /// Melukis bingkai tepi halus di sekeliling badan ketupat supaya kontras
  /// tetap tegas di tema terang maupun gelap.
  void _paintKetupatRim(Canvas canvas, {required bool isKhatam}) {
    final rimGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              mutedColor.withValues(alpha: 0.48),
              mutedColor.withValues(alpha: 0.28),
            ],
          )
        : isKhatam
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFBEB), Color(0xFFF7C852), Color(0xFF8C4702)],
            stops: [0.0, 0.45, 1.0],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFECFDF5), Color(0xFF86EFAC), Color(0xFF065F46)],
            stops: [0.0, 0.45, 1.0],
          );

    canvas.drawPath(
      _ketupatBody,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.45
        ..strokeJoin = StrokeJoin.round
        ..shader = rimGradient.createShader(_bounds),
    );
  }

  /// Melukis simpul pengikat mungil di puncak badan ketupat (emas hangat untuk
  /// Ramadan, zamrud-emas untuk Khatam Ramadan).
  void _paintKetupatKnot(Canvas canvas, {required bool isKhatam}) {
    final knotRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: const Offset(26.0, 13.6),
        width: 6.4,
        height: 3.4,
      ),
      const Radius.circular(1.7),
    );

    final knotGradient = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF333333), Color(0xFF1F1F1F)]
                : const [Color(0xFFF6F6F6), Color(0xFFDADADA)],
          )
        : isKhatam
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF10B981), Color(0xFF064E3B)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFEF08A), Color(0xFFD97706)],
          );

    canvas.drawRRect(
      knotRect,
      Paint()..shader = knotGradient.createShader(knotRect.outerRect),
    );
    canvas.drawRRect(
      knotRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = !achieved
            ? mutedColor.withValues(alpha: 0.48)
            : isKhatam
            ? const Color(0xFFFDE68A)
            : const Color(0xFF78350F).withValues(alpha: 0.55),
    );
  }

  /// Melukis ekspresi wajah ramah yang rapi dan kilau perayaan pada ketupat
  /// Ramadan (`TrophyShape.ketupat`).
  void _paintKetupatFace(Canvas canvas) {
    final inkColor = achieved
        ? const Color(0xFF052E16)
        : mutedColor.withValues(alpha: isDark ? 0.72 : 0.68);

    if (achieved) {
      final blushPaint = Paint()
        ..color = const Color(0xFFFDA4AF).withValues(alpha: 0.72);
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(19.6, 31.6),
          width: 3.6,
          height: 2.1,
        ),
        blushPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(32.4, 31.6),
          width: 3.6,
          height: 2.1,
        ),
        blushPaint,
      );
    }

    final leftEye = Path()
      ..moveTo(20.4, 29.4)
      ..quadraticBezierTo(22.1, 27.1, 23.8, 29.4);
    final rightEye = Path()
      ..moveTo(28.2, 29.4)
      ..quadraticBezierTo(29.9, 27.1, 31.6, 29.4);
    final smile = Path()
      ..moveTo(24.2, 31.5)
      ..quadraticBezierTo(26.0, 33.4, 27.8, 31.5);

    if (achieved) {
      final softGlow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFECFDF5).withValues(alpha: 0.45);
      canvas.drawPath(leftEye.shift(const Offset(0.0, 0.5)), softGlow);
      canvas.drawPath(rightEye.shift(const Offset(0.0, 0.5)), softGlow);
      canvas.drawPath(smile.shift(const Offset(0.0, 0.5)), softGlow);
    }

    final eyePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..color = inkColor;
    final smilePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = inkColor;

    canvas.drawPath(leftEye, eyePaint);
    canvas.drawPath(rightEye, eyePaint);
    canvas.drawPath(smile, smilePaint);

    if (achieved) {
      _drawKetupatSparkle(
        canvas,
        const Offset(39.4, 15.0),
        2.15,
        isKhatam: false,
      );
      _drawKetupatSparkle(
        canvas,
        const Offset(12.8, 16.2),
        1.5,
        isKhatam: false,
      );
    }
  }

  /// Melukis medali zamrud berbingkai emas berisi bulan sabit dan bintang kecil,
  /// bintang puncak, serta kilau mewah untuk ketupat Khatam Ramadan.
  void _paintKetupatKhatamEmblem(Canvas canvas) {
    const center = Offset(26.0, 30.0);
    const outerR = 7.7;
    const innerR = 6.6;
    final discRect = Rect.fromCircle(center: center, radius: innerR);

    canvas.drawPath(
      _ketupatTopFinial,
      Paint()
        ..color = achieved
            ? (isDark ? const Color(0xFFFFFBEB) : const Color(0xFFF59E0B))
            : mutedColor.withValues(alpha: 0.50),
    );
    if (achieved) {
      canvas.drawPath(
        _ketupatTopFinial,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55
          ..color = isDark
              ? const Color(0xFFD97706).withValues(alpha: 0.70)
              : const Color(0xFFB45309).withValues(alpha: 0.55),
      );
      canvas.drawCircle(
        const Offset(26.0, 5.4),
        0.75,
        Paint()..color = const Color(0xFFFFFDF5),
      );
    }

    canvas.drawCircle(
      center + const Offset(0.0, 0.7),
      outerR + 1.2,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.black.withValues(alpha: achieved ? 0.36 : 0.14),
                Colors.transparent,
              ],
              stops: const [0.65, 1.0],
            ).createShader(
              Rect.fromCircle(
                center: center + const Offset(0.0, 0.7),
                radius: outerR + 1.2,
              ),
            ),
    );

    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFBEB),
                          Color(0xFFF7C852),
                          Color(0xFF92400E),
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          mutedColor.withValues(alpha: 0.55),
                          mutedColor.withValues(alpha: 0.30),
                        ],
                      ))
                .createShader(Rect.fromCircle(center: center, radius: outerR)),
    );

    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.3, -0.35),
                        radius: 1.1,
                        colors: [
                          Color(0xFF0E8A62),
                          Color(0xFF064E3B),
                          Color(0xFF022C22),
                        ],
                        stops: [0.0, 0.60, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF1F1F1F), Color(0xFF121212)]
                            : const [Color(0xFFE7E7E7), Color(0xFFD5D5D5)],
                      ))
                .createShader(discRect),
    );

    if (achieved) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerR - 0.8),
        -math.pi * 0.88,
        math.pi * 0.45,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF6EE7B7).withValues(alpha: 0.38),
      );
      canvas.drawPath(
        _ketupatCrescent.shift(const Offset(0.0, 0.45)),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawPath(
        _ketupatStar.shift(const Offset(0.0, 0.45)),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
    }

    final crescentPaint = Paint()
      ..shader =
          (achieved
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFDF5),
                        Color(0xFFFDE68A),
                        Color(0xFFF59E0B),
                      ],
                    )
                  : LinearGradient(
                      colors: [
                        mutedColor.withValues(alpha: 0.72),
                        mutedColor.withValues(alpha: 0.55),
                      ],
                    ))
              .createShader(discRect);

    canvas.drawPath(_ketupatCrescent, crescentPaint);
    canvas.drawPath(
      _ketupatStar,
      Paint()
        ..color = achieved
            ? const Color(0xFFFFFDF5)
            : mutedColor.withValues(alpha: 0.72),
    );

    if (achieved) {
      _drawKetupatSparkle(
        canvas,
        const Offset(39.8, 13.8),
        2.45,
        isKhatam: true,
      );
      _drawKetupatSparkle(
        canvas,
        const Offset(12.4, 15.6),
        1.8,
        isKhatam: true,
      );
      _drawKetupatSparkle(
        canvas,
        const Offset(38.8, 42.4),
        1.65,
        isKhatam: true,
      );
    }
  }

  /// Melukis kilau bintang empat sudut yang tetap terbaca di tema terang
  /// maupun gelap lewat warna halo hangat dan inti bercahaya.
  void _drawKetupatSparkle(
    Canvas canvas,
    Offset center,
    double r, {
    required bool isKhatam,
  }) {
    final haloColor = isKhatam
        ? const Color(0xFFF59E0B)
        : const Color(0xFF10B981);
    final rayColor = isDark
        ? Colors.white.withValues(alpha: 0.95)
        : (isKhatam ? const Color(0xFFD97706) : const Color(0xFF16A34A));

    canvas.drawCircle(
      center,
      r * 1.15,
      Paint()
        ..shader = RadialGradient(
          colors: [
            haloColor.withValues(alpha: isDark ? 0.50 : 0.34),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.15)),
    );

    final rayPath = Path()
      ..moveTo(center.dx, center.dy - r * 1.55)
      ..lineTo(center.dx + r * 0.28, center.dy)
      ..lineTo(center.dx, center.dy + r * 1.55)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close()
      ..moveTo(center.dx - r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.28)
      ..lineTo(center.dx + r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy - r * 0.28)
      ..close();

    canvas.drawPath(rayPath, Paint()..color = rayColor);
    canvas.drawCircle(
      center,
      r * 0.34,
      Paint()..color = const Color(0xFFFFFDF5),
    );
  }

  /// Medali kompas-barok empat penjuru berlekuk lembut untuk Perintis Qurafy.
  static Path _buildPioneerCrest() {
    final path = Path();
    const steps = 144;
    const center = Offset(26.0, 29.0);
    for (var i = 0; i <= steps; i++) {
      final angle = i * 2.0 * math.pi / steps;
      final radius =
          19.2 + 1.55 * math.cos(4.0 * angle) + 0.55 * math.cos(12.0 * angle);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Ekor pita generasi awal yang ringkas di sisi bawah medali Perintis Qurafy.
  static Path _buildPioneerRibbonTab({required double side}) {
    double px(double dx) => 26.0 + side * dx;
    return Path()
      ..moveTo(px(2.6), 44.8)
      ..lineTo(px(11.0), 44.2)
      ..cubicTo(px(12.4), 48.8, px(13.8), 52.6, px(15.2), 55.6)
      ..lineTo(px(10.0), 54.4)
      ..lineTo(px(7.4), 56.4)
      ..cubicTo(px(5.6), 52.8, px(4.0), 49.0, px(2.6), 44.8)
      ..close();
  }

  /// Siluet jendela fajar membulat yang bertumpu di atas awan tiga lengkung
  /// untuk lencana Penjaga Fajar.
  static Path _buildDawnBody() {
    return Path()
      ..moveTo(26.0, 6.4)
      ..cubicTo(37.4, 6.4, 44.4, 15.0, 44.4, 27.0)
      ..cubicTo(44.4, 32.8, 43.2, 36.6, 41.6, 39.2)
      ..cubicTo(45.8, 40.4, 46.8, 45.8, 43.2, 49.0)
      ..cubicTo(40.6, 51.2, 37.0, 50.8, 34.4, 49.6)
      ..cubicTo(32.0, 53.8, 20.0, 53.8, 17.6, 49.6)
      ..cubicTo(15.0, 50.8, 11.4, 51.2, 8.8, 49.0)
      ..cubicTo(5.2, 45.8, 6.2, 40.4, 10.4, 39.2)
      ..cubicTo(8.8, 36.6, 7.6, 32.8, 7.6, 27.0)
      ..cubicTo(7.6, 15.0, 14.6, 6.4, 26.0, 6.4)
      ..close();
  }

  /// Jendela langit fajar di bagian dalam bingkai emas-mawar Penjaga Fajar.
  static Path _buildDawnSkyWindow() {
    return Path()
      ..moveTo(26.0, 9.2)
      ..cubicTo(35.6, 9.2, 41.6, 16.6, 41.6, 27.2)
      ..cubicTo(41.6, 34.2, 40.2, 38.4, 38.2, 41.4)
      ..lineTo(13.8, 41.4)
      ..cubicTo(11.8, 38.4, 10.4, 34.2, 10.4, 27.2)
      ..cubicTo(10.4, 16.6, 16.4, 9.2, 26.0, 9.2)
      ..close();
  }

  /// Bantalan awan fajar lembut berlapis di kaki cakrawala Penjaga Fajar.
  static Path _buildDawnCloudBase() {
    return Path()
      ..moveTo(11.4, 40.8)
      ..cubicTo(13.8, 38.2, 17.8, 38.4, 19.6, 40.6)
      ..cubicTo(22.2, 37.2, 29.8, 37.2, 32.4, 40.6)
      ..cubicTo(34.2, 38.4, 38.2, 38.2, 40.6, 40.8)
      ..cubicTo(44.2, 41.8, 44.8, 46.0, 41.8, 48.2)
      ..cubicTo(39.6, 49.8, 36.4, 49.4, 34.0, 48.2)
      ..cubicTo(31.8, 52.0, 20.2, 52.0, 18.0, 48.2)
      ..cubicTo(15.6, 49.4, 12.4, 49.8, 10.2, 48.2)
      ..cubicTo(7.2, 46.0, 7.8, 41.8, 11.4, 40.8)
      ..close();
  }

  /// Bulan sabit tipis di langit kiri-atas fajar sebelum matahari naik penuh.
  static Path _buildDawnCrescent() {
    final outer = Path()
      ..addOval(Rect.fromCircle(center: const Offset(17.2, 16.8), radius: 3.3));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: const Offset(18.7, 15.8), radius: 2.9));
    return Path.combine(PathOperation.difference, outer, inner);
  }

  /// Siluet utuh lentera malam membulat (kubah, badan kaca, dan kaki teratai)
  /// untuk bayangan dan batas luar Penjaga Malam.
  static Path _buildNightLanternBody() {
    return Path()
      ..moveTo(26.0, 8.2)
      ..cubicTo(31.2, 9.6, 35.6, 13.4, 37.4, 17.6)
      ..cubicTo(39.2, 17.6, 40.2, 18.6, 39.2, 19.6)
      ..lineTo(37.4, 20.2)
      ..cubicTo(40.2, 24.4, 40.4, 32.2, 37.8, 39.0)
      ..cubicTo(36.8, 41.8, 35.6, 43.4, 34.8, 44.4)
      ..lineTo(36.8, 46.4)
      ..cubicTo(38.2, 47.6, 38.4, 49.8, 36.8, 51.4)
      ..cubicTo(33.2, 53.6, 18.8, 53.6, 15.2, 51.4)
      ..cubicTo(13.6, 49.8, 13.8, 47.6, 15.2, 46.4)
      ..lineTo(17.2, 44.4)
      ..cubicTo(16.4, 43.4, 15.2, 41.8, 14.2, 39.0)
      ..cubicTo(11.6, 32.2, 11.8, 24.4, 14.6, 20.2)
      ..lineTo(12.8, 19.6)
      ..cubicTo(11.8, 18.6, 12.8, 17.6, 14.6, 17.6)
      ..cubicTo(16.4, 13.4, 20.8, 9.6, 26.0, 8.2)
      ..close();
  }

  /// Tudung kubah lentera malam dengan ujung sedikit melengkung ke luar.
  static Path _buildNightLanternDome() {
    return Path()
      ..moveTo(26.0, 8.2)
      ..cubicTo(31.2, 9.6, 35.6, 13.4, 37.4, 17.6)
      ..cubicTo(39.2, 17.6, 40.2, 18.6, 39.2, 19.6)
      ..cubicTo(34.6, 20.8, 17.4, 20.8, 12.8, 19.6)
      ..cubicTo(11.8, 18.6, 12.8, 17.6, 14.6, 17.6)
      ..cubicTo(16.4, 13.4, 20.8, 9.6, 26.0, 8.2)
      ..close();
  }

  /// Ruang kaca lentera malam membulat yang memancarkan cahaya lilin hangat.
  static Path _buildNightLanternGlass() {
    return Path()
      ..moveTo(16.2, 20.4)
      ..cubicTo(20.0, 21.2, 32.0, 21.2, 35.8, 20.4)
      ..cubicTo(38.4, 24.8, 38.4, 32.4, 35.8, 38.6)
      ..cubicTo(34.8, 41.0, 33.8, 42.6, 33.0, 43.6)
      ..cubicTo(29.8, 44.4, 22.2, 44.4, 19.0, 43.6)
      ..cubicTo(18.2, 42.6, 17.2, 41.0, 16.2, 38.6)
      ..cubicTo(13.6, 32.4, 13.6, 24.8, 16.2, 20.4)
      ..close();
  }

  /// Kaki penyangga teratai lentera malam di bawah ruang kaca.
  static Path _buildNightLanternBase() {
    return Path()
      ..moveTo(17.2, 44.0)
      ..cubicTo(21.4, 44.8, 30.6, 44.8, 34.8, 44.0)
      ..lineTo(36.8, 46.4)
      ..cubicTo(38.2, 47.6, 38.4, 49.8, 36.8, 51.4)
      ..cubicTo(33.2, 53.6, 18.8, 53.6, 15.2, 51.4)
      ..cubicTo(13.6, 49.8, 13.8, 47.6, 15.2, 46.4)
      ..close();
  }

  /// Nyala api lilin berbentuk tetes lembut di pusat kaca lentera malam.
  static Path _buildNightLanternFlame() {
    return Path()
      ..moveTo(26.0, 25.8)
      ..cubicTo(28.4, 29.0, 29.6, 31.8, 29.0, 34.2)
      ..cubicTo(28.5, 36.0, 27.4, 37.0, 26.0, 37.0)
      ..cubicTo(24.6, 37.0, 23.5, 36.0, 23.0, 34.2)
      ..cubicTo(22.4, 31.8, 23.6, 29.0, 26.0, 25.8)
      ..close();
  }

  /// Bulan sabit tenang mengambang di bahu kanan-atas lentera malam.
  static Path _buildNightMoon() {
    final outer = Path()
      ..addOval(Rect.fromCircle(center: const Offset(42.2, 12.6), radius: 4.1));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: const Offset(44.0, 11.4), radius: 3.4));
    return Path.combine(PathOperation.difference, outer, inner);
  }

  /// Menghitung delapan titik sudut potongan permata emerald-cut yang simetris
  /// terhadap pusat lencana `(26, 30)`.
  static List<Offset> _buildSupporterGemVertices({
    required double left,
    required double right,
    required double top,
    required double bottom,
    required double chamfer,
  }) => [
    Offset(left + chamfer, top),
    Offset(right - chamfer, top),
    Offset(right, top + chamfer),
    Offset(right, bottom - chamfer),
    Offset(right - chamfer, bottom),
    Offset(left + chamfer, bottom),
    Offset(left, bottom - chamfer),
    Offset(left, top + chamfer),
  ];

  /// Mengubah daftar titik sudut menjadi `Path` poligon tertutup.
  static Path _polygonPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    return path..close();
  }

  /// Melukis kilau bintang empat sudut yang adaptif terhadap tema terang/gelap
  /// sehingga tetap terbaca jelas pada semua koleksi Special.
  void _drawSpecialSparkle(
    Canvas canvas,
    Offset center,
    double r, {
    required Color haloColor,
    required Color lightRayColor,
  }) {
    final rayColor = isDark
        ? Colors.white.withValues(alpha: 0.95)
        : lightRayColor;

    canvas.drawCircle(
      center,
      r * 1.15,
      Paint()
        ..shader = RadialGradient(
          colors: [
            haloColor.withValues(alpha: isDark ? 0.48 : 0.32),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.15)),
    );

    final rayPath = Path()
      ..moveTo(center.dx, center.dy - r * 1.55)
      ..lineTo(center.dx + r * 0.28, center.dy)
      ..lineTo(center.dx, center.dy + r * 1.55)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close()
      ..moveTo(center.dx - r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.28)
      ..lineTo(center.dx + r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy - r * 0.28)
      ..close();

    canvas.drawPath(rayPath, Paint()..color = rayColor);
    canvas.drawCircle(
      center,
      r * 0.34,
      Paint()..color = const Color(0xFFFFFDF5),
    );
  }

  /// Melukis lencana Perintis Qurafy (`pioneer_qurafy`): medali bingkai
  /// perunggu-emas generasi awal dengan pita zamrud-perunggu, bintang perintis,
  /// dan sumur kameo porselen yang membingkai logo Qurafy di pusat.
  void _paintPioneerMedallionBadge(Canvas canvas) {
    const center = Offset(26.0, 29.0);

    if (achieved) {
      canvas.drawCircle(
        center,
        27.2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFF3C677).withValues(alpha: 0.42),
              const Color(0xFFB56E2C).withValues(alpha: 0.20),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 27.2)),
      );
    }

    final tabGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF282828), Color(0xFF171717)]
                : const [Color(0xFFEAEAEA), Color(0xFFD2D2D2)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0E7A56), Color(0xFF064E3B), Color(0xFF022C22)],
          );
    final tabStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeJoin = StrokeJoin.round
      ..color = achieved
          ? const Color(0xFFF3C677)
          : mutedColor.withValues(alpha: 0.46);

    for (final tab in [_pioneerLeftTab, _pioneerRightTab]) {
      canvas.drawShadow(tab, shadow, 2.0, true);
      canvas.drawPath(tab, Paint()..shader = tabGrad.createShader(_bounds));
      canvas.drawPath(tab, tabStroke);
    }

    canvas.drawShadow(_pioneerCrest, shadow, 3.0, true);
    final bodyGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF333333), Color(0xFF1D1D1D)]
                : const [Color(0xFFF3F3F3), Color(0xFFD8D8D8)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFF4D6),
              Color(0xFFE8B464),
              Color(0xFFB56E2C),
              Color(0xFF6B3912),
            ],
            stops: [0.0, 0.30, 0.70, 1.0],
          );

    canvas.save();
    canvas.clipPath(_pioneerCrest);
    canvas.drawPath(
      _pioneerCrest,
      Paint()..shader = bodyGrad.createShader(_bounds),
    );
    canvas.drawCircle(
      const Offset(18.5, 19.5),
      18.0,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(
                  alpha: achieved ? 0.28 : (isDark ? 0.06 : 0.30),
                ),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(18.5, 19.5), radius: 18.0),
            ),
    );
    if (achieved) {
      canvas.drawRect(
        _bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.4, -1.4),
            end: Alignment(1.4, 1.4),
            colors: [
              Colors.transparent,
              Color(0x55FFFBEB),
              Color(0x16FFFFFF),
              Colors.transparent,
            ],
            stops: [0.18, 0.42, 0.54, 0.74],
          ).createShader(_bounds),
      );
    }
    canvas.restore();

    canvas.drawPath(
      _pioneerCrest,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFBEB),
                          Color(0xFFE8B464),
                          Color(0xFF5C2E0C),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.54),
                          mutedColor.withValues(alpha: 0.30),
                        ],
                      ))
                .createShader(_bounds),
    );

    canvas.drawCircle(
      center,
      16.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = achieved
            ? const Color(0xFF5C2E0C).withValues(alpha: 0.42)
            : mutedColor.withValues(alpha: 0.32),
    );

    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2.0 + i * math.pi / 4.0;
      final r = i.isEven ? 18.2 : 16.5;
      final pos = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      canvas.drawCircle(
        pos,
        i.isEven ? 1.05 : 0.8,
        Paint()
          ..color = achieved
              ? const Color(0xFFFFF8E1)
              : mutedColor.withValues(alpha: 0.48),
      );
    }

    const bezelR = 13.5;
    const cameoR = 11.9;
    final bezelRect = Rect.fromCircle(center: center, radius: bezelR);
    final cameoRect = Rect.fromCircle(center: center, radius: cameoR);

    canvas.drawCircle(
      center + const Offset(0.0, 0.7),
      bezelR + 0.6,
      Paint()..color = Colors.black.withValues(alpha: achieved ? 0.28 : 0.10),
    );
    canvas.drawCircle(
      center,
      bezelR,
      Paint()
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFBEB),
                          Color(0xFFF3C677),
                          Color(0xFF8C4A19),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.52),
                          mutedColor.withValues(alpha: 0.32),
                        ],
                      ))
                .createShader(bezelRect),
    );
    canvas.drawCircle(
      center,
      cameoR,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.28, -0.32),
                        radius: 1.15,
                        colors: [
                          Color(0xFFFFFFFF),
                          Color(0xFFFFFBF2),
                          Color(0xFFF2E2C4),
                        ],
                        stops: [0.0, 0.62, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF252525), Color(0xFF171717)]
                            : const [Color(0xFFFAFAFA), Color(0xFFE7E7E7)],
                      ))
                .createShader(cameoRect),
    );
    canvas.drawCircle(
      center,
      cameoR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = achieved
            ? const Color(0xFF9A5B25).withValues(alpha: 0.55)
            : mutedColor.withValues(alpha: 0.38),
    );

    canvas.drawPath(
      _pioneerTopStar,
      Paint()
        ..color = achieved
            ? const Color(0xFFFFFBEB)
            : mutedColor.withValues(alpha: 0.58),
    );
    canvas.drawPath(
      _pioneerTopStar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.55
        ..color = achieved
            ? const Color(0xFF8C4A19)
            : mutedColor.withValues(alpha: 0.42),
    );

    final bottomGem = Path()
      ..moveTo(26.0, 44.8)
      ..lineTo(28.0, 46.8)
      ..lineTo(26.0, 48.8)
      ..lineTo(24.0, 46.8)
      ..close();
    canvas.drawPath(
      bottomGem,
      Paint()
        ..color = achieved
            ? const Color(0xFF10B981)
            : mutedColor.withValues(alpha: 0.50),
    );
    canvas.drawPath(
      bottomGem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..color = achieved
            ? const Color(0xFFFFFBEB)
            : mutedColor.withValues(alpha: 0.42),
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(42.2, 13.0),
        2.15,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFB45309),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(9.8, 14.8),
        1.55,
        haloColor: const Color(0xFF10B981),
        lightRayColor: const Color(0xFF047857),
      );
    }
  }

  /// Melukis lencana Penjaga Fajar (`dawn_guard`): jendela cakrawala berbingkai
  /// emas-mawar hangat dengan matahari terbit memancarkan sinar lembut, bulan
  /// sabit tipis fajar, dan bantalan awan lembut di kaki lencana.
  void _paintDawnHorizonBadge(Canvas canvas) {
    const center = Offset(26.0, 30.0);
    const sunCenter = Offset(26.0, 36.0);

    if (achieved) {
      canvas.drawCircle(
        center,
        26.8,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFDBA74).withValues(alpha: 0.42),
              const Color(0xFFFB7185).withValues(alpha: 0.18),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 26.8)),
      );
    }

    canvas.drawShadow(_dawnBody, shadow, 2.8, true);

    final frameGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF333333), Color(0xFF1C1C1C)]
                : const [Color(0xFFF2F2F2), Color(0xFFD7D7D7)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFF4E6),
              Color(0xFFFDBA74),
              Color(0xFFEA7A47),
              Color(0xFF9A3412),
            ],
            stops: [0.0, 0.34, 0.72, 1.0],
          );

    canvas.drawPath(
      _dawnBody,
      Paint()..shader = frameGrad.createShader(_bounds),
    );

    canvas.save();
    canvas.clipPath(_dawnSkyWindow);

    final skyRect = const Rect.fromLTWH(10.0, 9.0, 32.0, 33.0);
    final skyGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF1A1A1A), Color(0xFF282828)]
                : const [Color(0xFFDFDFDF), Color(0xFFF4F4F4)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3D245A),
              Color(0xFFB84E6F),
              Color(0xFFF59E56),
              Color(0xFFFEF3C7),
            ],
            stops: [0.0, 0.36, 0.74, 1.0],
          );
    canvas.drawRect(skyRect, Paint()..shader = skyGrad.createShader(skyRect));

    if (achieved) {
      canvas.drawCircle(
        sunCenter,
        15.0,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFFBEB).withValues(alpha: 0.78),
              const Color(0xFFFDE68A).withValues(alpha: 0.34),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(Rect.fromCircle(center: sunCenter, radius: 15.0)),
      );
    }

    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.45
      ..strokeCap = StrokeCap.round
      ..color = achieved
          ? const Color(0xFFFFFBEB).withValues(alpha: 0.92)
          : mutedColor.withValues(alpha: 0.56);
    for (var i = 0; i < 7; i++) {
      final angle = -math.pi * 0.86 + i * (math.pi * 0.72 / 6.0);
      final p1 = Offset(
        sunCenter.dx + 9.4 * math.cos(angle),
        sunCenter.dy + 9.4 * math.sin(angle),
      );
      final p2 = Offset(
        sunCenter.dx + 12.6 * math.cos(angle),
        sunCenter.dy + 12.6 * math.sin(angle),
      );
      canvas.drawLine(p1, p2, rayPaint);
    }

    canvas.drawCircle(
      sunCenter,
      7.4,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.2, -0.3),
                        radius: 1.0,
                        colors: [
                          Color(0xFFFFFFFF),
                          Color(0xFFFEF08A),
                          Color(0xFFF59E0B),
                        ],
                        stops: [0.0, 0.55, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? const [Color(0xFF474747), Color(0xFF313131)]
                            : const [Color(0xFFD6D6D6), Color(0xFFBEBEBE)],
                      ))
                .createShader(Rect.fromCircle(center: sunCenter, radius: 7.4)),
    );
    canvas.drawCircle(
      sunCenter,
      7.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = achieved
            ? const Color(0xFFFFFBEB)
            : mutedColor.withValues(alpha: 0.58),
    );

    canvas.drawPath(
      _dawnCrescent,
      Paint()
        ..color = achieved
            ? const Color(0xFFFFFBEB)
            : mutedColor.withValues(alpha: 0.65),
    );
    canvas.drawPath(
      _dawnMorningStar,
      Paint()
        ..color = achieved
            ? const Color(0xFFFEF08A)
            : mutedColor.withValues(alpha: 0.55),
    );

    final horizonHill = Path()
      ..moveTo(9.0, 37.8)
      ..quadraticBezierTo(26.0, 34.4, 43.0, 37.8)
      ..lineTo(43.0, 42.5)
      ..lineTo(9.0, 42.5)
      ..close();
    canvas.drawPath(
      horizonHill,
      Paint()
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFD96B6B), Color(0xFF8C3352)],
                      )
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? const [Color(0xFF333333), Color(0xFF232323)]
                            : const [Color(0xFFC9C9C9), Color(0xFFB5B5B5)],
                      ))
                .createShader(const Rect.fromLTWH(9.0, 34.0, 34.0, 9.0)),
    );

    canvas.restore();

    canvas.drawPath(
      _dawnSkyWindow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..color = achieved
            ? const Color(0xFFFFEDD5).withValues(alpha: 0.72)
            : mutedColor.withValues(alpha: 0.42),
    );

    final cloudRect = const Rect.fromLTWH(7.0, 37.0, 38.0, 16.0);
    final cloudGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF363636), Color(0xFF212121)]
                : const [Color(0xFFFAFAFA), Color(0xFFE0E0E0)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFDF8), Color(0xFFFED7AA), Color(0xFFFDBA74)],
            stops: [0.0, 0.58, 1.0],
          );
    canvas.drawPath(
      _dawnCloudBase,
      Paint()..shader = cloudGrad.createShader(cloudRect),
    );
    canvas.drawPath(
      _dawnCloudBase,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFFD97706).withValues(alpha: 0.45)
            : mutedColor.withValues(alpha: 0.48),
    );

    canvas.drawPath(
      Path()
        ..moveTo(21.4, 42.2)
        ..quadraticBezierTo(26.0, 39.8, 30.6, 42.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeCap = StrokeCap.round
        ..color = achieved
            ? Colors.white.withValues(alpha: 0.85)
            : mutedColor.withValues(alpha: 0.34),
    );

    canvas.drawPath(
      _dawnBody,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFBEB),
                          Color(0xFFFDBA74),
                          Color(0xFF9A3412),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.52),
                          mutedColor.withValues(alpha: 0.28),
                        ],
                      ))
                .createShader(_bounds),
    );

    canvas.drawPath(
      _dawnTopFinial,
      Paint()
        ..color = achieved
            ? (isDark ? const Color(0xFFFFFBEB) : const Color(0xFFEA580C))
            : mutedColor.withValues(alpha: 0.52),
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(42.8, 14.0),
        2.05,
        haloColor: const Color(0xFFF97316),
        lightRayColor: const Color(0xFFEA580C),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(9.2, 16.4),
        1.5,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
    }
  }

  /// Melukis lencana Penjaga Malam (`night_guard`): lentera malam membulat
  /// bergantung dengan nyala lilin hangat di dalam jendela kaca lengkung,
  /// diapit bulan sabit dan bintang pada palet malam tenang yang tetap jelas
  /// saat terkunci.
  void _paintNightLanternBadge(Canvas canvas) {
    const lanternCenter = Offset(26.0, 31.0);

    if (achieved) {
      canvas.drawCircle(
        lanternCenter,
        26.5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF6366F1).withValues(alpha: 0.32),
              const Color(0xFF1E1B4B).withValues(alpha: 0.16),
              Colors.transparent,
            ],
            stops: const [0.0, 0.58, 1.0],
          ).createShader(Rect.fromCircle(center: lanternCenter, radius: 26.5)),
      );
    }

    canvas.drawCircle(
      const Offset(26.0, 6.2),
      2.3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.45
        ..color = achieved
            ? const Color(0xFFC7D2FE)
            : mutedColor.withValues(alpha: 0.56),
    );

    canvas.drawShadow(_nightLanternBody, shadow, 2.8, true);

    final metalGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF343434), Color(0xFF1E1E1E)]
                : const [Color(0xFFEBEBEB), Color(0xFFD0D0D0)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF818CF8),
              Color(0xFF3730A3),
              Color(0xFF1E1B4B),
              Color(0xFF0F172A),
            ],
            stops: [0.0, 0.32, 0.72, 1.0],
          );

    canvas.drawPath(
      _nightLanternBody,
      Paint()..shader = metalGrad.createShader(_bounds),
    );

    canvas.save();
    canvas.clipPath(_nightLanternGlass);
    final glassRect = const Rect.fromLTWH(13.0, 20.0, 26.0, 24.5);
    final glassGrad = !achieved
        ? RadialGradient(
            center: const Alignment(0.0, 0.05),
            radius: 0.95,
            colors: isDark
                ? const [Color(0xFF2B2B2B), Color(0xFF161616)]
                : const [Color(0xFFFAFAFA), Color(0xFFE2E2E2)],
          )
        : const RadialGradient(
            center: Alignment(0.0, 0.08),
            radius: 0.98,
            colors: [
              Color(0xFFFFFDF5),
              Color(0xFFFEF08A),
              Color(0xFFF59E0B),
              Color(0xFF4338CA),
              Color(0xFF1E1B4B),
            ],
            stops: [0.0, 0.28, 0.56, 0.84, 1.0],
          );
    canvas.drawRect(
      glassRect,
      Paint()..shader = glassGrad.createShader(glassRect),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(23.6, 37.8, 4.8, 5.8),
        const Radius.circular(1.0),
      ),
      Paint()
        ..color = achieved
            ? const Color(0xFFFEF3C7)
            : mutedColor.withValues(alpha: 0.42),
    );

    canvas.drawPath(
      _nightLanternFlame,
      Paint()
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFFFFFFF),
                          Color(0xFFFEF08A),
                          Color(0xFFF59E0B),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.70),
                          mutedColor.withValues(alpha: 0.52),
                        ],
                      ))
                .createShader(const Rect.fromLTWH(22.0, 25.5, 8.0, 12.0)),
    );
    if (achieved) {
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(26.0, 33.4),
          width: 2.6,
          height: 4.4,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );
    }

    final mullionPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = achieved
          ? const Color(0xFF1E1B4B).withValues(alpha: 0.78)
          : mutedColor.withValues(alpha: 0.55);
    canvas.drawPath(
      Path()
        ..moveTo(20.6, 20.6)
        ..cubicTo(19.2, 27.6, 19.4, 35.8, 21.2, 43.8),
      mullionPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(31.4, 20.6)
        ..cubicTo(32.8, 27.6, 32.6, 35.8, 30.8, 43.8),
      mullionPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(19.6, 27.6)
        ..cubicTo(21.4, 21.8, 30.6, 21.8, 32.4, 27.6),
      mullionPaint..strokeWidth = 1.0,
    );

    canvas.restore();

    canvas.drawPath(
      _nightLanternGlass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = achieved
            ? const Color(0xFFE0E7FF).withValues(alpha: 0.65)
            : mutedColor.withValues(alpha: 0.48),
    );

    canvas.drawPath(
      _nightLanternDome,
      Paint()..shader = metalGrad.createShader(_bounds),
    );
    canvas.drawPath(
      Path()
        ..moveTo(26.0, 9.0)
        ..quadraticBezierTo(21.8, 13.4, 20.4, 19.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = achieved
            ? const Color(0xFFC7D2FE).withValues(alpha: 0.45)
            : mutedColor.withValues(alpha: 0.36),
    );
    canvas.drawPath(
      Path()
        ..moveTo(26.0, 9.0)
        ..quadraticBezierTo(30.2, 13.4, 31.6, 19.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = achieved
            ? const Color(0xFFC7D2FE).withValues(alpha: 0.45)
            : mutedColor.withValues(alpha: 0.36),
    );

    canvas.drawPath(
      _nightLanternBase,
      Paint()..shader = metalGrad.createShader(_bounds),
    );
    canvas.drawLine(
      const Offset(16.6, 47.4),
      const Offset(35.4, 47.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeCap = StrokeCap.round
        ..color = achieved
            ? const Color(0xFFFDE68A).withValues(alpha: 0.75)
            : mutedColor.withValues(alpha: 0.44),
    );

    canvas.drawCircle(
      const Offset(26.0, 54.6),
      1.6,
      Paint()
        ..color = achieved
            ? const Color(0xFFFDE68A)
            : mutedColor.withValues(alpha: 0.54),
    );

    canvas.drawPath(
      _nightLanternBody,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFE0E7FF),
                          Color(0xFF818CF8),
                          Color(0xFF1E1B4B),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.56),
                          mutedColor.withValues(alpha: 0.32),
                        ],
                      ))
                .createShader(_bounds),
    );

    final moonFill = achieved
        ? (isDark ? const Color(0xFFFEF08A) : const Color(0xFFF59E0B))
        : mutedColor.withValues(alpha: 0.62);
    final moonStroke = achieved
        ? (isDark ? const Color(0xFFF59E0B) : const Color(0xFF3730A3))
        : mutedColor.withValues(alpha: 0.45);
    canvas.drawPath(_nightMoon, Paint()..color = moonFill);
    canvas.drawPath(
      _nightMoon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..color = moonStroke.withValues(alpha: 0.70),
    );

    final starFill = achieved
        ? (isDark ? const Color(0xFFFFFDF5) : const Color(0xFF4338CA))
        : mutedColor.withValues(alpha: 0.58);
    canvas.drawPath(_nightStarLeft, Paint()..color = starFill);
    canvas.drawPath(
      _nightStarRight,
      Paint()
        ..color = achieved
            ? (isDark ? const Color(0xFFFDE68A) : const Color(0xFFD97706))
            : mutedColor.withValues(alpha: 0.50),
    );
    canvas.drawCircle(
      const Offset(8.8, 32.8),
      1.05,
      Paint()
        ..color = achieved
            ? (isDark ? const Color(0xFFC7D2FE) : const Color(0xFF6366F1))
            : mutedColor.withValues(alpha: 0.46),
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(37.0, 21.8),
        1.55,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
    }
  }

  /// Melukis lencana Pendukung Qurafy (`supporter_qurafy`): permata potongan
  /// emerald-cut berbingkai bezel emas dengan delapan faset mahkota bertingkat,
  /// cakar pengikat sudut, kilau kristal, dan meja tengah untuk ikon hati-tangan.
  void _paintSupporterGemBadge(Canvas canvas) {
    const center = Offset(26.0, 30.0);

    if (achieved) {
      canvas.drawCircle(
        center,
        26.5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: 0.48),
              const Color(0xFFF59E0B).withValues(alpha: 0.20),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 26.5)),
      );
    }

    canvas.drawShadow(_supporterGemOuter, shadow, 3.0, true);

    final bezelGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF363636), Color(0xFF1D1D1D)]
                : const [Color(0xFFF3F3F3), Color(0xFFD5D5D5)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFDF5),
              Color(0xFFF7C852),
              Color(0xFFC26B09),
              Color(0xFF78350F),
            ],
            stops: [0.0, 0.30, 0.72, 1.0],
          );

    canvas.drawPath(
      _supporterGemOuter,
      Paint()..shader = bezelGrad.createShader(_bounds),
    );

    canvas.drawPath(
      _supporterGemOuter,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.miter
        ..strokeMiterLimit = 3.0
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFEF8),
                          Color(0xFFFDE68A),
                          Color(0xFF78350F),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.54),
                          mutedColor.withValues(alpha: 0.30),
                        ],
                      ))
                .createShader(_bounds),
    );

    final achievedFacetPairs = const <(Color, Color)>[
      (Color(0xFFFFFDF5), Color(0xFFFDE68A)),
      (Color(0xFFFDE68A), Color(0xFFF59E0B)),
      (Color(0xFFE59819), Color(0xFFA14908)),
      (Color(0xFF92400E), Color(0xFF5C2606)),
      (Color(0xFF78350F), Color(0xFFB45309)),
      (Color(0xFFB45309), Color(0xFF78350F)),
      (Color(0xFFFCD34D), Color(0xFFD97706)),
      (Color(0xFFFFFEF8), Color(0xFFFCD34D)),
    ];
    final lockedFacetPairs = isDark
        ? const <(Color, Color)>[
            (Color(0xFF3C3C3C), Color(0xFF2D2D2D)),
            (Color(0xFF343434), Color(0xFF262626)),
            (Color(0xFF2B2B2B), Color(0xFF202020)),
            (Color(0xFF222222), Color(0xFF181818)),
            (Color(0xFF1E1E1E), Color(0xFF262626)),
            (Color(0xFF262626), Color(0xFF1B1B1B)),
            (Color(0xFF333333), Color(0xFF252525)),
            (Color(0xFF3F3F3F), Color(0xFF2F2F2F)),
          ]
        : const <(Color, Color)>[
            (Color(0xFFFAFAFA), Color(0xFFEAEAEA)),
            (Color(0xFFF1F1F1), Color(0xFFDFDFDF)),
            (Color(0xFFE6E6E6), Color(0xFFD5D5D5)),
            (Color(0xFFD8D8D8), Color(0xFFC8C8C8)),
            (Color(0xFFD4D4D4), Color(0xFFDFDFDF)),
            (Color(0xFFDDDDDD), Color(0xFFCCCCCC)),
            (Color(0xFFEDEDED), Color(0xFFDBDBDB)),
            (Color(0xFFFFFFFF), Color(0xFFECECEC)),
          ];
    final facetPairs = achieved ? achievedFacetPairs : lockedFacetPairs;

    for (var i = 0; i < 8; i++) {
      final next = (i + 1) % 8;
      final g1 = _supporterGemGirdleVertices[i];
      final g2 = _supporterGemGirdleVertices[next];
      final t2 = _supporterGemTableVertices[next];
      final t1 = _supporterGemTableVertices[i];
      final facetPath = Path()
        ..moveTo(g1.dx, g1.dy)
        ..lineTo(g2.dx, g2.dy)
        ..lineTo(t2.dx, t2.dy)
        ..lineTo(t1.dx, t1.dy)
        ..close();
      final pair = facetPairs[i];
      canvas.drawPath(
        facetPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [pair.$1, pair.$2],
          ).createShader(facetPath.getBounds()),
      );
    }

    final tableBounds = _supporterGemTable.getBounds();
    canvas.save();
    canvas.clipPath(_supporterGemTable);
    canvas.drawPath(
      _supporterGemTable,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.22, -0.32),
                        radius: 1.16,
                        colors: [
                          Color(0xFFE59B1F),
                          Color(0xFFC26A0B),
                          Color(0xFF7C3206),
                        ],
                        stops: [0.0, 0.56, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF252525), Color(0xFF151515)]
                            : const [Color(0xFFE8E8E8), Color(0xFFD3D3D3)],
                      ))
                .createShader(tableBounds),
    );
    if (achieved) {
      canvas.drawRect(
        tableBounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.25, -1.25),
            end: Alignment(1.25, 1.25),
            colors: [
              Colors.transparent,
              Color(0x46FFFBEB),
              Color(0x14FFFFFF),
              Colors.transparent,
            ],
            stops: [0.14, 0.36, 0.50, 0.72],
          ).createShader(tableBounds),
      );
      canvas.drawPath(
        _supporterGemTableEcho,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.65
          ..strokeJoin = StrokeJoin.miter
          ..color = const Color(0xFFFFFBEB).withValues(alpha: 0.22),
      );
    }
    canvas.restore();

    final ridgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.72
      ..color = achieved
          ? const Color(0xFFFFFBEB).withValues(alpha: 0.52)
          : mutedColor.withValues(alpha: 0.34);
    for (var i = 0; i < 8; i++) {
      canvas.drawLine(
        _supporterGemGirdleVertices[i],
        _supporterGemTableVertices[i],
        ridgePaint,
      );
    }

    canvas.drawPath(
      _supporterGemGirdle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeJoin = StrokeJoin.miter
        ..strokeMiterLimit = 3.0
        ..color = achieved
            ? const Color(0xFF78350F).withValues(alpha: 0.56)
            : mutedColor.withValues(alpha: 0.42),
    );

    canvas.drawPath(
      _supporterGemTable,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.92
        ..strokeJoin = StrokeJoin.miter
        ..strokeMiterLimit = 3.0
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFDF5),
                          Color(0xFFFDE68A),
                          Color(0xFFD97706),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          mutedColor.withValues(alpha: 0.50),
                          mutedColor.withValues(alpha: 0.30),
                        ],
                      ))
                .createShader(tableBounds),
    );

    const chamferIndices = [1, 3, 5, 7];
    final prongShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = Colors.black.withValues(alpha: achieved ? 0.28 : 0.12);
    final prongPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.05
      ..strokeCap = StrokeCap.round
      ..shader = bezelGrad.createShader(_bounds);
    final prongHighlight = Paint()
      ..color = achieved
          ? const Color(0xFFFFFDF5).withValues(alpha: 0.85)
          : mutedColor.withValues(alpha: 0.45);

    for (final index in chamferIndices) {
      final next = (index + 1) % 8;
      final outerMid = Offset.lerp(
        _supporterGemOuterVertices[index],
        _supporterGemOuterVertices[next],
        0.5,
      )!;
      final girdleMid = Offset.lerp(
        _supporterGemGirdleVertices[index],
        _supporterGemGirdleVertices[next],
        0.5,
      )!;
      final start = Offset.lerp(outerMid, girdleMid, -0.08)!;
      final end = Offset.lerp(outerMid, girdleMid, 1.18)!;
      canvas.drawLine(
        start + const Offset(0.0, 0.45),
        end + const Offset(0.0, 0.45),
        prongShadow,
      );
      canvas.drawLine(start, end, prongPaint);
      canvas.drawCircle(Offset.lerp(start, end, 0.35)!, 0.55, prongHighlight);
    }

    for (final studY in const [5.8, 54.2]) {
      final stud = Path()
        ..moveTo(26.0, studY - 1.05)
        ..lineTo(27.25, studY)
        ..lineTo(26.0, studY + 1.05)
        ..lineTo(24.75, studY)
        ..close();
      canvas.drawPath(
        stud,
        Paint()
          ..color = achieved
              ? const Color(0xFFFFFDF5)
              : mutedColor.withValues(alpha: 0.55),
      );
    }

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(40.8, 13.6),
        2.2,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(11.2, 45.2),
        1.55,
        haloColor: const Color(0xFFFBBF24),
        lightRayColor: const Color(0xFFB45309),
      );
    }
  }

  /// Melukis koin emas 24K Anggota Pro (`sovereign`) ber-bezel bergelombang
  /// halus (*fluted bezel*) dengan skala detail adaptif: pada ukuran penuh
  /// (`detailed == true`, >= 34 px) menampilkan ukiran alur bezel, cincin
  /// relief bertingkat, untaian daun laurel berpasangan, kait bawah, dan kilau
  /// bintang adaptif; pada ukuran kecil (< 34 px) menyederhanakan ornamen
  /// mikro agar siluet bezel, gradasi emas, dan mahkota tengah tetap tajam.
  void _paintSovereignBadge(Canvas canvas, {required bool detailed}) {
    const coinCenter = Offset(26.0, 30.0);
    const bezelOuterRadius = 24.5;
    const innerRadius = 18.25;
    final bezelRect = Rect.fromCircle(
      center: coinCenter,
      radius: bezelOuterRadius,
    );
    final innerRect = Rect.fromCircle(center: coinCenter, radius: innerRadius);
    final innerDiscPath = Path()..addOval(innerRect);

    if (achieved && detailed) {
      canvas.drawCircle(
        coinCenter,
        27.0,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: isDark ? 0.50 : 0.36),
              const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.22 : 0.14),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: coinCenter, radius: 27.0)),
      );
    }

    canvas.drawShadow(_sovereign, shadow, detailed ? 3.0 : 1.4, true);

    final bezelGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF3E3E3E),
                    Color(0xFF282828),
                    Color(0xFF1A1A1A),
                  ]
                : const [
                    Color(0xFFF6F6F6),
                    Color(0xFFE3E3E3),
                    Color(0xFFCCCCCC),
                  ],
            stops: const [0.0, 0.52, 1.0],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFDF0),
              Color(0xFFFAD362),
              Color(0xFFD97B08),
              Color(0xFF8A4004),
            ],
            stops: [0.0, 0.32, 0.72, 1.0],
          );

    canvas.drawPath(
      _sovereign,
      Paint()..shader = bezelGrad.createShader(bezelRect),
    );

    canvas.save();
    canvas.clipPath(_sovereign);

    if (detailed) {
      for (var k = 0; k < 20; k++) {
        final valleyAngle = (k + 0.5) * 2.0 * math.pi / 20.0;
        canvas.drawLine(
          Offset(
            coinCenter.dx + 19.9 * math.cos(valleyAngle),
            coinCenter.dy + 19.9 * math.sin(valleyAngle),
          ),
          Offset(
            coinCenter.dx + 22.1 * math.cos(valleyAngle),
            coinCenter.dy + 22.1 * math.sin(valleyAngle),
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.65
            ..strokeCap = StrokeCap.round
            ..color = achieved
                ? const Color(0xFF6B2F04).withValues(alpha: 0.32)
                : mutedColor.withValues(alpha: isDark ? 0.28 : 0.24),
        );

        final crestAngle = k * 2.0 * math.pi / 20.0;
        final lightFactor =
            ((-math.cos(crestAngle) - math.sin(crestAngle)) * 0.35 + 0.5).clamp(
              0.0,
              1.0,
            );
        canvas.drawLine(
          Offset(
            coinCenter.dx + 20.3 * math.cos(crestAngle),
            coinCenter.dy + 20.3 * math.sin(crestAngle),
          ),
          Offset(
            coinCenter.dx + 23.6 * math.cos(crestAngle),
            coinCenter.dy + 23.6 * math.sin(crestAngle),
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.72
            ..strokeCap = StrokeCap.round
            ..color = achieved
                ? const Color(0xFFFFFDF5)
                      .withValues(alpha: 0.14 + 0.42 * lightFactor)
                : Colors.white.withValues(
                    alpha: (isDark ? 0.09 : 0.38) * lightFactor,
                  ),
        );
      }
    }

    if (achieved) {
      canvas.drawRect(
        bezelRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.3, -1.3),
            end: Alignment(1.3, 1.3),
            colors: [
              Colors.transparent,
              Color(0x52FFFDF5),
              Color(0x14FFFFFF),
              Colors.transparent,
            ],
            stops: [0.16, 0.38, 0.52, 0.72],
          ).createShader(bezelRect),
      );
    }
    canvas.restore();

    canvas.drawPath(
      _sovereign,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = detailed ? 1.25 : 1.65
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFEF8),
                          Color(0xFFFDE68A),
                          Color(0xFFD97706),
                          Color(0xFF6B2F04),
                        ],
                        stops: [0.0, 0.35, 0.72, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          mutedColor.withValues(alpha: isDark ? 0.58 : 0.48),
                          mutedColor.withValues(alpha: isDark ? 0.26 : 0.28),
                        ],
                      ))
                .createShader(bezelRect),
    );

    canvas.drawCircle(
      coinCenter,
      19.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = detailed ? 1.25 : 1.45
        ..color = achieved
            ? const Color(0xFF5C2604).withValues(alpha: 0.58)
            : mutedColor.withValues(alpha: isDark ? 0.42 : 0.36),
    );

    canvas.drawCircle(
      coinCenter,
      18.85,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = detailed ? 1.35 : 1.55
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFEF5),
                          Color(0xFFF8CB54),
                          Color(0xFF92400E),
                        ],
                        stops: [0.0, 0.48, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF5A5A5A), Color(0xFF2E2E2E)]
                            : const [Color(0xFFFFFFFF), Color(0xFFBDBDBD)],
                      ))
                .createShader(innerRect),
    );

    canvas.save();
    canvas.clipPath(innerDiscPath);
    canvas.drawCircle(
      coinCenter,
      innerRadius,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.28, -0.34),
                        radius: 1.15,
                        colors: [
                          Color(0xFFFDE07A),
                          Color(0xFFE79D1B),
                          Color(0xFFB95D07),
                          Color(0xFF783106),
                        ],
                        stops: [0.0, 0.38, 0.76, 1.0],
                      )
                    : RadialGradient(
                        center: const Alignment(-0.28, -0.34),
                        radius: 1.15,
                        colors: isDark
                            ? const [
                                Color(0xFF2E2E2E),
                                Color(0xFF212121),
                                Color(0xFF151515),
                              ]
                            : const [
                                Color(0xFFECECEC),
                                Color(0xFFDDDDDD),
                                Color(0xFFC9C9C9),
                              ],
                        stops: const [0.0, 0.55, 1.0],
                      ))
                .createShader(innerRect),
    );

    if (achieved) {
      canvas.drawRect(
        innerRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.25, -1.25),
            end: Alignment(1.25, 1.25),
            colors: [
              Colors.transparent,
              Color(0x3CFFFDF5),
              Color(0x10FFFFFF),
              Colors.transparent,
            ],
            stops: [0.12, 0.34, 0.48, 0.70],
          ).createShader(innerRect),
      );
      canvas.drawCircle(
        coinCenter,
        9.6,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF783106).withValues(alpha: 0.22),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: coinCenter, radius: 9.6)),
      );
    }

    canvas.drawCircle(
      coinCenter,
      innerRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            achieved
                ? const Color(0xFF5C2403).withValues(alpha: 0.24)
                : Colors.black.withValues(alpha: isDark ? 0.22 : 0.10),
          ],
          stops: const [0.78, 1.0],
        ).createShader(innerRect),
    );
    canvas.restore();

    if (!detailed) return;

    canvas.drawCircle(
      coinCenter,
      17.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.62
        ..color = achieved
            ? const Color(0xFFFFF8DC).withValues(alpha: 0.40)
            : mutedColor.withValues(alpha: isDark ? 0.26 : 0.24),
    );

    _paintSovereignLaurel(canvas, coinCenter);

    if (achieved) {
      _drawSovereignCenterStar(canvas, const Offset(26.0, 15.1), 2.05);
      _drawSpecialSparkle(
        canvas,
        const Offset(40.6, 15.2),
        2.15,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(11.4, 43.2),
        1.55,
        haloColor: const Color(0xFFFBBF24),
        lightRayColor: const Color(0xFFB45309),
      );
    }
  }

  /// Melukis untaian laurel kiri-kanan berdaun berpasangan dengan bayangan
  /// relief timbul dan kait berlian di bagian bawah koin `sovereign`.
  void _paintSovereignLaurel(Canvas canvas, Offset coinCenter) {
    const stemRadius = 14.0;
    final stemColor = achieved
        ? const Color(0xFFFFF9E2).withValues(alpha: 0.94)
        : mutedColor.withValues(alpha: isDark ? 0.62 : 0.56);
    final outerLeafColor = achieved
        ? const Color(0xFFFFFDF4).withValues(alpha: 0.96)
        : (isDark ? const Color(0xFF6B6B6B) : const Color(0xFFA3A3A3));
    final innerLeafColor = achieved
        ? const Color(0xFFFDE89B).withValues(alpha: 0.92)
        : (isDark ? const Color(0xFF595959) : const Color(0xFFB5B5B5));
    final wreathShadow = achieved
        ? const Color(0xFF5C2604).withValues(alpha: 0.48)
        : Colors.black.withValues(alpha: isDark ? 0.34 : 0.13);

    void drawLeaf(
      Offset base,
      double dirAngle,
      double length,
      double spread,
      Color fillColor,
    ) {
      final tip = Offset(
        base.dx + length * math.cos(dirAngle),
        base.dy + length * math.sin(dirAngle),
      );
      final ctrlLen = length * 0.56;
      final c1 = Offset(
        base.dx + ctrlLen * math.cos(dirAngle - spread),
        base.dy + ctrlLen * math.sin(dirAngle - spread),
      );
      final c2 = Offset(
        base.dx + ctrlLen * math.cos(dirAngle + spread),
        base.dy + ctrlLen * math.sin(dirAngle + spread),
      );
      final leaf = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(c1.dx, c1.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(c2.dx, c2.dy, base.dx, base.dy)
        ..close();

      canvas.drawPath(
        leaf.shift(const Offset(0.0, 0.45)),
        Paint()..color = wreathShadow,
      );
      canvas.drawPath(leaf, Paint()..color = fillColor);
    }

    for (final side in const [-1.0, 1.0]) {
      final stem = Path();
      const stemSteps = 24;
      for (var i = 0; i <= stemSteps; i++) {
        final t = i / stemSteps;
        final a = math.pi / 2.0 + side * (0.11 + t * 2.27);
        final px = coinCenter.dx + stemRadius * math.cos(a);
        final py = coinCenter.dy + stemRadius * math.sin(a);
        if (i == 0) {
          stem.moveTo(px, py);
        } else {
          stem.lineTo(px, py);
        }
      }

      canvas.drawPath(
        stem.shift(const Offset(0.0, 0.55)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.92
          ..strokeCap = StrokeCap.round
          ..color = wreathShadow,
      );
      canvas.drawPath(
        stem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.82
          ..strokeCap = StrokeCap.round
          ..color = stemColor,
      );

      for (var k = 0; k < 5; k++) {
        final tOuter = 0.16 + k * 0.185;
        final aOuter = math.pi / 2.0 + side * (0.11 + tOuter * 2.27);
        final outerBase = Offset(
          coinCenter.dx + stemRadius * math.cos(aOuter),
          coinCenter.dy + stemRadius * math.sin(aOuter),
        );
        final forwardOuter = aOuter + side * (math.pi / 2.0);
        drawLeaf(
          outerBase,
          forwardOuter - side * 0.42,
          3.35,
          0.46,
          outerLeafColor,
        );

        final tInner = (tOuter + 0.03).clamp(0.0, 0.96);
        final aInner = math.pi / 2.0 + side * (0.11 + tInner * 2.27);
        final innerBase = Offset(
          coinCenter.dx + stemRadius * math.cos(aInner),
          coinCenter.dy + stemRadius * math.sin(aInner),
        );
        final forwardInner = aInner + side * (math.pi / 2.0);
        drawLeaf(
          innerBase,
          forwardInner + side * 0.36,
          2.65,
          0.44,
          innerLeafColor,
        );
      }

      final tipAngle = math.pi / 2.0 + side * 2.38;
      final tipBase = Offset(
        coinCenter.dx + stemRadius * math.cos(tipAngle),
        coinCenter.dy + stemRadius * math.sin(tipAngle),
      );
      drawLeaf(
        tipBase,
        tipAngle + side * (math.pi / 2.0) - side * 0.10,
        2.75,
        0.42,
        outerLeafColor,
      );
    }

    final clasp = Path()
      ..moveTo(26.0, 42.7)
      ..lineTo(27.8, 44.1)
      ..lineTo(26.0, 45.5)
      ..lineTo(24.2, 44.1)
      ..close();
    canvas.drawPath(
      clasp.shift(const Offset(0.0, 0.5)),
      Paint()..color = wreathShadow,
    );
    canvas.drawPath(clasp, Paint()..color = outerLeafColor);
    if (achieved) {
      canvas.drawCircle(
        const Offset(26.0, 43.8),
        0.55,
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );
    }
  }

  /// Melukis bintang puncak empat sinar di atas mahkota tengah koin `sovereign`
  /// agar berkilau bersih di atas sumur emas baik di tema terang maupun gelap.
  void _drawSovereignCenterStar(Canvas canvas, Offset center, double r) {
    canvas.drawCircle(
      center,
      r * 1.15,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFDE68A).withValues(alpha: 0.56),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.15)),
    );
    final rayPath = Path()
      ..moveTo(center.dx, center.dy - r * 1.55)
      ..lineTo(center.dx + r * 0.28, center.dy)
      ..lineTo(center.dx, center.dy + r * 1.55)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close()
      ..moveTo(center.dx - r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.28)
      ..lineTo(center.dx + r * 1.55, center.dy)
      ..lineTo(center.dx, center.dy - r * 0.28)
      ..close();
    canvas.drawPath(
      rayPath.shift(const Offset(0.0, 0.35)),
      Paint()..color = const Color(0xFF5C2604).withValues(alpha: 0.35),
    );
    canvas.drawPath(
      rayPath,
      Paint()..color = const Color(0xFFFFFEF6).withValues(alpha: 0.96),
    );
    canvas.drawCircle(center, r * 0.34, Paint()..color = Colors.white);
  }

  /// Bintang istiqamah 12-sinar bergantian (6 sinar utama + 6 sinar pengapit)
  /// berpusat di `(26.0, 31.2)` untuk lencana puncak 100 hari streak.
  static Path _buildStreakRadiantStar() {
    final path = Path();
    const center = Offset(26.0, 31.2);
    const points = 24;
    for (var i = 0; i < points; i++) {
      final angle = -math.pi / 2.0 + i * math.pi / 12.0;
      final radius = i.isEven ? (i % 4 == 0 ? 22.8 : 20.4) : 15.8;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  /// Lidah api istiqamah ramping di puncak bintang 100 hari streak yang
  /// menyatu dari tepi atas sinar utama hingga puncak `y = 3.0`.
  static Path _buildStreakRadiantFlameOuter() {
    return Path()
      ..moveTo(26.0, 3.0)
      ..cubicTo(29.8, 6.2, 31.0, 10.2, 29.2, 13.4)
      ..cubicTo(28.0, 14.9, 24.0, 14.9, 22.8, 13.4)
      ..cubicTo(21.0, 10.2, 22.2, 6.2, 26.0, 3.0)
      ..close();
  }

  /// Inti nyala api terang di dalam lidah api puncak lencana 100 hari streak.
  static Path _buildStreakRadiantFlameInner() {
    return Path()
      ..moveTo(26.0, 6.1)
      ..cubicTo(28.0, 8.2, 28.4, 10.7, 27.3, 12.4)
      ..cubicTo(26.7, 13.2, 25.3, 13.2, 24.7, 12.4)
      ..cubicTo(23.6, 10.7, 24.0, 8.2, 26.0, 6.1)
      ..close();
  }

  /// Gabungan siluet bintang 12-sinar dan lidah api puncak untuk bayangan utuh.
  static Path _buildStreakRadiantSilhouette() {
    return Path()
      ..addPath(_streakRadiantStar, Offset.zero)
      ..addPath(_streakRadiantFlameOuter, Offset.zero);
  }

  /// Melukis lencana keluarga Streak (`streak_10`–`streak_75`) bergaya polesan
  /// halus ala `sovereign` sambil mempertahankan siluet dasar per tier.
  void _paintStreakPolishedBadge(Canvas canvas) {
    final level = (streakLevel ?? 1).clamp(1, 7);
    switch (shape) {
      case TrophyShape.shield:
        _paintStreakShield(canvas);
      case TrophyShape.octagon:
        _paintStreakOctagon(canvas, isElevated: level >= 3);
      case TrophyShape.rosette:
        _paintStreakRosette(canvas, isElevated: level >= 5);
      case TrophyShape.star:
        _paintStreakStar(canvas);
      default:
        _paintStreakShield(canvas);
    }
  }

  /// Melukis perisai `streak_10` (level 1, common) dengan gradasi slate perak
  /// berpahat halus, bevel ganda, puncak belah ketupat mungil, dan kilau tipis.
  void _paintStreakShield(Canvas canvas) {
    canvas.drawShadow(_shield, shadow, 2.8, true);

    final bodyGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF3A3A3A),
                    Color(0xFF262626),
                    Color(0xFF191919),
                  ]
                : const [
                    Color(0xFFF5F5F5),
                    Color(0xFFE3E3E3),
                    Color(0xFFCECECE),
                  ],
            stops: const [0.0, 0.54, 1.0],
          )
        : const RadialGradient(
            center: Alignment(-0.28, -0.38),
            radius: 1.18,
            colors: [
              Color(0xFF6B7D96),
              Color(0xFF4F5F76),
              Color(0xFF313C4B),
              Color(0xFF1F2733),
            ],
            stops: [0.0, 0.36, 0.76, 1.0],
          );

    canvas.drawPath(_shield, Paint()..shader = bodyGrad.createShader(_bounds));

    canvas.save();
    canvas.clipPath(_shield);
    canvas.drawRect(
      _bounds,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1.25, -1.25),
          end: const Alignment(1.25, 1.25),
          colors: achieved
              ? const [
                  Colors.transparent,
                  Color(0x36FFFFFF),
                  Color(0x10FFFFFF),
                  Colors.transparent,
                ]
              : [
                  Colors.transparent,
                  Colors.white.withValues(alpha: isDark ? 0.08 : 0.30),
                  Colors.transparent,
                ],
          stops: achieved
              ? const [0.14, 0.36, 0.50, 0.72]
              : const [0.14, 0.38, 0.68],
        ).createShader(_bounds),
    );
    canvas.drawRect(
      _bounds,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.0, -0.05),
          radius: 0.95,
          colors: [
            Colors.transparent,
            Colors.black.withValues(
              alpha: achieved ? 0.24 : (isDark ? 0.24 : 0.08),
            ),
          ],
          stops: const [0.68, 1.0],
        ).createShader(_bounds),
    );
    canvas.restore();

    canvas.drawPath(
      _shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.55
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFF8FAFC),
                          Color(0xFFCBD5E1),
                          Color(0xFF64748B),
                          Color(0xFF334155),
                        ],
                        stops: [0.0, 0.36, 0.74, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          mutedColor.withValues(alpha: isDark ? 0.56 : 0.46),
                          mutedColor.withValues(alpha: isDark ? 0.26 : 0.28),
                        ],
                      ))
                .createShader(_bounds),
    );

    final innerEcho = _echoOf(_shield);
    canvas.drawPath(
      innerEcho.shift(const Offset(0.0, 0.45)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.black.withValues(
          alpha: achieved ? 0.34 : (isDark ? 0.28 : 0.09),
        ),
    );
    canvas.drawPath(
      innerEcho,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFFE2E8F0).withValues(alpha: 0.52)
            : mutedColor.withValues(alpha: isDark ? 0.32 : 0.30),
    );

    final crestColor = achieved
        ? const Color(0xFFF1F5F9).withValues(alpha: 0.92)
        : mutedColor.withValues(alpha: isDark ? 0.56 : 0.48);
    final reliefShadow = achieved
        ? const Color(0xFF0F172A).withValues(alpha: 0.50)
        : Colors.black.withValues(alpha: isDark ? 0.30 : 0.10);
    _drawStreakDiamond(
      canvas,
      const Offset(26.0, 12.6),
      2.2,
      2.2,
      crestColor,
      reliefShadow,
    );
    _drawStreakChevron(
      canvas,
      const Offset(26.0, 45.2),
      4.4,
      2.6,
      crestColor.withValues(alpha: achieved ? 0.72 : 0.45),
      reliefShadow,
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(42.0, 13.0),
        1.45,
        haloColor: const Color(0xFF94A3B8),
        lightRayColor: const Color(0xFF475569),
      );
    }
  }

  /// Melukis oktagon petrol `streak_20` (level 2, polos elegan) dan `streak_30`
  /// (level 3, `isElevated: true` dengan bingkai ganda ber-paku sudut, puncak
  /// tiga titik bintang, chevron bawah, dan kilau ganda) agar terpisah jelas.
  void _paintStreakOctagon(Canvas canvas, {required bool isElevated}) {
    const center = Offset(26.0, 30.0);
    final octRect = Rect.fromCircle(center: center, radius: 26.0);
    canvas.drawShadow(_octagon, shadow, isElevated ? 3.0 : 2.8, true);

    final bodyGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF3B3B3B),
                    Color(0xFF262626),
                    Color(0xFF191919),
                  ]
                : const [
                    Color(0xFFF6F6F6),
                    Color(0xFFE3E3E3),
                    Color(0xFFCCCCCC),
                  ],
            stops: const [0.0, 0.54, 1.0],
          )
        : RadialGradient(
            center: const Alignment(-0.28, -0.34),
            radius: 1.15,
            colors: isElevated
                ? const [
                    Color(0xFF2B6DA6),
                    Color(0xFF1A4B77),
                    Color(0xFF0E2F4C),
                    Color(0xFF071B2D),
                  ]
                : const [
                    Color(0xFF286599),
                    Color(0xFF1D4D77),
                    Color(0xFF10314E),
                    Color(0xFF081D2F),
                  ],
            stops: const [0.0, 0.38, 0.76, 1.0],
          );

    canvas.drawPath(_octagon, Paint()..shader = bodyGrad.createShader(octRect));

    canvas.save();
    canvas.clipPath(_octagon);
    for (var i = 0; i < 8; i++) {
      final a1 = math.pi / 8.0 + i * math.pi / 4.0;
      final a2 = a1 + math.pi / 4.0;
      final mid = (a1 + a2) / 2.0;
      final light = ((-math.cos(mid) - math.sin(mid)) * 0.35 + 0.5).clamp(
        0.0,
        1.0,
      );
      final facet = Path()
        ..moveTo(
          center.dx + 21.8 * math.cos(a1),
          center.dy + 21.8 * math.sin(a1),
        )
        ..lineTo(
          center.dx + 26.0 * math.cos(a1),
          center.dy + 26.0 * math.sin(a1),
        )
        ..lineTo(
          center.dx + 26.0 * math.cos(a2),
          center.dy + 26.0 * math.sin(a2),
        )
        ..lineTo(
          center.dx + 21.8 * math.cos(a2),
          center.dy + 21.8 * math.sin(a2),
        )
        ..close();
      canvas.drawPath(
        facet,
        Paint()
          ..color = achieved
              ? (light > 0.5
                    ? const Color(0xFFE0F2FE)
                          .withValues(alpha: (light - 0.5) * 0.24)
                    : const Color(0xFF03101D)
                          .withValues(alpha: (0.5 - light) * 0.34))
              : (light > 0.5
                    ? Colors.white.withValues(
                        alpha: (isDark ? 0.06 : 0.24) * (light - 0.5),
                      )
                    : Colors.black.withValues(
                        alpha: (isDark ? 0.20 : 0.08) * (0.5 - light),
                      )),
      );
    }

    canvas.drawRect(
      octRect,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1.25, -1.25),
          end: const Alignment(1.25, 1.25),
          colors: achieved
              ? [
                  Colors.transparent,
                  Color(isElevated ? 0x42FFFFFF : 0x32FFFFFF),
                  const Color(0x10FFFFFF),
                  Colors.transparent,
                ]
              : [
                  Colors.transparent,
                  Colors.white.withValues(alpha: isDark ? 0.08 : 0.28),
                  Colors.transparent,
                ],
          stops: achieved
              ? const [0.14, 0.36, 0.50, 0.72]
              : const [0.14, 0.38, 0.68],
        ).createShader(octRect),
    );
    canvas.drawCircle(
      center,
      25.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            Colors.black.withValues(
              alpha: achieved ? 0.24 : (isDark ? 0.22 : 0.08),
            ),
          ],
          stops: const [0.72, 1.0],
        ).createShader(octRect),
    );
    canvas.restore();

    canvas.drawPath(
      _octagon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isElevated ? 1.65 : 1.5
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? (isElevated
                          ? const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFF8FAFC),
                                Color(0xFFBAE6FD),
                                Color(0xFF7DD3FC),
                                Color(0xFF1E3A5F),
                              ],
                              stops: [0.0, 0.34, 0.68, 1.0],
                            )
                          : const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFE0F2FE),
                                Color(0xFF93C5FD),
                                Color(0xFF335C81),
                                Color(0xFF132A40),
                              ],
                              stops: [0.0, 0.36, 0.72, 1.0],
                            ))
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          mutedColor.withValues(alpha: isDark ? 0.58 : 0.48),
                          mutedColor.withValues(alpha: isDark ? 0.26 : 0.28),
                        ],
                      ))
                .createShader(octRect),
    );

    final reliefShadow = achieved
        ? const Color(0xFF041322).withValues(alpha: 0.52)
        : Colors.black.withValues(alpha: isDark ? 0.32 : 0.10);
    final accentColor = achieved
        ? (isElevated ? const Color(0xFFE0F2FE) : const Color(0xFFBAE6FD))
        : mutedColor.withValues(alpha: isDark ? 0.60 : 0.52);

    canvas.drawPath(
      _octagonEchoOuter.shift(const Offset(0.0, 0.4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round
        ..color = reliefShadow,
    );
    canvas.drawPath(
      _octagonEchoOuter,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isElevated ? 1.05 : 0.9
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? accentColor.withValues(alpha: isElevated ? 0.72 : 0.46)
            : mutedColor.withValues(alpha: isDark ? 0.34 : 0.30),
    );

    if (!isElevated) {
      _drawStreakDiamond(
        canvas,
        const Offset(26.0, 12.2),
        2.1,
        2.1,
        accentColor.withValues(alpha: achieved ? 0.90 : 0.54),
        reliefShadow,
      );
      canvas.drawCircle(
        const Offset(26.0, 47.6),
        1.15,
        Paint()..color = accentColor.withValues(alpha: achieved ? 0.72 : 0.45),
      );
      if (achieved) {
        _drawSpecialSparkle(
          canvas,
          const Offset(42.2, 14.0),
          1.55,
          haloColor: const Color(0xFF38BDF8),
          lightRayColor: const Color(0xFF0284C7),
        );
      }
      return;
    }

    canvas.drawPath(
      _octagonEchoInner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFFFDE68A).withValues(alpha: 0.48)
            : mutedColor.withValues(alpha: isDark ? 0.28 : 0.24),
    );

    final rivetColor = achieved
        ? const Color(0xFFFDF2D2).withValues(alpha: 0.88)
        : mutedColor.withValues(alpha: isDark ? 0.52 : 0.44);
    for (var i = 0; i < 8; i++) {
      final angle = math.pi / 8.0 + i * math.pi / 4.0;
      final pt = Offset(
        center.dx + 22.35 * math.cos(angle),
        center.dy + 22.35 * math.sin(angle),
      );
      canvas.drawCircle(
        pt + const Offset(0.0, 0.35),
        1.05,
        Paint()..color = reliefShadow,
      );
      canvas.drawCircle(pt, 0.95, Paint()..color = rivetColor);
    }

    final starCrestColor = achieved
        ? const Color(0xFFFFFBEB)
        : mutedColor.withValues(alpha: isDark ? 0.62 : 0.52);
    _drawStreakMiniStar(
      canvas,
      const Offset(26.0, 12.0),
      2.35,
      starCrestColor,
      reliefShadow,
    );
    canvas.drawCircle(
      const Offset(20.6, 12.9),
      1.0,
      Paint()..color = rivetColor,
    );
    canvas.drawCircle(
      const Offset(31.4, 12.9),
      1.0,
      Paint()..color = rivetColor,
    );
    _drawStreakChevron(
      canvas,
      const Offset(26.0, 46.8),
      4.8,
      2.5,
      rivetColor,
      reliefShadow,
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(42.6, 13.4),
        1.75,
        haloColor: const Color(0xFF38BDF8),
        lightRayColor: const Color(0xFF0369A1),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(9.6, 45.4),
        1.3,
        haloColor: const Color(0xFFFBBF24),
        lightRayColor: const Color(0xFFB45309),
      );
    }
  }

  /// Melukis roset anggur-emas `streak_40` (level 4, kelopak bersih + bintang
  /// puncak tunggal) dan `streak_50` (level 5, `isElevated: true` dengan mutiara
  /// emas di 8 kelopak, cincin ganda, tiga bintang puncak, dan untaian laurel
  /// bawah tipis) agar keduanya mudah dibedakan pada 48–64 px.
  void _paintStreakRosette(Canvas canvas, {required bool isElevated}) {
    const center = Offset(26.0, 30.0);
    final outerRect = Rect.fromCircle(center: center, radius: 26.5);
    const wellRadius = 16.4;
    final wellRect = Rect.fromCircle(center: center, radius: wellRadius);
    final wellPath = Path()..addOval(wellRect);

    if (achieved && isElevated) {
      canvas.drawCircle(
        center,
        26.5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFD3B072).withValues(alpha: isDark ? 0.28 : 0.18),
              Colors.transparent,
            ],
            stops: const [0.35, 1.0],
          ).createShader(outerRect),
      );
    }

    canvas.drawShadow(_rosette, shadow, isElevated ? 3.0 : 2.8, true);

    final bezelGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF3C3C3C),
                    Color(0xFF272727),
                    Color(0xFF191919),
                  ]
                : const [
                    Color(0xFFF6F6F6),
                    Color(0xFFE3E3E3),
                    Color(0xFFCCCCCC),
                  ],
            stops: const [0.0, 0.54, 1.0],
          )
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isElevated
                ? const [
                    Color(0xFF962E54),
                    Color(0xFF6B1F3A),
                    Color(0xFF3E0F20),
                    Color(0xFF220711),
                  ]
                : const [
                    Color(0xFF87294B),
                    Color(0xFF671E38),
                    Color(0xFF3F1021),
                    Color(0xFF250813),
                  ],
            stops: const [0.0, 0.36, 0.74, 1.0],
          );

    canvas.drawPath(
      _rosette,
      Paint()..shader = bezelGrad.createShader(outerRect),
    );

    canvas.save();
    canvas.clipPath(_rosette);
    for (var k = 0; k < 8; k++) {
      final valleyAngle = (k + 0.5) * 2.0 * math.pi / 8.0;
      canvas.drawLine(
        Offset(
          center.dx + 17.4 * math.cos(valleyAngle),
          center.dy + 17.4 * 1.05 * math.sin(valleyAngle),
        ),
        Offset(
          center.dx + 20.6 * math.cos(valleyAngle),
          center.dy + 20.6 * 1.05 * math.sin(valleyAngle),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85
          ..strokeCap = StrokeCap.round
          ..color = achieved
              ? const Color(0xFF1A040C).withValues(alpha: 0.42)
              : mutedColor.withValues(alpha: isDark ? 0.30 : 0.24),
      );

      final crestAngle = k * 2.0 * math.pi / 8.0;
      final light =
          ((-math.cos(crestAngle) - math.sin(crestAngle)) * 0.35 + 0.5).clamp(
            0.0,
            1.0,
          );
      canvas.drawLine(
        Offset(
          center.dx + 18.2 * math.cos(crestAngle),
          center.dy + 18.2 * 1.05 * math.sin(crestAngle),
        ),
        Offset(
          center.dx + 23.6 * math.cos(crestAngle),
          center.dy + 23.6 * 1.05 * math.sin(crestAngle),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..strokeCap = StrokeCap.round
          ..color = achieved
              ? const Color(0xFFFDF2D2).withValues(alpha: 0.12 + 0.26 * light)
              : Colors.white.withValues(alpha: (isDark ? 0.08 : 0.32) * light),
      );
    }

    canvas.drawRect(
      outerRect,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1.25, -1.25),
          end: const Alignment(1.25, 1.25),
          colors: achieved
              ? const [
                  Colors.transparent,
                  Color(0x30FFF8E7),
                  Color(0x0EFFFFFF),
                  Colors.transparent,
                ]
              : [
                  Colors.transparent,
                  Colors.white.withValues(alpha: isDark ? 0.07 : 0.26),
                  Colors.transparent,
                ],
          stops: achieved
              ? const [0.14, 0.36, 0.50, 0.72]
              : const [0.14, 0.38, 0.68],
        ).createShader(outerRect),
    );
    canvas.restore();

    canvas.drawPath(
      _rosette,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isElevated ? 1.6 : 1.45
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFF8E1),
                          Color(0xFFE7C57E),
                          Color(0xFFB78842),
                          Color(0xFF6B461B),
                        ],
                        stops: [0.0, 0.35, 0.72, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          mutedColor.withValues(alpha: isDark ? 0.58 : 0.48),
                          mutedColor.withValues(alpha: isDark ? 0.26 : 0.28),
                        ],
                      ))
                .createShader(outerRect),
    );

    canvas.drawCircle(
      center,
      17.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = achieved
            ? const Color(0xFF230610).withValues(alpha: 0.58)
            : mutedColor.withValues(alpha: isDark ? 0.40 : 0.32),
    );

    canvas.drawCircle(
      center,
      16.85,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isElevated ? 1.25 : 1.05
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFBEB),
                          Color(0xFFDAB773),
                          Color(0xFF835B26),
                        ],
                        stops: [0.0, 0.48, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF565656), Color(0xFF2C2C2C)]
                            : const [Color(0xFFFFFFFF), Color(0xFFBDBDBD)],
                      ))
                .createShader(wellRect),
    );

    canvas.save();
    canvas.clipPath(wellPath);
    canvas.drawCircle(
      center,
      wellRadius,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.26, -0.34),
                        radius: 1.14,
                        colors: [
                          Color(0xFF8B2A4D),
                          Color(0xFF641C36),
                          Color(0xFF3E0F20),
                          Color(0xFF240712),
                        ],
                        stops: [0.0, 0.40, 0.76, 1.0],
                      )
                    : RadialGradient(
                        center: const Alignment(-0.26, -0.34),
                        radius: 1.14,
                        colors: isDark
                            ? const [
                                Color(0xFF2E2E2E),
                                Color(0xFF212121),
                                Color(0xFF151515),
                              ]
                            : const [
                                Color(0xFFECECEC),
                                Color(0xFFDDDDDD),
                                Color(0xFFC9C9C9),
                              ],
                        stops: const [0.0, 0.56, 1.0],
                      ))
                .createShader(wellRect),
    );
    canvas.drawCircle(
      center,
      wellRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            achieved
                ? const Color(0xFF1A040C).withValues(alpha: 0.28)
                : Colors.black.withValues(alpha: isDark ? 0.22 : 0.10),
          ],
          stops: const [0.76, 1.0],
        ).createShader(wellRect),
    );
    canvas.restore();

    final goldColor = achieved
        ? const Color(0xFFF6DFAB)
        : mutedColor.withValues(alpha: isDark ? 0.62 : 0.54);
    final reliefShadow = achieved
        ? const Color(0xFF240712).withValues(alpha: 0.54)
        : Colors.black.withValues(alpha: isDark ? 0.34 : 0.12);

    if (!isElevated) {
      _drawStreakMiniStar(
        canvas,
        const Offset(26.0, 14.0),
        2.15,
        goldColor,
        reliefShadow,
      );
      canvas.drawCircle(
        const Offset(26.0, 45.8),
        1.1,
        Paint()..color = goldColor.withValues(alpha: achieved ? 0.80 : 0.46),
      );
      if (achieved) {
        _drawSpecialSparkle(
          canvas,
          const Offset(42.0, 13.0),
          1.75,
          haloColor: const Color(0xFFD3B072),
          lightRayColor: const Color(0xFF9A6B27),
        );
      }
      return;
    }

    canvas.drawCircle(
      center,
      15.25,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..color = achieved
            ? const Color(0xFFFFF8DC).withValues(alpha: 0.42)
            : mutedColor.withValues(alpha: isDark ? 0.28 : 0.24),
    );

    for (var k = 0; k < 8; k++) {
      final crestAngle = k * 2.0 * math.pi / 8.0;
      final bead = Offset(
        center.dx + 20.6 * math.cos(crestAngle),
        center.dy + 20.6 * 1.05 * math.sin(crestAngle),
      );
      canvas.drawCircle(
        bead + const Offset(0.0, 0.4),
        1.3,
        Paint()..color = reliefShadow,
      );
      canvas.drawCircle(
        bead,
        1.2,
        Paint()
          ..color = achieved
              ? const Color(0xFFFFF3C4)
              : mutedColor.withValues(alpha: isDark ? 0.56 : 0.48),
      );
    }

    _drawStreakMiniStar(
      canvas,
      const Offset(26.0, 13.6),
      2.35,
      achieved ? const Color(0xFFFFFBEB) : goldColor,
      reliefShadow,
    );
    _drawStreakDiamond(
      canvas,
      const Offset(20.8, 14.8),
      1.35,
      1.35,
      goldColor,
      reliefShadow,
    );
    _drawStreakDiamond(
      canvas,
      const Offset(31.2, 14.8),
      1.35,
      1.35,
      goldColor,
      reliefShadow,
    );

    _paintStreakLaurelArc(
      canvas,
      center: center,
      stemRadius: 13.2,
      arcSpan: 1.08,
      leafPairs: 3,
      outerLeafLen: 2.55,
      innerLeafLen: 2.05,
      claspY: 43.2,
      stemColor: achieved
          ? const Color(0xFFF6DFAB).withValues(alpha: 0.88)
          : mutedColor.withValues(alpha: isDark ? 0.58 : 0.52),
      outerLeafColor: achieved
          ? const Color(0xFFFFF8DC).withValues(alpha: 0.94)
          : (isDark ? const Color(0xFF666666) : const Color(0xFFA0A0A0)),
      innerLeafColor: achieved
          ? const Color(0xFFE7C57E).withValues(alpha: 0.90)
          : (isDark ? const Color(0xFF565656) : const Color(0xFFB4B4B4)),
      wreathShadow: reliefShadow,
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(42.4, 12.6),
        1.9,
        haloColor: const Color(0xFFD3B072),
        lightRayColor: const Color(0xFF9A6B27),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(9.8, 46.2),
        1.35,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFB45309),
      );
    }
  }

  /// Melukis bintang 8-sudut zamrud `streak_75` (level 6, mythic) dengan faset
  /// sinar berpahat halus, sumur medali tengah kontras, titik lembah, dan kilau
  /// mint-zamrud adaptif terang/gelap.
  void _paintStreakStar(Canvas canvas) {
    const center = Offset(26.0, 30.0);
    final starRect = Rect.fromCircle(center: center, radius: 25.5);
    const wellRadius = 13.2;
    final wellRect = Rect.fromCircle(center: center, radius: wellRadius);
    final wellPath = Path()..addOval(wellRect);

    if (achieved) {
      canvas.drawCircle(
        center,
        26.8,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF6EE7B7).withValues(alpha: isDark ? 0.34 : 0.22),
              const Color(0xFF10B981).withValues(alpha: isDark ? 0.14 : 0.08),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 26.8)),
      );
    }

    canvas.drawShadow(_star, shadow, 3.0, true);

    final bodyGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF3E3E3E),
                    Color(0xFF282828),
                    Color(0xFF191919),
                  ]
                : const [
                    Color(0xFFF6F6F6),
                    Color(0xFFE3E3E3),
                    Color(0xFFCCCCCC),
                  ],
            stops: const [0.0, 0.54, 1.0],
          )
        : const RadialGradient(
            center: Alignment(-0.26, -0.34),
            radius: 1.15,
            colors: [
              Color(0xFF0E7C5D),
              Color(0xFF06523E),
              Color(0xFF03382A),
              Color(0xFF022019),
            ],
            stops: [0.0, 0.38, 0.76, 1.0],
          );

    canvas.drawPath(_star, Paint()..shader = bodyGrad.createShader(starRect));

    canvas.save();
    canvas.clipPath(_star);
    for (var i = 0; i < 8; i++) {
      final tipAngle = -math.pi / 2.0 + i * math.pi / 4.0;
      final leftValley = tipAngle - math.pi / 8.0;
      final rightValley = tipAngle + math.pi / 8.0;
      final tip = Offset(
        center.dx + 25.0 * math.cos(tipAngle),
        center.dy + 25.0 * math.sin(tipAngle),
      );
      final leftPt = Offset(
        center.dx + 17.5 * math.cos(leftValley),
        center.dy + 17.5 * math.sin(leftValley),
      );
      final rightPt = Offset(
        center.dx + 17.5 * math.cos(rightValley),
        center.dy + 17.5 * math.sin(rightValley),
      );

      final lightHalf = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(leftPt.dx, leftPt.dy)
        ..lineTo(tip.dx, tip.dy)
        ..close();
      final darkHalf = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(rightPt.dx, rightPt.dy)
        ..close();

      canvas.drawPath(
        lightHalf,
        Paint()
          ..color = achieved
              ? const Color(0xFFA7F3D0).withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: isDark ? 0.06 : 0.22),
      );
      canvas.drawPath(
        darkHalf,
        Paint()
          ..color = achieved
              ? const Color(0xFF011A14).withValues(alpha: 0.24)
              : Colors.black.withValues(alpha: isDark ? 0.18 : 0.07),
      );
    }

    canvas.drawRect(
      starRect,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1.25, -1.25),
          end: const Alignment(1.25, 1.25),
          colors: achieved
              ? const [
                  Colors.transparent,
                  Color(0x38ECFDF5),
                  Color(0x10FFFFFF),
                  Colors.transparent,
                ]
              : [
                  Colors.transparent,
                  Colors.white.withValues(alpha: isDark ? 0.08 : 0.28),
                  Colors.transparent,
                ],
          stops: achieved
              ? const [0.14, 0.36, 0.50, 0.72]
              : const [0.14, 0.38, 0.68],
        ).createShader(starRect),
    );
    canvas.restore();

    canvas.drawPath(
      _star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.miter
        ..strokeMiterLimit = 3.0
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFECFDF5),
                          Color(0xFF6EE7B7),
                          Color(0xFF10B981),
                          Color(0xFF044D3A),
                        ],
                        stops: [0.0, 0.35, 0.72, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          mutedColor.withValues(alpha: isDark ? 0.58 : 0.48),
                          mutedColor.withValues(alpha: isDark ? 0.26 : 0.28),
                        ],
                      ))
                .createShader(starRect),
    );

    canvas.drawPath(
      _starEcho,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.miter
        ..strokeMiterLimit = 2.5
        ..color = achieved
            ? const Color(0xFFA7F3D0).withValues(alpha: 0.48)
            : mutedColor.withValues(alpha: isDark ? 0.32 : 0.28),
    );

    final reliefShadow = achieved
        ? const Color(0xFF011B14).withValues(alpha: 0.52)
        : Colors.black.withValues(alpha: isDark ? 0.32 : 0.10);

    for (var i = 0; i < 8; i++) {
      final tipAngle = -math.pi / 2.0 + i * math.pi / 4.0;
      canvas.drawLine(
        Offset(
          center.dx + 14.2 * math.cos(tipAngle),
          center.dy + 14.2 * math.sin(tipAngle),
        ),
        Offset(
          center.dx + 23.6 * math.cos(tipAngle),
          center.dy + 23.6 * math.sin(tipAngle),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.65
          ..strokeCap = StrokeCap.round
          ..color = achieved
              ? const Color(0xFFD1FAE5).withValues(alpha: 0.52)
              : mutedColor.withValues(alpha: isDark ? 0.30 : 0.26),
      );

      final valleyAngle = tipAngle + math.pi / 8.0;
      final dot = Offset(
        center.dx + 15.4 * math.cos(valleyAngle),
        center.dy + 15.4 * math.sin(valleyAngle),
      );
      canvas.drawCircle(
        dot,
        0.85,
        Paint()
          ..color = achieved
              ? const Color(0xFFFDE68A).withValues(alpha: 0.82)
              : mutedColor.withValues(alpha: isDark ? 0.48 : 0.42),
      );
    }

    canvas.drawCircle(
      center,
      wellRadius + 1.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = reliefShadow,
    );
    canvas.drawCircle(
      center,
      wellRadius + 0.45,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFECFDF5),
                          Color(0xFF6EE7B7),
                          Color(0xFF065F46),
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF565656), Color(0xFF2C2C2C)]
                            : const [Color(0xFFFFFFFF), Color(0xFFBDBDBD)],
                      ))
                .createShader(wellRect),
    );

    canvas.save();
    canvas.clipPath(wellPath);
    canvas.drawCircle(
      center,
      wellRadius,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.26, -0.34),
                        radius: 1.15,
                        colors: [
                          Color(0xFF0B6E52),
                          Color(0xFF054736),
                          Color(0xFF02261D),
                        ],
                        stops: [0.0, 0.56, 1.0],
                      )
                    : RadialGradient(
                        center: const Alignment(-0.26, -0.34),
                        radius: 1.15,
                        colors: isDark
                            ? const [
                                Color(0xFF2D2D2D),
                                Color(0xFF202020),
                                Color(0xFF141414),
                              ]
                            : const [
                                Color(0xFFECECEC),
                                Color(0xFFDDDDDD),
                                Color(0xFFC9C9C9),
                              ],
                        stops: const [0.0, 0.56, 1.0],
                      ))
                .createShader(wellRect),
    );
    canvas.restore();

    final accentStarColor = achieved
        ? const Color(0xFFECFDF5)
        : mutedColor.withValues(alpha: isDark ? 0.58 : 0.50);
    _drawStreakMiniStar(
      canvas,
      const Offset(26.0, 11.4),
      1.75,
      accentStarColor,
      reliefShadow,
    );
    _drawStreakDiamond(
      canvas,
      const Offset(26.0, 48.6),
      1.45,
      1.45,
      accentStarColor.withValues(alpha: achieved ? 0.85 : 0.50),
      reliefShadow,
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(42.8, 13.0),
        2.0,
        haloColor: const Color(0xFF34D399),
        lightRayColor: const Color(0xFF059669),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(9.4, 46.2),
        1.45,
        haloColor: const Color(0xFF6EE7B7),
        lightRayColor: const Color(0xFF047857),
      );
    }
  }

  /// Melukis lencana puncak `streak_100` (`TrophyShape.streakRadiant`):
  /// bintang istiqamah 12-sinar emas 24K berfaset, lidah api istiqamah di
  /// puncak, sumur medali emas berkilau, untaian laurel emas bertingkat, dan
  /// kilau bintang adaptif terang/gelap (pengganti `tripleCrown` warisan).
  void _paintStreakRadiantBadge(Canvas canvas) {
    const center = Offset(26.0, 31.2);
    final starRect = Rect.fromCircle(center: center, radius: 24.5);
    const wellRadius = 13.9;
    final wellRect = Rect.fromCircle(center: center, radius: wellRadius);
    final wellPath = Path()..addOval(wellRect);

    if (achieved) {
      canvas.drawCircle(
        center,
        27.4,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: isDark ? 0.52 : 0.36),
              const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.24 : 0.14),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 27.4)),
      );
    }

    canvas.drawShadow(_streakRadiantSilhouette, shadow, 3.2, true);

    final starGrad = !achieved
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF404040),
                    Color(0xFF282828),
                    Color(0xFF191919),
                  ]
                : const [
                    Color(0xFFF6F6F6),
                    Color(0xFFE3E3E3),
                    Color(0xFFCBCBCB),
                  ],
            stops: const [0.0, 0.52, 1.0],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFDF0),
              Color(0xFFFAD362),
              Color(0xFFD97B08),
              Color(0xFF8A4004),
            ],
            stops: [0.0, 0.32, 0.72, 1.0],
          );

    canvas.drawPath(
      _streakRadiantStar,
      Paint()..shader = starGrad.createShader(starRect),
    );

    canvas.save();
    canvas.clipPath(_streakRadiantStar);
    for (var i = 0; i < 12; i++) {
      final tipAngle = -math.pi / 2.0 + i * math.pi / 6.0;
      final tipR = i.isEven ? 22.8 : 20.4;
      final leftValley = tipAngle - math.pi / 12.0;
      final rightValley = tipAngle + math.pi / 12.0;
      final tip = Offset(
        center.dx + tipR * math.cos(tipAngle),
        center.dy + tipR * math.sin(tipAngle),
      );
      final leftPt = Offset(
        center.dx + 15.8 * math.cos(leftValley),
        center.dy + 15.8 * math.sin(leftValley),
      );
      final rightPt = Offset(
        center.dx + 15.8 * math.cos(rightValley),
        center.dy + 15.8 * math.sin(rightValley),
      );

      final lightHalf = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(leftPt.dx, leftPt.dy)
        ..lineTo(tip.dx, tip.dy)
        ..close();
      final darkHalf = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(rightPt.dx, rightPt.dy)
        ..close();

      canvas.drawPath(
        lightHalf,
        Paint()
          ..color = achieved
              ? const Color(0xFFFFFEF2).withValues(alpha: 0.24)
              : Colors.white.withValues(alpha: isDark ? 0.07 : 0.24),
      );
      canvas.drawPath(
        darkHalf,
        Paint()
          ..color = achieved
              ? const Color(0xFF6B2F04).withValues(alpha: 0.28)
              : Colors.black.withValues(alpha: isDark ? 0.20 : 0.08),
      );
    }

    if (achieved) {
      canvas.drawRect(
        starRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.3, -1.3),
            end: Alignment(1.3, 1.3),
            colors: [
              Colors.transparent,
              Color(0x52FFFDF5),
              Color(0x14FFFFFF),
              Colors.transparent,
            ],
            stops: [0.16, 0.38, 0.52, 0.72],
          ).createShader(starRect),
      );
    }
    canvas.restore();

    canvas.drawPath(
      _streakRadiantStar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.round
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFEF8),
                          Color(0xFFFDE68A),
                          Color(0xFFD97706),
                          Color(0xFF6B2F04),
                        ],
                        stops: [0.0, 0.35, 0.72, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          mutedColor.withValues(alpha: isDark ? 0.58 : 0.48),
                          mutedColor.withValues(alpha: isDark ? 0.26 : 0.28),
                        ],
                      ))
                .createShader(starRect),
    );

    final flameRect = const Rect.fromLTRB(21.0, 2.8, 31.0, 15.0);
    canvas.drawPath(
      _streakRadiantFlameOuter,
      Paint()
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFFFFDF0),
                          Color(0xFFFDE047),
                          Color(0xFFF59E0B),
                          Color(0xFFB45309),
                        ],
                        stops: [0.0, 0.35, 0.72, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? const [Color(0xFF4D4D4D), Color(0xFF282828)]
                            : const [Color(0xFFF8F8F8), Color(0xFFD0D0D0)],
                      ))
                .createShader(flameRect),
    );
    canvas.drawPath(
      _streakRadiantFlameOuter,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round
        ..color = achieved
            ? const Color(0xFFFFFEF5).withValues(alpha: 0.85)
            : mutedColor.withValues(alpha: isDark ? 0.56 : 0.48),
    );
    canvas.drawPath(
      _streakRadiantFlameInner,
      Paint()
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFFFFF), Color(0xFFFEF08A)],
                      )
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? const [Color(0xFF6B6B6B), Color(0xFF3E3E3E)]
                            : const [Color(0xFFFFFFFF), Color(0xFFE3E3E3)],
                      ))
                .createShader(flameRect),
    );

    canvas.drawCircle(
      center,
      16.25,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..color = achieved
            ? const Color(0xFF5C2604).withValues(alpha: 0.58)
            : mutedColor.withValues(alpha: isDark ? 0.42 : 0.36),
    );

    canvas.drawCircle(
      center,
      15.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader =
            (achieved
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFEF5),
                          Color(0xFFF8CB54),
                          Color(0xFF92400E),
                        ],
                        stops: [0.0, 0.48, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF5A5A5A), Color(0xFF2E2E2E)]
                            : const [Color(0xFFFFFFFF), Color(0xFFBDBDBD)],
                      ))
                .createShader(wellRect),
    );

    canvas.save();
    canvas.clipPath(wellPath);
    canvas.drawCircle(
      center,
      wellRadius,
      Paint()
        ..shader =
            (achieved
                    ? const RadialGradient(
                        center: Alignment(-0.28, -0.34),
                        radius: 1.16,
                        colors: [
                          Color(0xFFFDE07A),
                          Color(0xFFE59617),
                          Color(0xFFB45706),
                          Color(0xFF732E05),
                        ],
                        stops: [0.0, 0.38, 0.76, 1.0],
                      )
                    : RadialGradient(
                        center: const Alignment(-0.28, -0.34),
                        radius: 1.16,
                        colors: isDark
                            ? const [
                                Color(0xFF2E2E2E),
                                Color(0xFF212121),
                                Color(0xFF151515),
                              ]
                            : const [
                                Color(0xFFECECEC),
                                Color(0xFFDDDDDD),
                                Color(0xFFC9C9C9),
                              ],
                        stops: const [0.0, 0.55, 1.0],
                      ))
                .createShader(wellRect),
    );
    if (achieved) {
      canvas.drawRect(
        wellRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1.25, -1.25),
            end: Alignment(1.25, 1.25),
            colors: [
              Colors.transparent,
              Color(0x3AFFFDF5),
              Color(0x10FFFFFF),
              Colors.transparent,
            ],
            stops: [0.12, 0.34, 0.48, 0.70],
          ).createShader(wellRect),
      );
      canvas.drawCircle(
        center,
        8.6,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF732E05).withValues(alpha: 0.24),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: center, radius: 8.6)),
      );
    }
    canvas.drawCircle(
      center,
      wellRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            achieved
                ? const Color(0xFF5C2403).withValues(alpha: 0.26)
                : Colors.black.withValues(alpha: isDark ? 0.22 : 0.10),
          ],
          stops: const [0.76, 1.0],
        ).createShader(wellRect),
    );
    canvas.restore();

    canvas.drawCircle(
      center,
      12.9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.62
        ..color = achieved
            ? const Color(0xFFFFF8DC).withValues(alpha: 0.42)
            : mutedColor.withValues(alpha: isDark ? 0.26 : 0.24),
    );

    _paintStreakLaurelArc(
      canvas,
      center: center,
      stemRadius: 16.9,
      arcSpan: 1.56,
      leafPairs: 4,
      outerLeafLen: 3.15,
      innerLeafLen: 2.5,
      claspY: 48.1,
      stemColor: achieved
          ? const Color(0xFFFFF9E2).withValues(alpha: 0.94)
          : mutedColor.withValues(alpha: isDark ? 0.62 : 0.56),
      outerLeafColor: achieved
          ? const Color(0xFFFFFDF4).withValues(alpha: 0.96)
          : (isDark ? const Color(0xFF6B6B6B) : const Color(0xFFA3A3A3)),
      innerLeafColor: achieved
          ? const Color(0xFFFDE89B).withValues(alpha: 0.92)
          : (isDark ? const Color(0xFF595959) : const Color(0xFFB5B5B5)),
      wreathShadow: achieved
          ? const Color(0xFF5C2604).withValues(alpha: 0.52)
          : Colors.black.withValues(alpha: isDark ? 0.34 : 0.13),
    );

    if (achieved) {
      _drawSpecialSparkle(
        canvas,
        const Offset(42.8, 13.4),
        2.1,
        haloColor: const Color(0xFFF59E0B),
        lightRayColor: const Color(0xFFD97706),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(9.2, 15.2),
        1.55,
        haloColor: const Color(0xFFFBBF24),
        lightRayColor: const Color(0xFFB45309),
      );
      _drawSpecialSparkle(
        canvas,
        const Offset(41.8, 46.6),
        1.45,
        haloColor: const Color(0xFFFDE68A),
        lightRayColor: const Color(0xFFD97706),
      );
    }
  }

  /// Melukis untaian laurel kiri-kanan berdaun berpasangan dengan bayangan
  /// relief dan kait berlian bawah untuk lencana Streak tingkat tinggi.
  void _paintStreakLaurelArc(
    Canvas canvas, {
    required Offset center,
    required double stemRadius,
    required double arcSpan,
    required int leafPairs,
    required double outerLeafLen,
    required double innerLeafLen,
    required double claspY,
    required Color stemColor,
    required Color outerLeafColor,
    required Color innerLeafColor,
    required Color wreathShadow,
  }) {
    void drawLeaf(
      Offset base,
      double dirAngle,
      double length,
      double spread,
      Color fillColor,
    ) {
      final tip = Offset(
        base.dx + length * math.cos(dirAngle),
        base.dy + length * math.sin(dirAngle),
      );
      final ctrlLen = length * 0.56;
      final c1 = Offset(
        base.dx + ctrlLen * math.cos(dirAngle - spread),
        base.dy + ctrlLen * math.sin(dirAngle - spread),
      );
      final c2 = Offset(
        base.dx + ctrlLen * math.cos(dirAngle + spread),
        base.dy + ctrlLen * math.sin(dirAngle + spread),
      );
      final leaf = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(c1.dx, c1.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(c2.dx, c2.dy, base.dx, base.dy)
        ..close();

      canvas.drawPath(
        leaf.shift(const Offset(0.0, 0.45)),
        Paint()..color = wreathShadow,
      );
      canvas.drawPath(leaf, Paint()..color = fillColor);
    }

    for (final side in const [-1.0, 1.0]) {
      final stem = Path();
      const stemSteps = 20;
      for (var i = 0; i <= stemSteps; i++) {
        final t = i / stemSteps;
        final a = math.pi / 2.0 + side * (0.12 + t * arcSpan);
        final px = center.dx + stemRadius * math.cos(a);
        final py = center.dy + stemRadius * math.sin(a);
        if (i == 0) {
          stem.moveTo(px, py);
        } else {
          stem.lineTo(px, py);
        }
      }

      canvas.drawPath(
        stem.shift(const Offset(0.0, 0.5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.88
          ..strokeCap = StrokeCap.round
          ..color = wreathShadow,
      );
      canvas.drawPath(
        stem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.78
          ..strokeCap = StrokeCap.round
          ..color = stemColor,
      );

      for (var k = 0; k < leafPairs; k++) {
        final tOuter = 0.18 + k * (0.72 / math.max(1, leafPairs - 1));
        final aOuter = math.pi / 2.0 + side * (0.12 + tOuter * arcSpan);
        final outerBase = Offset(
          center.dx + stemRadius * math.cos(aOuter),
          center.dy + stemRadius * math.sin(aOuter),
        );
        final forwardOuter = aOuter + side * (math.pi / 2.0);
        drawLeaf(
          outerBase,
          forwardOuter - side * 0.42,
          outerLeafLen,
          0.46,
          outerLeafColor,
        );

        final tInner = (tOuter + 0.04).clamp(0.0, 0.96);
        final aInner = math.pi / 2.0 + side * (0.12 + tInner * arcSpan);
        final innerBase = Offset(
          center.dx + stemRadius * math.cos(aInner),
          center.dy + stemRadius * math.sin(aInner),
        );
        final forwardInner = aInner + side * (math.pi / 2.0);
        drawLeaf(
          innerBase,
          forwardInner + side * 0.36,
          innerLeafLen,
          0.44,
          innerLeafColor,
        );
      }

      final tipAngle = math.pi / 2.0 + side * (0.12 + arcSpan);
      final tipBase = Offset(
        center.dx + stemRadius * math.cos(tipAngle),
        center.dy + stemRadius * math.sin(tipAngle),
      );
      drawLeaf(
        tipBase,
        tipAngle + side * (math.pi / 2.0) - side * 0.10,
        outerLeafLen * 0.85,
        0.42,
        outerLeafColor,
      );
    }

    _drawStreakDiamond(
      canvas,
      Offset(center.dx, claspY),
      1.75,
      1.35,
      outerLeafColor,
      wreathShadow,
    );
  }

  /// Melukis ornamen belah ketupat mungil berbayangan relief untuk lencana Streak.
  void _drawStreakDiamond(
    Canvas canvas,
    Offset center,
    double rx,
    double ry,
    Color fill,
    Color shadowColor,
  ) {
    final diamond = Path()
      ..moveTo(center.dx, center.dy - ry)
      ..lineTo(center.dx + rx, center.dy)
      ..lineTo(center.dx, center.dy + ry)
      ..lineTo(center.dx - rx, center.dy)
      ..close();
    canvas.drawPath(
      diamond.shift(const Offset(0.0, 0.4)),
      Paint()..color = shadowColor,
    );
    canvas.drawPath(diamond, Paint()..color = fill);
  }

  /// Melukis bintang empat sudut mungil berbayangan relief untuk puncak Streak.
  void _drawStreakMiniStar(
    Canvas canvas,
    Offset center,
    double r,
    Color fill,
    Color shadowColor,
  ) {
    final star = _buildKetupatStar(center, r, r * 0.36);
    canvas.drawPath(
      star.shift(const Offset(0.0, 0.4)),
      Paint()..color = shadowColor,
    );
    canvas.drawPath(star, Paint()..color = fill);
  }

  /// Melukis aksen chevron V tipis berbayangan relief di sisi bawah Streak.
  void _drawStreakChevron(
    Canvas canvas,
    Offset center,
    double halfW,
    double depth,
    Color stroke,
    Color shadowColor,
  ) {
    final path = Path()
      ..moveTo(center.dx - halfW, center.dy - depth * 0.5)
      ..lineTo(center.dx, center.dy + depth * 0.5)
      ..lineTo(center.dx + halfW, center.dy - depth * 0.5);
    canvas.drawPath(
      path.shift(const Offset(0.0, 0.45)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = shadowColor,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = stroke,
    );
  }

  static void _drawSparkle(Canvas canvas, Offset center, double r) {
    canvas.drawCircle(
      center,
      r * 0.9,
      Paint()..color = Colors.white.withValues(alpha: 0.40),
    );
    final rayPath = Path()
      ..moveTo(center.dx, center.dy - r * 1.6)
      ..lineTo(center.dx + r * 0.28, center.dy)
      ..lineTo(center.dx, center.dy + r * 1.6)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close()
      ..moveTo(center.dx - r * 1.6, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.28)
      ..lineTo(center.dx + r * 1.6, center.dy)
      ..lineTo(center.dx - r * 0.28, center.dy)
      ..close();
    canvas.drawPath(
      rayPath,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
    canvas.drawCircle(center, r * 0.35, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TrophyBadgePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.tier != tier ||
      oldDelegate.achieved != achieved ||
      oldDelegate.isDark != isDark ||
      oldDelegate.mutedColor != mutedColor ||
      oldDelegate.ornamented != ornamented ||
      oldDelegate.showLabel != showLabel ||
      oldDelegate.crownCount != crownCount ||
      oldDelegate.juzLevel != juzLevel ||
      oldDelegate.activityLevel != activityLevel ||
      oldDelegate.streakLevel != streakLevel ||
      oldDelegate.base != base ||
      oldDelegate.rim != rim ||
      oldDelegate.line != line ||
      oldDelegate.inset != inset ||
      oldDelegate.gloss != gloss ||
      oldDelegate.shade != shade ||
      oldDelegate.shadow != shadow;
}
