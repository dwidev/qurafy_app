import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/constants/feature_keys.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_segmented_tabs.dart';
import 'package:qurafy_app/core/widgets/qf_pro_feature_wrapper.dart';

import '../../domain/entities/ambient_sound.dart';
import '../../domain/entities/player_repeat_mode.dart';
import '../bloc/playback/media_playback_cubit.dart';
import '../bloc/playback/media_playback_state.dart';
import '../bloc/settings/media_settings_cubit.dart';
import '../bloc/settings/media_settings_state.dart';
import 'ambient_sound_picker.dart';
import 'player_sheet_header.dart';
import 'player_transport_controls.dart';
import 'player_volume_slider.dart';

/// Lembar pengaturan pemutaran: kecepatan, pengulangan, suara latar, dan timer.
///
/// Disusun sebagai satu alur vertikal tanpa kartu bertumpuk — sheet ini sudah
/// berdiri di atas `surface`, jadi pemisah antarbagian cukup ruang dan label,
/// sesuai pola halaman Pengaturan.
class PlayerSettingsSheet extends StatelessWidget {
  static const _speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
  static const _sleepOptions = [15, 30, 60];

  const PlayerSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    final colors = context.colors;
    final settingsCubit = context.read<MediaSettingsCubit>();
    final playbackCubit = context.read<MediaPlaybackCubit>();

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settingsCubit),
          BlocProvider.value(value: playbackCubit),
        ],
        child: const PlayerSettingsSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 24.0),
        child: BlocBuilder<MediaSettingsCubit, MediaSettingsState>(
          builder: (context, settings) {
            return BlocBuilder<MediaPlaybackCubit, MediaPlaybackState>(
              builder: (context, playback) {
                final settingsCubit = context.read<MediaSettingsCubit>();
                final playbackCubit = context.read<MediaPlaybackCubit>();
                final speedIndex = _speeds.indexOf(settings.speed);
                final sleepIndex = settings.sleepTimerMinutes == null
                    ? 0
                    : _sleepOptions.indexOf(settings.sleepTimerMinutes!) + 1;

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PlayerSheetHeader(
                        title: 'Pengaturan pemutaran',
                        subtitle:
                            'Sesuaikan cara murottal diputar di perangkat ini.',
                      ),
                      const SizedBox(height: 28.0),
                      const QfSectionLabel('Kecepatan putar'),
                      const SizedBox(height: 10.0),
                      QfSegmentedTabs(
                        labels: [
                          for (final speed in _speeds) formatPlayerSpeed(speed),
                        ],
                        selectedIndex: speedIndex == -1 ? 1 : speedIndex,
                        onChanged: (index) =>
                            settingsCubit.setSpeed(_speeds[index]),
                      ),
                      const SizedBox(height: 24.0),
                      const QfSectionLabel('Ulangi'),
                      const SizedBox(height: 10.0),
                      QfSegmentedTabs(
                        labels: const ['Mati', 'Semua', 'Satu'],
                        selectedIndex: settings.repeatMode.index,
                        onChanged: (index) => settingsCubit.setRepeatMode(
                          PlayerRepeatMode.values[index],
                        ),
                      ),
                      const SizedBox(height: 24.0),
                      const QfSectionLabel('Volume'),
                      const SizedBox(height: 6.0),
                      PlayerVolumeSlider(
                        label: 'Murottal',
                        value: playback.quranVolume,
                        onChanged: playbackCubit.setQuranVolume,
                      ),
                      const SizedBox(height: 8.0),
                      PlayerVolumeSlider(
                        label: 'Suara latar',
                        value: playback.ambientVolume,
                        onChanged: playbackCubit.setAmbientVolume,
                      ),
                      const SizedBox(height: 24.0),
                      QfSectionLabel(
                        'Suara latar',
                        trailing: playback.ambient == AmbientSound.none
                            ? null
                            : Text(
                                playback.ambient.label,
                                style: typography.caption.copyWith(
                                  color: colors.accent,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                      const SizedBox(height: 4.0),
                      AmbientSoundPicker(
                        selected: playback.ambient,
                        isLoading: playback.isAmbientLoading,
                        onSelected: playbackCubit.toggleAmbient,
                      ),
                      const SizedBox(height: 20.0),
                      QfProFeatureWrapper(
                        featureKey: FeatureKeys.backgroundAudio,
                        dimmed: true,
                        dimOpacity: 0.45,
                        showBadge: true,
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Audio di latar belakang',
                                    style: typography.body.copyWith(
                                      color: colors.ink,
                                      fontSize: 14.0,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    'Murottal tetap diputar saat aplikasi ditinggalkan. Khusus Pro.',
                                    style: typography.caption.copyWith(
                                      color: colors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12.0),
                            Switch.adaptive(
                              value: settings.backgroundAudioEnabled,
                              activeThumbColor: colors.accent,
                              onChanged: settingsCubit.setBackgroundAudio,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20.0),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lanjut otomatis',
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2.0),
                                Text(
                                  'Pindah ke surah berikutnya setelah track habis.',
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12.0),
                          Switch.adaptive(
                            value: settings.autoNext,
                            activeThumbColor: colors.accent,
                            onChanged: (_) => settingsCubit.toggleAutoNext(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20.0),
                      Row(
                        children: [
                          Text(
                            'Timer tidur',
                            style: typography.body.copyWith(
                              color: colors.ink,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          if (settings.sleepTimerMinutes == null)
                            Icon(
                              LucideIcons.moon,
                              size: 15.0,
                              color: colors.faint,
                            )
                          else
                            Text(
                              '${settings.sleepTimerMinutes} menit',
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10.0),
                      QfSegmentedTabs(
                        labels: const ['Mati', '15 mnt', '30 mnt', '60 mnt'],
                        selectedIndex: sleepIndex,
                        onChanged: (index) => settingsCubit.setSleepTimer(
                          index == 0 ? null : _sleepOptions[index - 1],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
