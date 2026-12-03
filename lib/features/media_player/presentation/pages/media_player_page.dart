import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/constants/feature_keys.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';

import '../bloc/catalog/media_catalog_cubit.dart';
import '../bloc/catalog/media_catalog_state.dart';
import '../bloc/history/playback_history_cubit.dart';
import '../bloc/history/playback_history_state.dart';
import '../bloc/playback/media_playback_cubit.dart';
import '../bloc/playback/media_playback_state.dart';
import '../bloc/settings/media_settings_cubit.dart';
import '../bloc/settings/media_settings_state.dart';
import '../../domain/entities/playback_history_entry.dart';
import '../../domain/entities/player_repeat_mode.dart';
import '../../domain/entities/player_track.dart';
import '../widgets/ambient_video_backdrop.dart';
import '../widgets/player_artwork.dart';
import '../widgets/player_history_list.dart';
import '../widgets/player_progress_bar.dart';
import '../widgets/player_queue_list.dart';
import '../widgets/player_settings_sheet.dart';
import '../widgets/player_source_card.dart';
import '../widgets/player_transport_controls.dart';
import '../widgets/qari_picker_sheet.dart';
import '../widgets/surah_picker_sheet.dart';

/// Layar pemutar murottal per surah: satu track = satu surah penuh.
///
/// Saat pertama dibuka, qari yang dimuat adalah qari terakhir yang benar-benar
/// didengar menurut riwayat putar. Preferensi qari pembaca Quran hanya dipakai
/// sebagai cadangan ketika riwayat masih kosong.
class MediaPlayerPage extends StatelessWidget {
  const MediaPlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Pemutar sengaja selalu gelap — seperti ruang mendengarkan — jadi seluruh
    // isinya memakai token tema gelap, termasuk lembar bawah yang diturunkan
    // dari konteks ini.
    return Theme(
      data: QurafyTheme.dark,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => getIt<PlaybackHistoryCubit>()),
          BlocProvider(
            create: (context) {
              return getIt<MediaCatalogCubit>()
                ..load(recitationId: _initialRecitationId(context));
            },
          ),
          BlocProvider(create: (_) => getIt<MediaPlaybackCubit>()),
          BlocProvider(create: (_) => getIt<MediaSettingsCubit>()),
        ],
        child: const _MediaPlayerView(),
      ),
    );
  }

  /// Qari terakhir yang didengar (entri terbaru riwayat), atau preferensi qari
  /// pembaca Quran bila riwayat masih kosong.
  int _initialRecitationId(BuildContext context) {
    final history = context.read<PlaybackHistoryCubit>().state.entries;
    if (history.isNotEmpty) return history.first.reciterId;

    final settings = context.read<SettingsBloc>().state;
    return settings is SettingsLoaded ? settings.settings.recitationId : 7;
  }
}

class _MediaPlayerView extends StatefulWidget {
  const _MediaPlayerView();

  @override
  State<_MediaPlayerView> createState() => _MediaPlayerViewState();
}

