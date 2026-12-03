import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../features/quran/presentation/bloc/audio/quran_word_audio_cubit.dart';
import '../../design_system/mushaf_theme.dart';
import '../../design_system/spacing.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';

/// Arah panah penunjuk pada [QfWordTooltip].
enum QfTooltipArrowDirection { up, down, none }

/// Tooltip detail kata Al-Qur'an dengan desain clean, modern, & elegant.
///
/// Fitur:
/// - Box dan panah (arrow) menyatu secara utuh sebagai satu komponen tunggal (tanpa sekat).
/// - Layout: tombol play di pojok kiri atas, teks Arab di sisi kanan, terjemahan di sisi kiri.
/// - Progress bar audio bergradasi halus tepat di bawah arti kata.
/// - Terintegrasi dengan [QuranWordAudioCubit] untuk memutar audio asli kata (WBW).
class QfWordTooltip extends StatefulWidget {
  /// Kunci ayat untuk memutar audio kata (misal: "1:1").
  final String? verseKey;

  /// Urutan posisi kata di dalam ayat (1-based index).
  final int? wordPosition;

  /// Teks Arab kata yang diketuk.
  final String arabicText;

  /// Arti atau terjemahan kata.
  final String? translation;

  /// Transliterasi kata (opsional).
  final String? transliteration;

  /// Label konteks singkat (opsional, mis. nomor kata atau surah).
  final String? contextLabel;

  /// Preferensi font Arab ('indopak', 'uthmanic', 'amiri', dsb.).
  final String? fontFamilyKey;

  /// Status pemutaran audio kata ini (opsional override dari parent).
  final bool isPlaying;

  /// Status memuat file audio kata ini.
  final bool isLoading;

  /// Dipanggil saat tombol segitiga play ditekan.
  final VoidCallback? onPlayAudio;

  /// Dipanggil saat tooltip ditutup.
  final VoidCallback? onClose;

  /// Arah panah penunjuk (default: ke atas menuju kata di atasnya).
  final QfTooltipArrowDirection arrowDirection;

  /// Posisi horizontal panah penunjuk dari sisi kiri tooltip.
  final double arrowOffset;

  /// Lebar minimum kartu tooltip.
  final double minWidth;

  /// Lebar maksimum kartu tooltip.
  final double maxWidth;

  const QfWordTooltip({
    super.key,
    this.verseKey,
    this.wordPosition,
    required this.arabicText,
    this.translation,
    this.transliteration,
    this.contextLabel,
    this.fontFamilyKey,
    this.isPlaying = false,
    this.isLoading = false,
    this.onPlayAudio,
    this.onClose,
    this.arrowDirection = QfTooltipArrowDirection.up,
    this.arrowOffset = 0.0,
    this.minWidth = 140.0,
    this.maxWidth = 240.0,
  });

  /// Menampilkan tooltip kata sebagai overlay mengambang di bawah target kata.
  static OverlayEntry showAt({
    required BuildContext context,
    required Rect targetRect,
    required String arabicText,
    String? verseKey,
    int? wordPosition,
    String? translation,
    String? transliteration,
    String? contextLabel,
    String? fontFamilyKey,
    bool isPlaying = false,
    bool isLoading = false,
    VoidCallback? onPlayAudio,
    VoidCallback? onDismiss,
    ValueNotifier<bool>? isPlayingNotifier,
    MushafTheme? mushafTheme,
  }) {
    final overlayState = Overlay.of(context);
    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (overlayContext) {
        Widget host = _WordTooltipOverlayHost(
          targetRect: targetRect,
          verseKey: verseKey,
          wordPosition: wordPosition,
          arabicText: arabicText,
          translation: translation,
          transliteration: transliteration,
          contextLabel: contextLabel,
          fontFamilyKey: fontFamilyKey,
          isPlaying: isPlaying,
          isLoading: isLoading,
          onPlayAudio: onPlayAudio,
          isPlayingNotifier: isPlayingNotifier,
          onDismiss: () {
            if (entry.mounted) {
              entry.remove();
            }
            onDismiss?.call();
          },
        );

        if (mushafTheme != null) {
          host = mushafTheme.wrap(overlayContext, host);
        }

        if (getIt.isRegistered<QuranWordAudioCubit>()) {
          host = BlocProvider<QuranWordAudioCubit>(
            create: (_) => getIt<QuranWordAudioCubit>(),
            child: host,
          );
        }

        return host;
      },
    );

