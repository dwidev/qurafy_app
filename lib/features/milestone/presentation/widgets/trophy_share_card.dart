import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_circle_button.dart';
import 'package:qurafy_app/core/widgets/qf_watermark.dart';
import 'package:qurafy_app/features/share_card/domain/constants/share_card_constants.dart';

/// Bar navigasi atas kartu bagikan (tombol kembali dan tombol tutup lingkaran).
class TrophyShareCardTopBar extends StatelessWidget {
  final double morph;
  final double cardWidth;
  final VoidCallback onBack;
  final VoidCallback onClose;

  const TrophyShareCardTopBar({
    super.key,
    required this.morph,
    required this.cardWidth,
    required this.onBack,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return SizedBox(
      width: cardWidth,
      height: 44.0 * morph,
      child: Opacity(
        opacity: ((morph - 0.2) / 0.8).clamp(0.0, 1.0),
        child: OverflowBox(
          maxHeight: 44.0,
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: onBack,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10.0,
                          vertical: 6.0,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.arrowLeft,
                              size: 16.0,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6.0),
                            Text(
                              context.l10n.milestoneBack,
                              style: typography.caption.copyWith(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                QfCircleButton(
                  icon: LucideIcons.x,
                  size: 28.0,
                  iconSize: 16.0,
                  onTap: onClose,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Header atas kartu pencapaian ("PENCAPAIAN · 1448 H · 2026 M").
class TrophyShareCardHeader extends StatelessWidget {
  final double morph;

  /// Teks dibalik jadi terang karena kartu memakai latar foto/gradasi.
  final bool onBackground;

  /// Latar terang (gradasi lembut), jadi tinta tetap gelap.
  final bool lightSurface;

  const TrophyShareCardHeader({
    super.key,
    required this.morph,
    this.onBackground = false,
    this.lightSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final labelColor = !onBackground
        ? const Color(0xFF6B7280)
        : lightSurface
        ? const Color(0xFF0A0A0A)
        : Colors.white70;

    return SizedBox(
      height: 18.0 * morph,
      child: Opacity(
        opacity: ((morph - 0.3) / 0.7).clamp(0.0, 1.0),
        child: OverflowBox(
          maxHeight: 18.0,
          alignment: Alignment.topCenter,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    context.l10n.milestoneShareHeader,
                    style: typography.caption.copyWith(
                      fontSize: 9.0,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8.0),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '1448 H · 2026 M',
                    style: typography.caption.copyWith(
                      fontSize: 9.0,
                      fontWeight: FontWeight.w500,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Konten utama kartu: lencana trofi, judul, keterangan, dan deskripsi.
class TrophyShareCardContent extends StatelessWidget {
  final Widget badge;
  final String title;
  final String caption;
  final String description;
  final double morph;

  /// Teks dibalik jadi terang karena kartu memakai latar foto/gradasi.
  final bool onBackground;

  /// Latar terang (gradasi lembut), jadi tinta tetap gelap.
  final bool lightSurface;

  const TrophyShareCardContent({
    super.key,
    required this.badge,
    required this.title,
    required this.caption,
    required this.description,
    required this.morph,
    this.onBackground = false,
    this.lightSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final useLightInk = onBackground && !lightSurface;

    final Color titleColor;
    final Color captionColor;
    final Color bodyColor;
    if (!onBackground) {
      titleColor = Color.lerp(colors.ink, const Color(0xFF0A0A0A), morph)!;
      captionColor = Color.lerp(
        colors.accentDeep,
        const Color(0xFF16A34A),
        morph,
      )!;
      bodyColor = Color.lerp(colors.muted, const Color(0xFF4B5563), morph)!;
    } else if (useLightInk) {
      titleColor = Colors.white;
      captionColor = Colors.white70;
      bodyColor = Colors.white70;
    } else {
      titleColor = const Color(0xFF0A0A0A);
      captionColor = const Color(0xFF15803D);
      bodyColor = const Color(0xFF374151);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Transform.scale(
            scale: lerpDouble(1.0, 0.68, morph)!,
            child: badge,
          ),
        ),
        SizedBox(height: lerpDouble(18.0, 12.0, morph)!),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: typography.heading.copyWith(
            fontSize: 24.0 - (4.0 * morph),
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          caption,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
            color: captionColor,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space2,
            ),
            child: Text(
              description,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: typography.body.copyWith(
                fontSize: 12.5 - (0.5 * morph),
                height: 1.45,
                color: bodyColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bagian bawah di dalam kartu (tombol aksi selebrasi awal atau watermark Qurafy).
class TrophyShareCardFooter extends StatelessWidget {
  final double morph;
  final Widget initialActions;

  /// Watermark dibalik jadi terang karena kartu memakai latar foto/gradasi.
  final bool onBackground;

  /// Latar terang (gradasi lembut), jadi watermark tetap gelap.
  final bool lightSurface;

  const TrophyShareCardFooter({
    super.key,
    required this.morph,
    required this.initialActions,
    this.onBackground = false,
    this.lightSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final brandColor = !onBackground || lightSurface
        ? Colors.black
        : Colors.white;
    final domainColor = !onBackground || lightSurface
        ? const Color(0xFF6B7280)
        : Colors.white70;

    return SizedBox(
      height: 48.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: (1.0 - morph * 2.2).clamp(0.0, 1.0),
            child: IgnorePointer(ignoring: morph > 0.2, child: initialActions),
          ),
          Opacity(
            opacity: ((morph - 0.4) / 0.6).clamp(0.0, 1.0),
            child: IgnorePointer(
              ignoring: morph < 0.8,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    QfWatermark(logoSize: 22, gap: 1.0, color: brandColor),
                    Text(
                      kShareCardDomainLabel,
                      style: typography.caption.copyWith(
                        fontSize: 9.5,
                        color: domainColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Titik penanda latar aktif, diletakkan di ruang antara watermark dan tepi
/// bawah kartu saat mode edit.
class TrophyShareCardIndicator extends StatelessWidget {
  final int index;
  final int count;
  final bool lightSurface;

  const TrophyShareCardIndicator({
    super.key,
    required this.index,
    required this.count,
    this.lightSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final inactiveColor = lightSurface
        ? const Color(0xFFD4D4D4)
        : Colors.white.withValues(alpha: 0.28);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: i == index ? 6.0 : 4.0,
            height: i == index ? 6.0 : 4.0,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == index ? context.colors.accent : inactiveColor,
            ),
          ),
      ],
    );
  }
}

/// Baris tombol tindakan bulat di bawah kartu (Edit, Simpan, Bagikan, Salin Teks).
class TrophyShareCardBottomActions extends StatelessWidget {
  final double morph;
  final double cardWidth;

  final VoidCallback onEdit;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final VoidCallback onCopyText;

  const TrophyShareCardBottomActions({
    super.key,
    required this.morph,
    required this.cardWidth,
    required this.onEdit,
    required this.onSave,
    required this.onShare,
    required this.onCopyText,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      width: cardWidth,
      height: 76.0 * morph,
      child: Opacity(
        opacity: ((morph - 0.4) / 0.6).clamp(0.0, 1.0),
        child: OverflowBox(
          maxHeight: 76.0,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: QurafySpacing.space3),
            child: IgnorePointer(
              ignoring: morph < 0.8,
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: QfCircleButton(
                        icon: LucideIcons.palette,
                        label: l10n.milestoneActionEdit,
                        onTap: onEdit,
                      ),
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: QfCircleButton(
                        icon: LucideIcons.download,
                        label: l10n.milestoneActionSave,
                        onTap: onSave,
                      ),
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: QfCircleButton(
                        icon: LucideIcons.share2,
                        label: l10n.milestoneShare,
                        onTap: onShare,
                      ),
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: QfCircleButton(
                        icon: LucideIcons.copy,
                        label: l10n.milestoneActionCopyText,
                        onTap: onCopyText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bilah pengaturan latar saat mode edit: kepekaan opacity foto atau
/// kekuatan gradasi, menggantikan baris tombol bulat.
class TrophyShareCardEditBar extends StatelessWidget {
  final double morph;
  final double cardWidth;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final VoidCallback onDone;

  const TrophyShareCardEditBar({
    super.key,
    required this.morph,
    required this.cardWidth,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SizedBox(
      width: cardWidth,
      height: 76.0 * morph,
      child: Opacity(
        opacity: ((morph - 0.4) / 0.6).clamp(0.0, 1.0),
        child: OverflowBox(
          maxHeight: 76.0,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: QurafySpacing.space3),
            child: IgnorePointer(
              ignoring: morph < 0.8,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.caption.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.ink,
                                ),
                              ),
                            ),
                            Text(
                              valueLabel,
                              style: typography.caption.copyWith(
                                fontSize: 11.0,
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          height: 32.0,
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3.0,
                              activeTrackColor: colors.accent,
                              inactiveTrackColor: colors.edgeSoft,
                              thumbColor: colors.accent,
                              overlayShape: SliderComponentShape.noOverlay,
                            ),
                            child: Slider(
                              value: value.clamp(min, max),
                              min: min,
                              max: max,
                              onChanged: onChanged,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onDone,
                    child: Text(
                      context.l10n.milestoneActionDone,
                      style: typography.body.copyWith(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
