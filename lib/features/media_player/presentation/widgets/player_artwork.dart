import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';

import '../../domain/entities/player_track.dart';

/// Identitas track di puncak layar pemutar: cakram qari berbingkai gradient,
/// nama surah Arab, lalu nama latin beserta metanya.
///
/// Saat audio diputar, cakram memancarkan denyut lingkaran halus sebagai tanda
/// bahwa murottal sedang berjalan.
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
              Container(
                width: 208.0,
                height: 208.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.15),
                    width: 1.0,
                  ),
                ),
              ),
              _ReciterDisc(reciter: track.reciter),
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
          '${surah.translation} · ${surah.totalVerses} ayat · ${track.reciter.displayName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: typography.caption.copyWith(color: colors.muted),
        ),
      ],
    );
  }
}

/// Cakram bundar berisi foto qari — pengganti artwork album yang tidak dimiliki
/// murottal. Bingkai gradient tipis menandai bahwa inilah fokus layar.
class _ReciterDisc extends StatelessWidget {
  final Reciter reciter;

  const _ReciterDisc({required this.reciter});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 176.0,
      height: 176.0,
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surface,
        border: Border.all(color: colors.edge, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withValues(alpha: 0.16),
            blurRadius: 32.0,
            spreadRadius: 2.0,
          ),
          ...qfCardShadow(context),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(4.0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.accent.withValues(alpha: 0.85),
              colors.accent.withValues(alpha: 0.18),
            ],
          ),
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/images/reciters/${reciter.id}.jpg',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: colors.surface,
              alignment: Alignment.center,
              child: Icon(LucideIcons.mic, size: 40.0, color: colors.muted),
            ),
          ),
        ),
      ),
    );
  }
}

/// Denyut dua lingkaran yang memancar dari cakram selama audio diputar.
///
/// Dua fase dipakai supaya gelombangnya terlihat bersambung; saat audio jeda
/// atau sistem meminta animasi dikurangi, denyut berhenti sepenuhnya.
class _PulseRing extends StatefulWidget {
  final bool isPlaying;

  const _PulseRing({required this.isPlaying});

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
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
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              _buildRing(colors, _controller.value),
              _buildRing(colors, (_controller.value + 0.5) % 1.0),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRing(QurafyColors colors, double progress) {
    final size = 176.0 + 40.0 * progress;
    return Opacity(
      opacity: (1.0 - progress) * 0.35,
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
