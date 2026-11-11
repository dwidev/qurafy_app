import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../bloc/player/media_player_cubit.dart';
import '../bloc/player/media_player_state.dart';
import '../widgets/ambient_video_backdrop.dart';
import '../widgets/player_artwork.dart';
import '../widgets/player_progress_bar.dart';
import '../widgets/player_queue_list.dart';
import '../widgets/player_settings_sheet.dart';
import '../widgets/player_source_card.dart';
import '../widgets/player_transport_controls.dart';
import '../widgets/qari_picker_sheet.dart';
import '../widgets/surah_picker_sheet.dart';

/// Layar pemutar murottal per surah: satu track = satu surah penuh.
class MediaPlayerPage extends StatelessWidget {
  const MediaPlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Pemutar sengaja selalu gelap — seperti ruang mendengarkan — jadi seluruh
    // isinya memakai token tema gelap, termasuk lembar bawah yang diturunkan
    // dari konteks ini.
    return Theme(
      data: QurafyTheme.dark,
      child: BlocProvider(
        create: (_) => getIt<MediaPlayerCubit>(),
        child: const _MediaPlayerView(),
      ),
    );
  }
}

class _MediaPlayerView extends StatelessWidget {
  const _MediaPlayerView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.paper,
        body: BlocBuilder<MediaPlayerCubit, MediaPlayerState>(
          builder: (context, state) {
            return Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: _playerBackgroundGradient(colors),
                  ),
                ),
                AmbientVideoBackdrop(ambient: state.ambient),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: _playerScrimGradient(colors),
                  ),
                ),
                _buildContent(context, state),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, MediaPlayerState state) {
    final colors = context.colors;
    final typography = context.typography;

    if (state.status == MediaPlayerStatus.loading) {
      return const _PlayerLoading();
    }

    if (state.status == MediaPlayerStatus.error || state.currentTrack == null) {
      return _PlayerError(
        message: state.errorMessage ?? 'Murottal tidak bisa dimuat',
      );
    }

    final cubit = context.read<MediaPlayerCubit>();
    final upNext = state.upNext;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _PlayerHero(
          state: state,
          onClose: () => context.pop(),
          onSettings: () => PlayerSettingsSheet.show(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 32.0),
          child: Column(
            children: [
              PlayerProgressBar(
                position: state.position,
                duration: state.duration,
                onSeek: cubit.seek,
              ),
              const SizedBox(height: 6.0),
              PlayerTransportControls(
                isPlaying: state.isPlaying,
                speed: state.speed,
                repeatMode: state.repeatMode,
                onPlayPause: cubit.togglePlay,
                onPrevious: cubit.previous,
                onNext: cubit.next,
                onRepeat: () => cubit.setRepeatMode(
                  state.repeatMode == PlayerRepeatMode.one
                      ? PlayerRepeatMode.off
                      : state.repeatMode == PlayerRepeatMode.all
                      ? PlayerRepeatMode.one
                      : PlayerRepeatMode.all,
                ),
                onSpeedTap: () => PlayerSettingsSheet.show(context),
              ),
              const SizedBox(height: 24.0),
              PlayerSourceCard(
                reciter: state.currentReciter,
                surahCount: state.queue.length,
                ambient: state.ambient,
                ambientVolume: state.ambientVolume,
                onSelectQari: () => QariPickerSheet.show(context),
                onSelectSurah: () => SurahPickerSheet.show(context),
                onSelectAmbient: () => PlayerSettingsSheet.show(context),
              ),
              const SizedBox(height: 28.0),
              QfSectionLabel(
                'Berikutnya',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (state.sleepTimerMinutes != null) ...[
                      Icon(LucideIcons.timer, size: 14.0, color: colors.accent),
                      const SizedBox(width: 4.0),
                      Text(
                        '${state.sleepTimerMinutes} menit',
                        style: typography.caption.copyWith(
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(width: 8.0),
                    ],
                    Text(
                      '${upNext.length} surah',
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4.0),
              QfSurfaceCard(
                radius: 16.0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 2.0,
                  ),
                  child: PlayerQueueList(
                    queue: state.queue,
                    currentIndex: state.currentIndex,
                    onSelected: cubit.selectSurah,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Puncak layar: bar atas dan identitas track.
class _PlayerHero extends StatelessWidget {
  final MediaPlayerState state;
  final VoidCallback onClose;
  final VoidCallback onSettings;

  const _PlayerHero({
    required this.state,
    required this.onClose,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12.0,
        MediaQuery.paddingOf(context).top + 6.0,
        12.0,
        26.0,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Tutup pemutar',
                onPressed: onClose,
                icon: Icon(
                  LucideIcons.chevronDown,
                  size: 22.0,
                  color: colors.ink,
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (state.isPlaying) ...[
                      Container(
                        width: 6.0,
                        height: 6.0,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6.0),
                    ],
                    Text(
                      state.isPlaying ? 'Sedang diputar' : 'Siap diputar',
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Pengaturan pemutar',
                onPressed: onSettings,
                icon: Icon(
                  LucideIcons.slidersHorizontal,
                  size: 20.0,
                  color: colors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          PlayerArtwork(track: state.currentTrack!, isPlaying: state.isPlaying),
        ],
      ),
    );
  }
}

class _PlayerLoading extends StatelessWidget {
  const _PlayerLoading();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 22.0,
              height: 22.0,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                color: colors.accent,
              ),
            ),
            const SizedBox(height: 16.0),
            Text(
              'Menyiapkan murottal...',
              style: typography.body.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerError extends StatelessWidget {
  final String message;

  const _PlayerError({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.cloudOff, size: 28.0, color: colors.faint),
              const SizedBox(height: 12.0),
              Text(
                message,
                textAlign: TextAlign.center,
                style: typography.body.copyWith(color: colors.muted),
              ),
              const SizedBox(height: 12.0),
              TextButton.icon(
                onPressed: () => context.read<MediaPlayerCubit>().load(),
                icon: Icon(
                  LucideIcons.refreshCw,
                  size: 16.0,
                  color: colors.accent,
                ),
                label: Text(
                  'Coba lagi',
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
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

/// Latar pemutar: hijau gelap pekat di puncak yang melebur ke hitam `paper`.
///
/// Warnanya diturunkan dari token tema gelap (accent di atas `planSurfaceStart`),
/// bukan hex baru, supaya tetap satu keluarga dengan permukaan gelap Khatam.
LinearGradient _playerBackgroundGradient(QurafyColors colors) {
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0.0, 0.55],
    colors: [
      Color.alphaBlend(
        colors.accent.withValues(alpha: 0.20),
        colors.planSurfaceStart,
      ),
      colors.paper,
    ],
  );
}

/// Selubung gradient di atas video: transparan di area cakram, lalu menjadi
/// hitam pekat setelah deret kontrol supaya teks dan kartu di bawah tetap lega.
LinearGradient _playerScrimGradient(QurafyColors colors) {
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0.32, 0.72],
    colors: [Colors.transparent, colors.paper],
  );
}
