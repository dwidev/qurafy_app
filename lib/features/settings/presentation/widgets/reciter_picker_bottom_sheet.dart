import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_cubit.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_state.dart';

/// Lembar modal pemilih qari murottal dalam format grid 3 kolom beravatar bulat.
///
/// Pengguna dapat memutar cuplikan audio tiap qari atau memilih qari
/// favorit untuk bacaan murottal.
class ReciterPickerBottomSheet extends StatefulWidget {
  final int selectedReciterId;
  final ValueChanged<Reciter> onReciterSelected;

  const ReciterPickerBottomSheet({
    super.key,
    required this.selectedReciterId,
    required this.onReciterSelected,
  });

  /// Menampilkan bottom sheet pemilih qari dengan dependency injection BLoC.
  static Future<void> show({
    required BuildContext context,
    required int selectedReciterId,
    required ValueChanged<Reciter> onReciterSelected,
  }) {
    final colors = context.colors;
    return showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (modalContext) => BlocProvider(
        create: (_) => getIt<RecitersCubit>()..loadReciters(),
        child: ReciterPickerBottomSheet(
          selectedReciterId: selectedReciterId,
          onReciterSelected: onReciterSelected,
        ),
      ),
    );
  }

  @override
  State<ReciterPickerBottomSheet> createState() =>
      _ReciterPickerBottomSheetState();
}

class _ReciterPickerBottomSheetState extends State<ReciterPickerBottomSheet> {
  int? _playingReciterId;
  bool _isPlayingSample = false;
  late final QuranAudioPlayerService _audioService;
  StreamSubscription<PlayerState>? _playerStateSub;

  @override
  void initState() {
    super.initState();
    _audioService = getIt<QuranAudioPlayerService>();
    _playerStateSub = _audioService.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (mounted && _playingReciterId != null && _isPlayingSample) {
          setState(() {
            _playingReciterId = null;
            _isPlayingSample = false;
          });
        }
      } else if (state.playing &&
          (state.processingState == ProcessingState.ready ||
              state.processingState == ProcessingState.buffering)) {
        _isPlayingSample = true;
      }
    });
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _audioService.stop();
    super.dispose();
  }

  /// Menyalakan atau menghentikan cuplikan audio untuk qari yang dipilih.
  void _togglePlaySample(Reciter reciter) {
    if (_playingReciterId == reciter.id) {
      _isPlayingSample = false;
      _audioService.stop();
      setState(() {
        _playingReciterId = null;
      });
    } else {
      final sampleUrl = reciter.sampleAudioUrl;
      if (sampleUrl != null && sampleUrl.isNotEmpty) {
        _isPlayingSample = false;
        setState(() {
          _playingReciterId = reciter.id;
        });
        _audioService.playSample(sampleUrl);
      }
    }
  }

  /// Mendapatkan inisial nama qari untuk fallback avatar.
  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'Q';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Fallback avatar bulat jika foto lokal qari tidak dapat dimuat.
  Widget _buildFallbackAvatar(
    Reciter reciter,
    dynamic colors,
    dynamic typography,
  ) {
    final initials = _getInitials(reciter.displayName);
    return Container(
      color: colors.edgeSoft,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.mic, size: 20.0, color: colors.muted),
          if (initials.isNotEmpty) ...[
            const SizedBox(height: 2.0),
            Text(
              initials,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontWeight: FontWeight.bold,
                fontSize: 11.0,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Kartu qari dengan foto profil lingkaran ber-gradient ring.
  Widget _buildReciterCard({
    required BuildContext context,
    required Reciter reciter,
    required bool isSelected,
    required bool isPlaying,
  }) {
    final colors = context.colors;
    final typography = context.typography;
    final hasSampleAudio =
        reciter.sampleAudioUrl != null && reciter.sampleAudioUrl!.isNotEmpty;
    final assetPath = 'assets/images/reciters/${reciter.id}.jpg';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          widget.onReciterSelected(reciter);
          Navigator.of(context).pop();
        },
        borderRadius: BorderRadius.circular(16.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ReciterAvatarWithSoundWave(
                key: ValueKey('reciter_avatar_${reciter.id}'),
                assetPath: assetPath,
                reciter: reciter,
                isSelected: isSelected,
                isPlaying: isPlaying,
                hasSampleAudio: hasSampleAudio,
                onTogglePlay: hasSampleAudio
                    ? () => _togglePlaySample(reciter)
                    : null,
                fallbackAvatar: _buildFallbackAvatar(
                  reciter,
                  colors,
                  typography,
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Qari Murottal',
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 18.0,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  'Dengarkan cuplikan dan pilih qari favoritmu.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16.0),
            Expanded(
              child: BlocBuilder<RecitersCubit, RecitersState>(
                builder: (context, state) {
                  if (state is RecitersLoading) {
                    return Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.accent,
                        ),
                      ),
                    );
                  }

                  if (state is RecitersError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            LucideIcons.alertCircle,
                            size: 36.0,
                            color: colors.muted,
                          ),
                          const SizedBox(height: 8.0),
                          Text(
                            state.message,
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontSize: 14.0,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12.0),
                          TextButton.icon(
                            onPressed: () {
                              context.read<RecitersCubit>().loadReciters();
                            },
                            icon: Icon(
                              LucideIcons.refreshCw,
                              size: 16.0,
                              color: colors.accent,
                            ),
                            label: Text(
                              'Coba Lagi',
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (state is RecitersLoaded) {
                    final reciters = state.reciters;

                    if (reciters.isEmpty) {
                      return Center(
                        child: Text(
                          'Daftar qari tidak tersedia.',
                          style: typography.body.copyWith(
                            color: colors.muted,
                            fontSize: 14.0,
                          ),
                        ),
                      );
                    }

                    return GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 14.0,
                            crossAxisSpacing: 8.0,
                            childAspectRatio: 0.65,
                          ),
                      itemCount: reciters.length,
                      itemBuilder: (context, index) {
                        final reciter = reciters[index];
                        final isSelected =
                            widget.selectedReciterId == reciter.id;
                        final isPlaying = _playingReciterId == reciter.id;

                        return _buildReciterCard(
                          context: context,
                          reciter: reciter,
                          isSelected: isSelected,
                          isPlaying: isPlaying,
                        );
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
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
