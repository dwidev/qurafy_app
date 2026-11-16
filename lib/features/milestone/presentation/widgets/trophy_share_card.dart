import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_circle_button.dart';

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
                GestureDetector(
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
                          'Kembali',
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

/// Header atas kartu pencapaian ("PENCAPAIAN · 1447 H · 2026 M").
class TrophyShareCardHeader extends StatelessWidget {
  final double morph;

  const TrophyShareCardHeader({super.key, required this.morph});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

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
              Text(
                'PENCAPAIAN',
                style: typography.caption.copyWith(
                  fontSize: 9.0,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: const Color(0xFF6B7280),
                ),
              ),
              Text(
                '1447 H · 2026 M',
                style: typography.caption.copyWith(
                  fontSize: 9.0,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF6B7280),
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

  const TrophyShareCardContent({
    super.key,
    required this.badge,
    required this.title,
    required this.caption,
    required this.description,
    required this.morph,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
            color: Color.lerp(colors.ink, const Color(0xFF0A0A0A), morph),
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
            color: Color.lerp(
              colors.accentDeep,
              const Color(0xFF16A34A),
              morph,
            ),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space2),
          child: Text(
            description,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              fontSize: 12.5 - (0.5 * morph),
              height: 1.45,
              color: Color.lerp(colors.muted, const Color(0xFF4B5563), morph),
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

  const TrophyShareCardFooter({
    super.key,
    required this.morph,
    required this.initialActions,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 14.0,
                    height: 14.0,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3.0),
                      image: const DecorationImage(
                        image: AssetImage('assets/logo.png'),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5.0),
                  Text(
                    'Qurafy',
                    style: typography.fontVoice.copyWith(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0A0A0A),
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  Text(
                    '· qurafy.app',
                    style: typography.caption.copyWith(
                      fontSize: 9.5,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  QfCircleButton(
                    icon: LucideIcons.palette,
                    label: 'Edit',
                    onTap: onEdit,
                  ),
                  QfCircleButton(
                    icon: LucideIcons.download,
                    label: 'Simpan',
                    onTap: onSave,
                  ),
                  QfCircleButton(
                    icon: LucideIcons.share2,
                    label: 'Bagikan',
                    onTap: onShare,
                  ),
                  QfCircleButton(
                    icon: LucideIcons.copy,
                    label: 'Salin Teks',
                    onTap: onCopyText,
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
