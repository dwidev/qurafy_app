import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/player_repeat_mode.dart';
import 'player_gradient_track_shape.dart';

/// Label kecepatan putar yang dipakai tombol transport dan lembar pengaturan.
String formatPlayerSpeed(BuildContext context, double speed) {
  if (speed == speed.roundToDouble()) return '${speed.toInt()}×';
  final locale = Localizations.localeOf(context).toString();
  return '${NumberFormat.decimalPattern(locale).format(speed)}×';
}

/// Deret kendali utama: ulangi, sebelumnya, putar/jeda, berikutnya, kecepatan.
///
/// Tiap tombol turun sedikit saat ditekan lalu memantul kembali, disertai
/// getaran singkat supaya tekanan terasa di tangan.
class PlayerTransportControls extends StatelessWidget {
  final bool isPlaying;
  final double speed;
  final PlayerRepeatMode repeatMode;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onRepeat;
  final VoidCallback onSpeedTap;

  const PlayerTransportControls({
    super.key,
    required this.isPlaying,
    required this.speed,
    required this.repeatMode,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onRepeat,
    required this.onSpeedTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final repeatActive = repeatMode != PlayerRepeatMode.off;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _Pressable(
          tooltip: repeatMode == PlayerRepeatMode.one
              ? l10n.playerRepeatOneTooltip
              : l10n.playerRepeatQueueTooltip,
          onTap: onRepeat,
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Icon(
              repeatMode == PlayerRepeatMode.one
                  ? LucideIcons.repeat1
                  : LucideIcons.repeat,
              size: 20.0,
              color: repeatActive ? colors.accent : colors.muted,
            ),
          ),
        ),
        _Pressable(
          tooltip: l10n.playerPreviousTooltip,
          onTap: onPrevious,
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Icon(LucideIcons.skipBack, size: 24.0, color: colors.ink),
          ),
        ),
        _Pressable(
          isPrimary: true,
          semanticLabel: isPlaying
              ? l10n.playerPauseSemantic
              : l10n.playerPlaySemantic,
          onTap: onPlayPause,
          child: Container(
            width: 64.0,
            height: 64.0,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: kPlayerTrackGradient.colors,
                stops: kPlayerTrackGradient.stops,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.14),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 16.0,
                  offset: const Offset(0.0, 6.0),
                ),
              ],
            ),
            child: Icon(
              isPlaying ? LucideIcons.pause : LucideIcons.play,
              size: 28.0,
              color: colors.ink,
            ),
          ),
        ),
        _Pressable(
          tooltip: l10n.playerNextTooltip,
          onTap: onNext,
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Icon(LucideIcons.skipForward, size: 24.0, color: colors.ink),
          ),
        ),
        _Pressable(
          tooltip: l10n.playerPlaybackSpeed,
          onTap: onSpeedTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 10.0,
            ),
            child: Text(
              formatPlayerSpeed(context, speed),
              style: typography.label.copyWith(
                color: colors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pembungkus tombol dengan animasi tekan (turun + mengecil) dan haptic.
class _Pressable extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  final String? tooltip;
  final String? semanticLabel;

  /// Tombol utama memakai getaran lebih tegas daripada tombol kecil.
  final bool isPrimary;

  const _Pressable({
    required this.onTap,
    required this.child,
    this.tooltip,
    this.semanticLabel,
    this.isPrimary = false,
  });

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable>
    with SingleTickerProviderStateMixin {
  /// Total satu siklus turun–naik. Cukup singkat supaya terasa reaktif.
  static const _duration = Duration(milliseconds: 180);

  late final AnimationController _controller;
  late final Animation<double> _press;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);
    _press = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 1.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 2.0,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Efek turun–naik dan getaran langsung diputar saat jari menyentuh tombol,
  /// bukan menunggu jari diangkat.
  void _handleTapDown(TapDownDetails _) {
    if (widget.isPrimary) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    if (!MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0.0);
    }
  }

  void _handleTap() {
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final content = Semantics(
      button: true,
      label: widget.semanticLabel ?? widget.tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _handleTapDown,
        onTap: _handleTap,
        child: AnimatedBuilder(
          animation: _press,
          builder: (context, child) {
            return FractionalTranslation(
              translation: Offset(0.0, 0.06 * _press.value),
              child: Transform.scale(
                scale: 1.0 - (0.08 * _press.value),
                child: child,
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );

    if (widget.tooltip == null) return content;
    return Tooltip(message: widget.tooltip!, child: content);
  }
}
