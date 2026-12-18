import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/milestone/domain/entities/milestone_trophy.dart';
import '../../features/milestone/presentation/widgets/trophy_badge.dart';
import '../extensions/context_extension.dart';

/// Badge kecil "PRO" dengan gradasi hijau elektrik tegas khas Qurafy Pro.
///
/// Bawaan menggunakan gradasi hijau zamrud (#22C55E → #15803D), teks putih
/// bold, rim halus (#86EFAC), dan bayangan neon emerald yang kontras tajam.
class QfProBadge extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? textColor;
  final Gradient? gradient;
  final BoxBorder? border;
  final List<BoxShadow>? boxShadow;

  const QfProBadge({
    super.key,
    this.size = 10.0,
    this.padding,
    this.backgroundColor,
    this.textColor,
    this.gradient,
    this.border,
    this.boxShadow,
  }) : assert(
         backgroundColor == null || gradient == null,
         'Isi salah satu: backgroundColor ATAU gradient — BoxDecoration '
         'menolak keduanya sekaligus.',
       );

  @override
  Widget build(BuildContext context) {
    final typo = context.typography;

    final defaultGradient = backgroundColor == null
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF22C55E), Color(0xFF15803D)],
          )
        : null;

    final defaultBorder =
        border ??
        Border.all(
          color: const Color(0xFF86EFAC).withValues(alpha: 0.45),
          width: 0.8,
        );

    final defaultShadow =
        boxShadow ??
        const [
          BoxShadow(
            color: Color(0x6616A34A),
            blurRadius: 6.0,
            offset: Offset(0.0, 1.5),
          ),
        ];

    return Container(
      padding:
          padding ??
          EdgeInsets.symmetric(horizontal: size * 0.7, vertical: size * 0.22),
      decoration: BoxDecoration(
        color: backgroundColor,
        gradient: gradient ?? defaultGradient,
        borderRadius: BorderRadius.circular(size * 0.55),
        border: defaultBorder,
        boxShadow: defaultShadow,
      ),
      child: Text(
        'PRO',
        style: typo.label.copyWith(
          fontSize: size,
          fontWeight: FontWeight.w800,
          color: textColor ?? Colors.white,
          letterSpacing: 0.5,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Wordmark reusable "Qurafy PRO": teks "Qurafy" bersanding dengan [QfProBadge].
class QfQurafyProWordmark extends StatelessWidget {
  final double fontSize;
  final Color? textColor;
  final double badgeSize;
  final double spacing;

  const QfQurafyProWordmark({
    super.key,
    this.fontSize = 16.0,
    this.textColor,
    this.badgeSize = 9.5,
    this.spacing = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Qurafy',
          style: typo.fontVoice.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: textColor ?? colors.ink,
          ),
        ),
        SizedBox(width: spacing),
        QfProBadge(size: badgeSize),
      ],
    );
  }
}

/// Lencana medali koin emas 24K bergelombang halus (`TrophyShape.sovereign`)
/// khusus anggota Qurafy Pro yang mendelegasikan perenderan ke [TrophyBadge]
/// (`first_pro_member`) agar identik di seluruh permukaan aplikasi.
class QfProMedalBadge extends StatelessWidget {
  final double size;

  const QfProMedalBadge({super.key, this.size = 20.0});

  @override
  Widget build(BuildContext context) {
    final pro = milestoneTrophyByCode('first_pro_member');

    return Semantics(
      label: context.l10n.coreProMedalSemantics,
      child: TrophyBadge(
        target: pro?.target ?? 1,
        tier: pro?.tier ?? TrophyTier.legendary,
        achieved: true,
        shape: pro?.shape ?? TrophyShape.sovereign,
        icon: pro?.icon ?? LucideIcons.crown,
        customLabel: pro?.customLabel,
        imageAsset: pro?.imageAsset,
        crownCount: pro?.crownCount,
        juzLevel: pro?.juzLevel,
        activityLevel: pro?.activityLevel,
        streakLevel: pro?.streakLevel,
        size: size,
      ),
    );
  }
}