    overlayState.insert(entry);
    return entry;
  }

  @override
  State<QfWordTooltip> createState() => _QfWordTooltipState();
}

class _QfWordTooltipState extends State<QfWordTooltip> {
  QuranWordAudioCubit? _tryGetCubit(BuildContext context) {
    try {
      return context.read<QuranWordAudioCubit>();
    } catch (_) {
      return null;
    }
  }

  void _handlePlayToggle(
    QuranWordAudioCubit? cubit,
    QuranWordAudioState? cubitState,
  ) {
    HapticFeedback.selectionClick();

    if (cubit != null &&
        widget.verseKey != null &&
        widget.wordPosition != null) {
      final isThisWord =
          cubitState?.verseKey == widget.verseKey &&
          cubitState?.wordPosition == widget.wordPosition;

      if (isThisWord && cubitState?.status == WordAudioStatus.playing) {
        cubit.togglePlayPause();
      } else if (isThisWord && cubitState?.status == WordAudioStatus.paused) {
        cubit.togglePlayPause();
      } else {
        cubit.playWord(widget.verseKey!, widget.wordPosition!);
      }
    }

    widget.onPlayAudio?.call();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _tryGetCubit(context);

    if (cubit != null &&
        widget.verseKey != null &&
        widget.wordPosition != null) {
      return BlocBuilder<QuranWordAudioCubit, QuranWordAudioState>(
        builder: (context, state) {
          final isThisWord =
              state.verseKey == widget.verseKey &&
              state.wordPosition == widget.wordPosition;
          final isPlaying = isThisWord && state.isPlaying;
          final isLoading = isThisWord && state.isLoading;
          final isPaused = isThisWord && state.status == WordAudioStatus.paused;

          return _buildTooltipContent(
            context: context,
            isPlaying: isPlaying,
            isLoading: isLoading,
            isPaused: isPaused,
            progress: isThisWord ? state.progress : 0.0,
            cubit: cubit,
            cubitState: state,
          );
        },
      );
    }

    return _buildTooltipContent(
      context: context,
      isPlaying: widget.isPlaying,
      isLoading: widget.isLoading,
      isPaused: false,
      progress: 0.0,
      cubit: null,
      cubitState: null,
    );
  }

  Widget _buildTooltipContent({
    required BuildContext context,
    required bool isPlaying,
    required bool isLoading,
    required bool isPaused,
    required double progress,
    required QuranWordAudioCubit? cubit,
    required QuranWordAudioState? cubitState,
  }) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final arabicStyle = QurafyTypography.getArabicTextStyle(
      fontFamilyKey: widget.fontFamilyKey,
      fontSize: 26.0,
      color: colors.ink,
    );

