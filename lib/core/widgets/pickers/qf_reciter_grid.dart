import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';

/// Grid pemilih qari yang dipakai bersama oleh preferensi bacaan dan pemutar
/// murottal.
///
/// Widget ini hanya menampilkan data dan meneruskan pilihan lewat callback —
/// sumber data, pemutaran cuplikan, dan penutupan sheet tetap urusan pemanggil.
class QfReciterGrid extends StatelessWidget {
  final List<Reciter> reciters;
  final int? selectedReciterId;
  final ValueChanged<Reciter> onSelected;

  /// Qari yang cuplikan audionya sedang diputar.
  final int? previewingReciterId;

  /// Bila `null`, tombol cuplikan tidak ditampilkan sama sekali.
  final ValueChanged<Reciter>? onPreviewToggle;

  final EdgeInsetsGeometry padding;

  const QfReciterGrid({
    super.key,
    required this.reciters,
    required this.selectedReciterId,
    required this.onSelected,
    this.previewingReciterId,
    this.onPreviewToggle,
    this.padding = const EdgeInsets.only(bottom: 24.0),
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: padding,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 16.0,
        crossAxisSpacing: 8.0,
        mainAxisExtent: 172.0,
      ),
      itemCount: reciters.length,
      itemBuilder: (context, index) {
        final reciter = reciters[index];
        final hasPreview =
            onPreviewToggle != null &&
            (reciter.sampleAudioUrl?.isNotEmpty ?? false);

        return _ReciterCard(
          reciter: reciter,
          isSelected: selectedReciterId == reciter.id,
          isPreviewing: previewingReciterId == reciter.id,
          hasPreview: hasPreview,
          onTap: () => onSelected(reciter),
          onPreviewToggle: hasPreview ? () => onPreviewToggle!(reciter) : null,
        );
      },
    );
  }
}

class _ReciterCard extends StatelessWidget {
  final Reciter reciter;
  final bool isSelected;
  final bool isPreviewing;
  final bool hasPreview;
  final VoidCallback onTap;
  final VoidCallback? onPreviewToggle;

  const _ReciterCard({
    required this.reciter,
    required this.isSelected,
    required this.isPreviewing,
    required this.hasPreview,
    required this.onTap,
    this.onPreviewToggle,
  });

