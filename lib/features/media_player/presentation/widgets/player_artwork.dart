import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/reader/qf_reciter_audio_avatar.dart';

import '../../domain/entities/player_track.dart';

/// Identitas track di puncak layar pemutar: cakram qari berbingkai gradient,
/// nama surah Arab, lalu nama latin beserta metanya.
///
/// Saat audio diputar, cakram memancarkan gelombang ombak lembut lewat
/// [QfReciterAudioAvatar] — animasi yang sama dengan avatar qari di header
/// pembaca Quran.
class PlayerArtwork extends StatelessWidget {
  final PlayerTrack track;
  final bool isPlaying;

  const PlayerArtwork({super.key, required this.track, this.isPlaying = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final surah = track.surah;

    return Column(
      children: [
        SizedBox(
          width: 208.0,
          height: 208.0,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              _PulseRing(isPlaying: isPlaying),
              QfReciterAudioAvatar(
                reciterId: track.reciter.id,
                isPlaying: isPlaying,
                size: 208.0,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8.0),
        Text(
          surah.arabicName,
          textDirection: TextDirection.rtl,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.arabic.copyWith(
            fontSize: 34.0,
            height: 1.7,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          surah.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 20.0,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          '${surah.translation} · ${context.l10n.playerAyahCount(surah.totalVerses)} · ${track.reciter.displayName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: typography.caption.copyWith(color: colors.muted),
        ),
      ],
    );
  }
}

/// Tiga lingkaran denyut yang memancar bergantian dari cakram selama audio
/// diputar, lalu berhenti sejenak sebelum siklus berikutnya.
///
/// Satu putaran controller memuat jendela aktif untuk ketiga gelombang, sisanya
/// jeda. Saat audio pause atau sistem meminta animasi dikurangi, denyut
/// berhenti sepenuhnya.
class _PulseRing extends StatefulWidget {
  final bool isPlaying;

  const _PulseRing({required this.isPlaying});

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  /// Porsi satu putaran yang dipakai gelombang; sisanya jeda sebelum ulang.
  static const double _activeFraction = 0.78;
  static const int _waveCount = 3;
  static const double _waveStep = 0.34;
  static const double _waveSpan = 0.32;
  static const double _minSize = 176.0;
  static const double _maxSize = 236.0;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _PulseRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying) _sync();
  }

  void _sync() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.isPlaying && !reduceMotion) {
      if (!_controller.isAnimating) _controller.repeat();
      return;
    }
    _controller.stop();
    _controller.value = 0.0;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isPlaying || MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final cycle = _controller.value;
          if (cycle >= _activeFraction) return const SizedBox.shrink();
          final local = cycle / _activeFraction;

          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < _waveCount; i++)
                _buildRing(colors, (local - i * _waveStep) / _waveSpan),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRing(QurafyColors colors, double progress) {
    if (progress <= 0.0 || progress >= 1.0) return const SizedBox.shrink();

    final size = _minSize + (_maxSize - _minSize) * progress;
    final fade = (1.0 - progress) * (1.0 - progress);
    return Opacity(
      opacity: fade * 0.5,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.accent, width: 1.2),
        ),
      ),
    );
  }
}
