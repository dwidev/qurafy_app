import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

import 'player_gradient_track_shape.dart';

/// Format waktu pemutar: `m:ss`, dan `h:mm:ss` untuk track lebih dari sejam.
String formatPlayerTime(Duration value) {
  final totalSeconds = value.inSeconds.clamp(0, 359999);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final paddedSeconds = seconds.toString().padLeft(2, '0');

  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$paddedSeconds';
  }
  return '$minutes:$paddedSeconds';
}

/// Garis waktu track beserta posisi dan durasi di bawahnya.
class PlayerProgressBar extends StatelessWidget {
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;

  const PlayerProgressBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final maxMillis = duration.inMilliseconds <= 0
        ? 1.0
        : duration.inMilliseconds.toDouble();
    final value = position.inMilliseconds.toDouble().clamp(0.0, maxMillis);

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4.5,
            activeTrackColor: colors.accent,
            inactiveTrackColor: colors.edge,
            thumbColor: colors.accent,
            overlayColor: colors.accent.withValues(alpha: 0.12),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.0),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
            trackShape: PlayerGradientTrackShape(
              gradient: kPlayerTrackGradient,
            ),
          ),
          child: Slider(
            value: value,
            max: maxMillis,
            semanticFormatterCallback: (millis) =>
                formatPlayerTime(Duration(milliseconds: millis.round())),
            onChanged: (millis) =>
                onSeek(Duration(milliseconds: millis.round())),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatPlayerTime(position),
                style: typography.caption.copyWith(color: colors.muted),
              ),
              Text(
                formatPlayerTime(duration),
                style: typography.caption.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