  String get _initials {
    final parts = reciter.displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'Q';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ReciterAvatarWithSoundWave(
                key: ValueKey('reciter_avatar_${reciter.id}'),
                assetPath: 'assets/images/reciters/${reciter.id}.jpg',
                reciter: reciter,
                isSelected: isSelected,
                isPlaying: isPreviewing,
                hasSampleAudio: hasPreview,
                onTogglePlay: onPreviewToggle,
                fallbackAvatar: Container(
                  color: colors.edgeSoft,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.mic, size: 20.0, color: colors.muted),
                      const SizedBox(height: 2.0),
                      Text(
                        _initials,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                reciter.displayName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: typography.body.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: colors.ink,
                  fontSize: 12.0,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4.0),
              if (reciter.style != null && reciter.style!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: Text(
                    reciter.style!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 10.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                const SizedBox(height: 18.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avatar qari beranimasi border ombak cairan lembut saat audio diputar.
class _ReciterAvatarWithSoundWave extends StatefulWidget {
  final String assetPath;
  final Reciter reciter;
  final bool isSelected;
  final bool isPlaying;
  final bool hasSampleAudio;
  final VoidCallback? onTogglePlay;
  final Widget fallbackAvatar;

  const _ReciterAvatarWithSoundWave({
    super.key,
    required this.assetPath,
    required this.reciter,
    required this.isSelected,
    required this.isPlaying,
    required this.hasSampleAudio,
    required this.onTogglePlay,
    required this.fallbackAvatar,
  });

  @override
  State<_ReciterAvatarWithSoundWave> createState() =>
      _ReciterAvatarWithSoundWaveState();
}

class _ReciterAvatarWithSoundWaveState
    extends State<_ReciterAvatarWithSoundWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    if (widget.isPlaying) {
      _waveController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _ReciterAvatarWithSoundWave oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        if (!_waveController.isAnimating) {
          _waveController.repeat();
        }
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: 86.0,
      height: 86.0,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: widget.isPlaying ? 1.0 : 0.0),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            onEnd: () {
              if (!widget.isPlaying && mounted) {
                _waveController.stop();
              }
            },
            builder: (context, morphValue, child) {
              if (morphValue <= 0.001 && !widget.isPlaying) {
                return CustomPaint(
                  size: const Size(86.0, 86.0),
                  painter: _SmoothWaveBorderPainter(
                    animationValue: 0.0,
                    morphValue: 0.0,
                    isSelected: widget.isSelected,
                    accentColor: colors.accent,
                    edgeColor: colors.edge,
                    edgeSoftColor: colors.edgeSoft,
                  ),
                );
              }

              return AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) {
                  return CustomPaint(
                    size: const Size(86.0, 86.0),
                    painter: _SmoothWaveBorderPainter(
                      animationValue: _waveController.value,
                      morphValue: morphValue,
                      isSelected: widget.isSelected,
                      accentColor: colors.accent,
                      edgeColor: colors.edge,
                      edgeSoftColor: colors.edgeSoft,
                    ),
                  );
                },
              );
            },
          ),
          Container(
            width: 68.0,
            height: 68.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surface,
            ),
            padding: const EdgeInsets.all(2.0),
            child: ClipOval(
              child: Image.asset(
                widget.assetPath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    widget.fallbackAvatar,
              ),
            ),
          ),
          if (widget.isSelected)
            Positioned(
              top: 2.0,
              right: 2.0,
              child: Container(
                width: 22.0,
                height: 22.0,
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4.0,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Icon(
                  LucideIcons.check,
                  size: 12.0,
                  color: colors.onAccent,
                ),
              ),
            ),
          if (widget.hasSampleAudio)
            Positioned(
              bottom: 2.0,
              right: 2.0,
              child: GestureDetector(
                onTap: widget.onTogglePlay,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 26.0,
                  height: 26.0,
                  decoration: BoxDecoration(
                    color: widget.isPlaying ? colors.accent : colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.isPlaying ? colors.accent : colors.edgeSoft,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 4.0,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.isPlaying ? LucideIcons.pause : LucideIcons.play,
                    size: 12.0,
                    color: widget.isPlaying ? colors.onAccent : colors.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Painter kurva gelombang ombak melingkar yang mengalir halus tanpa sudut tajam.
///
/// Mendukung interpolasi morphing dari border lingkaran statis ke animasi
/// gelombang ombak aktif dengan efek pendaran cahaya (glow).
class _SmoothWaveBorderPainter extends CustomPainter {
  final double animationValue;
  final double morphValue;
  final bool isSelected;
  final Color accentColor;
  final Color edgeColor;
  final Color edgeSoftColor;

  _SmoothWaveBorderPainter({
    required this.animationValue,
    required this.morphValue,
    required this.isSelected,
    required this.accentColor,
    required this.edgeColor,
    required this.edgeSoftColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    const baseRadius = 36.5;

    final staticShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isSelected
          ? [
              accentColor,
              accentColor.withValues(alpha: 0.65),
              accentColor.withValues(alpha: 0.25),
            ]
          : [edgeColor, edgeSoftColor],
    ).createShader(Rect.fromCircle(center: center, radius: baseRadius));

    if (morphValue <= 0.001) {
      final staticBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2.5 : 1.5
        ..shader = staticShader;
      canvas.drawCircle(center, baseRadius, staticBorderPaint);
      return;
    }

    if (morphValue < 0.999) {
      final transitionBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isSelected ? 2.5 : 1.5) * (1.0 - morphValue)
        ..shader = staticShader;
      canvas.drawCircle(center, baseRadius, transitionBorderPaint);
    }

    final glowShader = RadialGradient(
      colors: [
        accentColor.withValues(alpha: 0.25 * morphValue),
        accentColor.withValues(alpha: 0.08 * morphValue),
        Colors.transparent,
      ],
      stops: const [0.70, 0.88, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: 43.0));
    canvas.drawCircle(center, 42.5, Paint()..shader = glowShader);

    final waveShader = SweepGradient(
      startAngle: 0.0,
      endAngle: 2.0 * math.pi,
      transform: GradientRotation(animationValue * 2.0 * math.pi),
      colors: [
        accentColor,
        const Color(0xFF86EFAC),
        const Color(0xFF22C55E),
        const Color(0xFF4ADE80),
        accentColor,
      ],
      stops: const [0.0, 0.35, 0.65, 0.85, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: 43.0));

    final breathe =
        0.65 + 0.35 * math.sin(animationValue * 2.0 * math.pi * 2.0);
    const sampleCount = 144;

    final outerWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * (2.0 * math.pi / sampleCount);
      final swell = math
          .sin(2.0 * theta + animationValue * 2.0 * math.pi)
          .abs();
      final dynamicAmp = 0.65 + (0.55 * swell * breathe);
      final wave = math.sin(10.0 * theta - animationValue * 2.0 * math.pi);
      final r =
          baseRadius +
          (2.2 * morphValue) +
          (1.4 * wave * dynamicAmp * morphValue);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        outerWavePath.moveTo(x, y);
      } else {
        outerWavePath.lineTo(x, y);
      }
    }
    outerWavePath.close();

    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * morphValue
      ..color = accentColor.withValues(alpha: 0.24 * morphValue);
    canvas.drawPath(outerWavePath, outerPaint);

    final mainWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * (2.0 * math.pi / sampleCount);
      final swell1 = math
          .sin(3.0 * theta + animationValue * 4.0 * math.pi)
          .abs();
      final swell2 = math
          .cos(2.0 * theta - animationValue * 2.0 * math.pi)
          .abs();
      final dynamicAmp = 0.60 + (0.45 * swell1) + (0.35 * swell2 * breathe);
      final wave1 = math.sin(8.0 * theta - animationValue * 2.0 * math.pi);
      final wave2 = math.cos(6.0 * theta + animationValue * 2.0 * math.pi);
      final r =
          baseRadius + ((1.8 * wave1 + 0.7 * wave2) * dynamicAmp * morphValue);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        mainWavePath.moveTo(x, y);
      } else {
        mainWavePath.lineTo(x, y);
      }
    }
    mainWavePath.close();

    final neonGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5 * morphValue
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.5 * morphValue)
      ..color = accentColor.withValues(alpha: 0.35 * morphValue);
    canvas.drawPath(mainWavePath, neonGlowPaint);

    final mainWavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..shader = waveShader;
    canvas.drawPath(mainWavePath, mainWavePaint);

    final innerWavePath = Path();
    for (int i = 0; i <= sampleCount; i++) {
      final theta = i * (2.0 * math.pi / sampleCount);
      final wave = math.sin(7.0 * theta + animationValue * 2.0 * math.pi);
      final r =
          baseRadius - (0.6 * morphValue) + (0.9 * wave * breathe * morphValue);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        innerWavePath.moveTo(x, y);
      } else {
        innerWavePath.lineTo(x, y);
      }
    }
    innerWavePath.close();

    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 * morphValue
      ..color = accentColor.withValues(alpha: 0.32 * morphValue);
    canvas.drawPath(innerWavePath, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _SmoothWaveBorderPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.morphValue != morphValue ||
        oldDelegate.isSelected != isSelected;
  }
}