    const arrowHeight = 9.0;
    const arrowWidth = 20.0;
    const borderRadius = 14.0;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: widget.minWidth,
        maxWidth: widget.maxWidth,
      ),
      child: CustomPaint(
        painter: _UnifiedTooltipPainter(
          arrowDirection: widget.arrowDirection,
          arrowOffset: widget.arrowOffset,
          arrowWidth: arrowWidth,
          arrowHeight: arrowHeight,
          borderRadius: borderRadius,
          color: colors.surface,
          borderColor: colors.edgeSoft,
          shadowColor: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            top: widget.arrowDirection == QfTooltipArrowDirection.up
                ? arrowHeight + 10.0
                : 10.0,
            bottom: widget.arrowDirection == QfTooltipArrowDirection.down
                ? arrowHeight + 10.0
                : 10.0,
            left: 12.0,
            right: 12.0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Baris Atas: Tombol play segitiga di kiri, Teks Arab di kanan
              SizedBox(height: QurafySpacing.space3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildPlayButton(
                    colors: colors,
                    isPlaying: isPlaying,
                    isLoading: isLoading,
                    cubit: cubit,
                    cubitState: cubitState,
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        widget.arabicText,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: arabicStyle.copyWith(
                          letterSpacing: 0.0,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: QurafySpacing.space3),
              // Sisi Kiri Bawah: Arti / terjemahan kata
              Text(
                widget.translation?.trim().isNotEmpty == true
                    ? widget.translation!.trim()
                    : (widget.transliteration?.trim().isNotEmpty == true
                          ? widget.transliteration!.trim()
                          : context.l10n.coreWordMeaningUnavailable),
                textAlign: TextAlign.left,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  fontSize: 12.0,
                  color: colors.muted,
                  height: 1.3,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              // Di bawah artinya: Progress bar audio gradasi
              _buildProgressBar(
                colors: colors,
                progress: progress,
                isPlaying: isPlaying,
                isPaused: isPaused,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tombol play segitiga di pojok kiri atas tooltip.
  Widget _buildPlayButton({
    required QurafyColors colors,
    required bool isPlaying,
    required bool isLoading,
    required QuranWordAudioCubit? cubit,
    required QuranWordAudioState? cubitState,
  }) {
    final isEnabled = !isLoading;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? () => _handlePlayToggle(cubit, cubitState) : null,
        borderRadius: BorderRadius.circular(999.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 27.0,
          height: 27.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isPlaying ? colors.accentSoft : colors.paper,
            border: Border.all(
              color: isPlaying ? colors.accent : colors.edgeSoft,
              width: 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: isLoading
              ? SizedBox(
                  width: 12.0,
                  height: 12.0,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: colors.accent,
                  ),
                )
              : Padding(
                  padding: EdgeInsets.only(left: isPlaying ? 0.0 : 1.5),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 17.0,
                    color: isPlaying ? colors.accent : colors.ink,
                  ),
                ),
        ),
      ),
    );
  }

  /// Progress bar audio bergradasi hijau di bawah arti kata.
  Widget _buildProgressBar({
    required QurafyColors colors,
    required double progress,
    required bool isPlaying,
    required bool isPaused,
  }) {
    final activeGradient = LinearGradient(
      colors: [
        colors.accentDeep,
        colors.accent,
        Color.alphaBlend(colors.accent.withValues(alpha: 0.55), colors.surface),
      ],
    );
    final pausedGradient = LinearGradient(
      colors: [
        colors.muted.withValues(alpha: 0.5),
        colors.muted.withValues(alpha: 0.35),
      ],
    );

    return Container(
      height: 2.0,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.edgeSoft.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999.0),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.linear,
              width: constraints.maxWidth * progress,
              decoration: BoxDecoration(
                gradient: isPaused ? pausedGradient : activeGradient,
                borderRadius: BorderRadius.circular(999.0),
                boxShadow: isPlaying
                    ? [
                        BoxShadow(
                          color: colors.accent.withValues(alpha: 0.45),
                          blurRadius: 4.0,
                          offset: const Offset(0.0, 1.0),
                        ),
                      ]
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Pelukis komponen tooltip box + panah yang menyatu utuh sebagai satu path tertutup.
class _UnifiedTooltipPainter extends CustomPainter {
  final QfTooltipArrowDirection arrowDirection;
  final double arrowOffset;
  final double arrowWidth;
  final double arrowHeight;
  final double borderRadius;
  final Color color;
  final Color borderColor;
  final Color shadowColor;

  const _UnifiedTooltipPainter({
    required this.arrowDirection,
    required this.arrowOffset,
    required this.arrowWidth,
    required this.arrowHeight,
    required this.borderRadius,
    required this.color,
    required this.borderColor,
    required this.shadowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final r = borderRadius;

    if (arrowDirection == QfTooltipArrowDirection.up) {
      final boxTop = arrowHeight;
      final boxBottom = size.height;
      final minCenter = r + (arrowWidth / 2) + 4.0;
      final maxCenter = size.width - r - (arrowWidth / 2) - 4.0;
      final center = arrowOffset.clamp(minCenter, maxCenter);
      final left = center - (arrowWidth / 2);
      final right = center + (arrowWidth / 2);

      path.moveTo(r, boxTop);
      path.lineTo(left - 3.0, boxTop);
      path.quadraticBezierTo(left, boxTop, left + 2.5, boxTop - 2.5);
      path.lineTo(center - 4.0, 2.0);
      path.arcToPoint(
        Offset(center + 4.0, 2.0),
        radius: const Radius.circular(5.0),
      );
      path.lineTo(right - 2.5, boxTop - 2.5);
      path.quadraticBezierTo(right, boxTop, right + 3.0, boxTop);
      path.lineTo(size.width - r, boxTop);
      path.arcToPoint(
        Offset(size.width, boxTop + r),
        radius: Radius.circular(r),
      );
      path.lineTo(size.width, boxBottom - r);
      path.arcToPoint(
        Offset(size.width - r, boxBottom),
        radius: Radius.circular(r),
      );
      path.lineTo(r, boxBottom);
      path.arcToPoint(Offset(0.0, boxBottom - r), radius: Radius.circular(r));
      path.lineTo(0.0, boxTop + r);
      path.arcToPoint(Offset(r, boxTop), radius: Radius.circular(r));
      path.close();
    } else if (arrowDirection == QfTooltipArrowDirection.down) {
      final boxTop = 0.0;
      final boxBottom = size.height - arrowHeight;
      final minCenter = r + (arrowWidth / 2) + 4.0;
      final maxCenter = size.width - r - (arrowWidth / 2) - 4.0;
      final center = arrowOffset.clamp(minCenter, maxCenter);
      final left = center - (arrowWidth / 2);
      final right = center + (arrowWidth / 2);

      path.moveTo(r, boxTop);
      path.lineTo(size.width - r, boxTop);
      path.arcToPoint(
        Offset(size.width, boxTop + r),
        radius: Radius.circular(r),
      );
      path.lineTo(size.width, boxBottom - r);
      path.arcToPoint(
        Offset(size.width - r, boxBottom),
        radius: Radius.circular(r),
      );
      path.lineTo(right + 3.0, boxBottom);
      path.quadraticBezierTo(right, boxBottom, right - 2.5, boxBottom + 2.5);
      path.lineTo(center + 4.0, size.height - 2.0);
      path.arcToPoint(
        Offset(center - 4.0, size.height - 2.0),
        radius: const Radius.circular(5.0),
      );
      path.lineTo(left + 2.5, boxBottom + 2.5);
      path.quadraticBezierTo(left, boxBottom, left - 3.0, boxBottom);
      path.lineTo(r, boxBottom);
      path.arcToPoint(Offset(0.0, boxBottom - r), radius: Radius.circular(r));
      path.lineTo(0.0, boxTop + r);
      path.arcToPoint(Offset(r, boxTop), radius: Radius.circular(r));
      path.close();
    } else {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0.0, 0.0, size.width, size.height),
          Radius.circular(r),
        ),
      );
    }

    // Shadow yang menyatu untuk box dan panah
    canvas.save();
    final shadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
    canvas.translate(0.0, 4.0);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    // Fill menyatu
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Border stroke menyatu tanpa sekat
    final strokePaint = Paint()
      ..color = borderColor
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _UnifiedTooltipPainter oldDelegate) {
    return oldDelegate.arrowDirection != arrowDirection ||
        oldDelegate.arrowOffset != arrowOffset ||
        oldDelegate.color != color ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}

/// Host animasi overlay untuk menampilkan tooltip di bawah posisi kata target.
class _WordTooltipOverlayHost extends StatefulWidget {
  final Rect targetRect;
  final String? verseKey;
  final int? wordPosition;
  final String arabicText;
  final String? translation;
  final String? transliteration;
  final String? contextLabel;
  final String? fontFamilyKey;
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback? onPlayAudio;
  final VoidCallback onDismiss;
  final ValueNotifier<bool>? isPlayingNotifier;

  const _WordTooltipOverlayHost({
    required this.targetRect,
    this.verseKey,
    this.wordPosition,
    required this.arabicText,
    this.translation,
    this.transliteration,
    this.contextLabel,
    this.fontFamilyKey,
    this.isPlaying = false,
    this.isLoading = false,
    this.onPlayAudio,
    required this.onDismiss,
    this.isPlayingNotifier,
  });

  @override
  State<_WordTooltipOverlayHost> createState() =>
      _WordTooltipOverlayHostState();
}

class _WordTooltipOverlayHostState extends State<_WordTooltipOverlayHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scaleAnimation = Tween<double>(
      begin: 0.94,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleDismiss() async {
    if (!_controller.isAnimating && mounted) {
      await _controller.reverse();
    }
    if (mounted) {
      widget.onDismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    final padding = mediaQuery.padding;
    final colors = context.colors;
    final typography = context.typography;

    // Hitung lebar dinamis berdasarkan panjang konten kata dan artinya
    const minWidth = 140.0;
    final maxAvailableWidth = (screenSize.width - 24.0).clamp(minWidth, 240.0);

    final arabicStyle = QurafyTypography.getArabicTextStyle(
      fontFamilyKey: widget.fontFamilyKey,
      fontSize: 26.0,
      color: colors.ink,
    );
    final arabicPainter = TextPainter(
      text: TextSpan(text: widget.arabicText, style: arabicStyle),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();

    // 30px (play button) + 10px (jarak) + 24px (padding horizontal)
    final topRowWidth = 64.0 + arabicPainter.width;

    final translationText = widget.translation?.trim().isNotEmpty == true
        ? widget.translation!.trim()
        : (widget.transliteration?.trim().isNotEmpty == true
              ? widget.transliteration!.trim()
              : context.l10n.coreWordMeaningUnavailable);
    final transPainter = TextPainter(
      text: TextSpan(
        text: translationText,
        style: typography.caption.copyWith(
          fontSize: 12.0,
          fontWeight: FontWeight.w400,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    // 24px (padding horizontal)
    final translationWidth = 24.0 + transPainter.width;

    // Lebar tooltip dinamis: mengikuti kata terpanjang, dibatasi minWidth dan maxAvailableWidth
    final tooltipWidth = math
        .max(topRowWidth, translationWidth)
        .clamp(minWidth, maxAvailableWidth);

    const estimatedHeight = 104.0;
    const horizontalMargin = 12.0;

    final targetCenter = widget.targetRect.center;

    double left = targetCenter.dx - (tooltipWidth / 2);
    left = left.clamp(
      horizontalMargin,
      screenSize.width - tooltipWidth - horizontalMargin,
    );

    // Default posisi selalu di bawah kata sesuai instruksi user
    final bottomOverflow =
        widget.targetRect.bottom + estimatedHeight + 10.0 >
        screenSize.height - padding.bottom;
    final showAbove =
        bottomOverflow &&
        (widget.targetRect.top - estimatedHeight - padding.top > 16.0);

    final top = showAbove
        ? widget.targetRect.top - estimatedHeight + 2.0
        : widget.targetRect.bottom - 2.0;

    final arrowOffset = (targetCenter.dx - left).clamp(
      28.0,
      tooltipWidth - 28.0,
    );

    Widget tooltipContent = QfWordTooltip(
      verseKey: widget.verseKey,
      wordPosition: widget.wordPosition,
      arabicText: widget.arabicText,
      translation: widget.translation,
      transliteration: widget.transliteration,
      contextLabel: widget.contextLabel,
      fontFamilyKey: widget.fontFamilyKey,
      isPlaying: widget.isPlaying,
      isLoading: widget.isLoading,
      onPlayAudio: widget.onPlayAudio,
      onClose: _handleDismiss,
      arrowDirection: showAbove
          ? QfTooltipArrowDirection.down
          : QfTooltipArrowDirection.up,
      arrowOffset: arrowOffset,
      minWidth: minWidth,
      maxWidth: tooltipWidth,
    );

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleDismiss,
            child: const SizedBox.expand(),
          ),
          Positioned(
            left: left,
            top: top,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: _opacityAnimation.value,
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    alignment: showAbove
                        ? Alignment.bottomCenter
                        : Alignment.topCenter,
                    child: child,
                  ),
                );
              },
              child: tooltipContent,
            ),
          ),
        ],
      ),
    );
  }
}