class _MediaPlayerViewState extends State<_MediaPlayerView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final playback = context.read<MediaPlaybackCubit>();
    if (state == AppLifecycleState.resumed) {
      playback.handleAppResumed();
      context.read<MediaSettingsCubit>().checkSleepTimer();
      return;
    }
    if (state != AppLifecycleState.paused) return;

    final isPro = context.read<EntitlementCubit>().state.hasFeature(
      FeatureKeys.backgroundAudio,
    );
    final backgroundEnabled = context
        .read<MediaSettingsCubit>()
        .state
        .backgroundAudioEnabled;
    playback.handleAppBackgrounded(
      isPro: isPro,
      backgroundEnabled: backgroundEnabled,
    );
  }

  /// Memutar ulang entri riwayat: qari yang sama dipakai bila masih tersedia,
  /// lalu suara latar yang tercatat dinyalakan lagi.
  void _playFromHistory(PlaybackHistoryEntry entry) {
    final catalog = context.read<MediaCatalogCubit>();
    Reciter? reciter;
    for (final candidate in catalog.state.reciters) {
      if (candidate.id == entry.reciterId) {
        reciter = candidate;
        break;
      }
    }
    if (reciter == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.playerReciterUnavailable)),
      );
      return;
    }

    final playback = context.read<MediaPlaybackCubit>();
    if (playback.state.status == MediaPlaybackStatus.loading) return;

    if (!playback.state.isPlaying) playback.setAmbient(entry.ambient);

    unawaited(
      catalog.playHistoryEntry(
        reciter: reciter,
        surahNumber: entry.surahNumber,
        ambient: entry.ambient,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return MultiBlocListener(
      listeners: [
        BlocListener<MediaCatalogCubit, MediaCatalogState>(
          listenWhen: (previous, current) {
            if (current.status != MediaCatalogStatus.ready ||
                current.queue.isEmpty) {
              return false;
            }
            if (current.queue != previous.queue) return true;
            return current.pendingPlayChapter != null &&
                current.pendingPlayChapter != previous.pendingPlayChapter;
          },
          listener: (context, state) {
            final target = state.pendingPlayChapter;
            final ambient = state.pendingPlayAmbient;
            final playback = context.read<MediaPlaybackCubit>();
            if (target != null || ambient != null) {
              context.read<MediaCatalogCubit>().clearPendingPlayback();
            }
            unawaited(() async {
              await playback.setQueue(state.queue, playChapterNumber: target);
              if (ambient != null) playback.setAmbient(ambient);
            }());
          },
        ),
        BlocListener<MediaPlaybackCubit, MediaPlaybackState>(
          listenWhen: (previous, current) =>
              current.isPlaying &&
              current.currentTrack != null &&
              (!previous.isPlaying ||
                  previous.currentTrack != current.currentTrack ||
                  previous.ambient != current.ambient),
          listener: (context, state) {
            final track = state.currentTrack;
            if (track == null) return;
            unawaited(
              context.read<PlaybackHistoryCubit>().record(
                track,
                ambient: state.ambient,
              ),
            );
          },
        ),
        BlocListener<MediaSettingsCubit, MediaSettingsState>(
          listenWhen: (previous, current) =>
              current.autoNext != previous.autoNext,
          listener: (context, state) {
            context.read<MediaPlaybackCubit>().setAutoNext(state.autoNext);
          },
        ),
      ],
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: colors.paper,
          body: BlocBuilder<MediaCatalogCubit, MediaCatalogState>(
            builder: (context, catalog) {
              return BlocBuilder<MediaPlaybackCubit, MediaPlaybackState>(
                builder: (context, playback) {
                  return BlocBuilder<MediaSettingsCubit, MediaSettingsState>(
                    builder: (context, settings) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _playerBackgroundGradient(colors),
                            ),
                          ),
                          AmbientVideoBackdrop(
                            controller: playback.ambientVideoController,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _playerScrimGradient(colors),
                            ),
                          ),
                          _buildContent(context, catalog, playback, settings),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    MediaCatalogState catalog,
    MediaPlaybackState playback,
    MediaSettingsState settings,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    final l10n = context.l10n;
    final isCatalogError = catalog.status == MediaCatalogStatus.error;
    final isPlaybackError = playback.status == MediaPlaybackStatus.error;
    if (isCatalogError || isPlaybackError) {
      final message = isCatalogError
          ? _resolveCatalogError(l10n, catalog)
          : _resolvePlaybackError(l10n, playback);
      return _PlayerError(
        message: message,
        onRetry: () {
          if (isCatalogError) {
            context.read<MediaCatalogCubit>().load();
            return;
          }
          context.read<MediaPlaybackCubit>().setQueue(catalog.queue);
        },
      );
    }

    final currentTrack = playback.currentTrack;
    if (catalog.status == MediaCatalogStatus.loading ||
        catalog.status == MediaCatalogStatus.initial ||
        playback.status == MediaPlaybackStatus.loading ||
        playback.status == MediaPlaybackStatus.idle ||
        currentTrack == null) {
      return _PlayerSkeleton(onClose: () => context.pop());
    }

    final player = context.read<MediaPlaybackCubit>();
    final mediaSettings = context.read<MediaSettingsCubit>();
    final upNext = catalog.queue
        .skip(playback.currentIndex + 1)
        .take(4)
        .toList();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _PlayerHero(
          currentTrack: currentTrack,
          isPlaying: playback.isPlaying,
          onClose: () => context.pop(),
          onSettings: () => PlayerSettingsSheet.show(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 0.0),
          child: Column(
            children: [
              PlayerProgressBar(
                position: playback.position,
                duration: playback.duration,
                onSeek: player.seek,
              ),
              const SizedBox(height: 6.0),
              PlayerTransportControls(
                isPlaying: playback.isPlaying,
                speed: settings.speed,
                repeatMode: settings.repeatMode,
                onPlayPause: player.togglePlay,
                onPrevious: player.previous,
                onNext: player.next,
                onRepeat: () => mediaSettings.setRepeatMode(
                  settings.repeatMode == PlayerRepeatMode.one
                      ? PlayerRepeatMode.off
                      : settings.repeatMode == PlayerRepeatMode.all
                      ? PlayerRepeatMode.one
                      : PlayerRepeatMode.all,
                ),
                onSpeedTap: () => PlayerSettingsSheet.show(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24.0),
        BlocBuilder<PlaybackHistoryCubit, PlaybackHistoryState>(
          builder: (context, history) {
            if (history.entries.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: .start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: QfSectionLabel(l10n.playerRecentlyPlayed),
                ),
                const SizedBox(height: 8.0),
                PlayerHistoryList(
                  entries: history.entries,
                  onEntryTap: _playFromHistory,
                ),
              ],
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 24.0, 20.0, 32.0),
          child: Column(
            children: [
              if (catalog.isTracksStale) ...[
                Text(
                  l10n.playerTracksStaleNotice,
                  textAlign: TextAlign.center,
                  style: typography.caption.copyWith(color: colors.muted),
                ),
                const SizedBox(height: 8.0),
              ],
              PlayerSourceCard(
                reciter: catalog.selectedReciter,
                surahCount: catalog.queue.length,
                ambient: playback.ambient,
                ambientVolume: playback.ambientVolume,
                ambientLoading: playback.isAmbientLoading,
                sleepTimerLabel: _sleepTimerLabel(
                  l10n,
                  settings.sleepTimerMinutes,
                ),
                onSelectQari: () => QariPickerSheet.show(context),
                onSelectSurah: () => SurahPickerSheet.show(context),
                onSelectAmbient: () => PlayerSettingsSheet.show(context),
              ),
              const SizedBox(height: 28.0),
              QfSectionLabel(
                l10n.playerUpNext,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.playerSurahCount(upNext.length),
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
                    queue: catalog.queue,
                    currentIndex: playback.currentIndex,
                    onSelected: player.playTrackAt,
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
  final PlayerTrack currentTrack;
  final bool isPlaying;
  final VoidCallback onClose;
  final VoidCallback onSettings;

  const _PlayerHero({
    required this.currentTrack,
    required this.isPlaying,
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
                tooltip: context.l10n.playerCloseTooltip,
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
                    if (isPlaying) ...[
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
                      isPlaying
                          ? context.l10n.playerStatusPlaying
                          : context.l10n.playerStatusReady,
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.l10n.playerSettingsTooltip,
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
          PlayerArtwork(track: currentTrack, isPlaying: isPlaying),
        ],
      ),
    );
  }
}

/// Kerangka layar pemutar saat katalog/audio masih dimuat.
///
/// Bentuknya mengikuti tata letak akhir (cakram, identitas surah, progres,
/// kontrol) supaya layar tidak berkedip dari spinner penuh ke konten. Tombol
/// tutup tetap aktif agar pengguna tidak terjebak di layar tunggu.
class _PlayerSkeleton extends StatelessWidget {
  final VoidCallback onClose;

  const _PlayerSkeleton({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            12.0,
            MediaQuery.paddingOf(context).top + 6.0,
            12.0,
            0.0,
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: context.l10n.playerCloseTooltip,
                onPressed: onClose,
                icon: Icon(
                  LucideIcons.chevronDown,
                  size: 22.0,
                  color: colors.ink,
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    context.l10n.playerPreparing,
                    style: typography.caption.copyWith(color: colors.muted),
                  ),
                ),
              ),
              const SizedBox(width: 48.0),
            ],
          ),
        ),
        const SizedBox(height: 18.0),
        QfShimmer(
          child: Column(
            children: [
              const QfSkeleton.circle(size: 208.0),
              const SizedBox(height: 20.0),
              const QfSkeleton(width: 150.0, height: 26.0, borderRadius: 8.0),
              const SizedBox(height: 10.0),
              const QfSkeleton(width: 210.0, height: 13.0),
              const SizedBox(height: 36.0),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.0),
                child: QfSkeleton(
                  width: double.infinity,
                  height: 4.0,
                  borderRadius: 999.0,
                ),
              ),
              const SizedBox(height: 22.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const QfSkeleton.circle(size: 40.0),
                  const SizedBox(width: 20.0),
                  const QfSkeleton.circle(size: 64.0),
                  const SizedBox(width: 20.0),
                  const QfSkeleton.circle(size: 40.0),
                ],
              ),
              const SizedBox(height: 32.0),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.0),
                child: QfSkeleton(
                  width: double.infinity,
                  height: 156.0,
                  borderRadius: 16.0,
                ),
              ),
              const SizedBox(height: 32.0),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlayerError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _PlayerError({required this.message, required this.onRetry});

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
                onPressed: onRetry,
                icon: Icon(
                  LucideIcons.refreshCw,
                  size: 16.0,
                  color: colors.accent,
                ),
                label: Text(
                  context.l10n.commonRetry,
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

String _resolveCatalogError(AppLocalizations l10n, MediaCatalogState catalog) {
  switch (catalog.errorCode) {
    case MediaCatalogErrorCode.recitersUnavailable:
      return l10n.playerCatalogRecitersUnavailable;
    case MediaCatalogErrorCode.noFullSurahReciter:
      return l10n.playerCatalogNoFullSurahReciter;
    case MediaCatalogErrorCode.reciterHasNoTracks:
      return l10n.playerCatalogReciterHasNoTracks;
    case null:
      final msg = catalog.errorMessage;
      return (msg == null || msg.isEmpty) ? l10n.playerLoadFailed : msg;
  }
}

String _resolvePlaybackError(
  AppLocalizations l10n,
  MediaPlaybackState playback,
) {
  switch (playback.errorCode) {
    case MediaPlaybackErrorCode.playFailed:
      return l10n.playerPlaybackPlayFailed;
    case MediaPlaybackErrorCode.loadFailed:
      return l10n.playerPlaybackLoadFailed;
    case null:
      final msg = playback.errorMessage;
      return (msg == null || msg.isEmpty) ? l10n.playerLoadFailed : msg;
  }
}

String? _sleepTimerLabel(AppLocalizations l10n, int? minutes) {
  if (minutes == null) return null;
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return l10n.playerSleepTimerMinutes(rest);
  if (rest == 0) return l10n.playerSleepTimerHours(hours);
  return l10n.playerSleepTimerHoursMinutes(hours, rest);
}
