import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:qurafy_app/core/constants/feature_keys.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_segmented_tabs.dart';
import 'package:qurafy_app/core/widgets/pickers/qf_inline_time_picker.dart';
import 'package:qurafy_app/core/widgets/qf_pro_feature_wrapper.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/ambient_sound.dart';
import '../../domain/entities/media_settings.dart';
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
class PlayerSettingsSheet extends StatefulWidget {
  const PlayerSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    final colors = context.colors;
    final settingsCubit = context.read<MediaSettingsCubit>();
    final playbackCubit = context.read<MediaPlaybackCubit>();

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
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
  State<PlayerSettingsSheet> createState() => _PlayerSettingsSheetState();
}

class _PlayerSettingsSheetState extends State<PlayerSettingsSheet> {
  static const _speeds = MediaSettings.speeds;
  static const _sleepOptions = [15, 30, 60];

  bool _customSelected = false;
  bool _customInitialized = false;
  int _customHour = 0;
  int _customMinute = 0;
  int _nowHour = 0;
  int _nowMinute = 0;
  int _nowTotalMinutes = 0;

  int get _customMinutes {
    final target = (_customHour * 60) + _customMinute;
    final diff = target - _nowTotalMinutes;
    return diff < 1 ? 1 : diff;
  }

  void _initializeCustom(MediaSettingsState settings) {
    if (_customInitialized) return;
    _customInitialized = true;

    final now = DateTime.now();
    _nowHour = now.hour;
    _nowMinute = now.minute;
    _nowTotalMinutes = (_nowHour * 60) + _nowMinute;
    _customHour = _nowHour;
    _customMinute = _nowMinute;

    final minutes = settings.sleepTimerMinutes;
    _customSelected = minutes != null && !_sleepOptions.contains(minutes);
  }

  void _onSleepOptionChanged(MediaSettingsCubit cubit, int index) {
    if (index == 3) {
      setState(() => _customSelected = true);
      return;
    }
    setState(() => _customSelected = false);
    cubit.setSleepTimer(_sleepOptions[index]);
    Navigator.of(context).pop();
  }

  void _toggleSleepTimer(MediaSettingsCubit cubit, bool enabled) {
    if (!enabled) {
      setState(() => _customSelected = false);
      cubit.setSleepTimer(null);
      return;
    }
    setState(() => _customSelected = false);
    cubit.setSleepTimer(_sleepOptions.first);
  }

  void _onCustomChanged(int hour, int minute) {
    final safeMinute = hour == _nowHour && minute < _nowMinute
        ? _nowMinute
        : minute;
    setState(() {
      _customHour = hour;
      _customMinute = safeMinute;
    });
    context.read<MediaSettingsCubit>().setSleepTimer(_customMinutes);
  }

  String _formatSleep(AppLocalizations l10n, int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return l10n.playerDurationMinutes(rest);
    if (rest == 0) return l10n.playerDurationHours(hours);
    return l10n.playerDurationHoursMinutes(hours, rest);
  }

  String _formatClock(int totalMinutes) {
    final hour = (totalMinutes ~/ 60) % 24;
    final minute = totalMinutes % 60;
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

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
                _initializeCustom(settings);
                final speedIndex = _speeds.indexOf(settings.speed);
                final presetIndex = settings.sleepTimerMinutes == null
                    ? -1
                    : _sleepOptions.indexOf(settings.sleepTimerMinutes!);
                final sleepEnabled =
                    settings.sleepTimerMinutes != null || _customSelected;
                final sleepIndex = _customSelected
                    ? 3
                    : presetIndex >= 0
                    ? presetIndex
                    : 0;

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PlayerSheetHeader(
                        title: l10n.playerSettingsTitle,
                        subtitle: l10n.playerSettingsSubtitle,
                        onClose: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(height: 28.0),
                      QfSectionLabel(l10n.playerPlaybackSpeed),
                      const SizedBox(height: 10.0),
                      QfSegmentedTabs(
                        labels: [
                          for (final speed in _speeds)
                            formatPlayerSpeed(context, speed),
                        ],
                        selectedIndex: speedIndex == -1 ? 1 : speedIndex,
                        onChanged: (index) =>
                            settingsCubit.setSpeed(_speeds[index]),
                      ),
                      const SizedBox(height: 24.0),
                      QfSectionLabel(l10n.playerRepeat),
                      const SizedBox(height: 10.0),
                      QfSegmentedTabs(
                        labels: [
                          l10n.playerRepeatOff,
                          l10n.playerRepeatAll,
                          l10n.playerRepeatOne,
                        ],
                        selectedIndex: settings.repeatMode.index,
                        onChanged: (index) => settingsCubit.setRepeatMode(
                          PlayerRepeatMode.values[index],
                        ),
                      ),
                      const SizedBox(height: 24.0),
                      QfSectionLabel(l10n.playerVolume),
                      const SizedBox(height: 6.0),
                      PlayerVolumeSlider(
                        label: l10n.playerVolumeMurottal,
                        value: playback.quranVolume,
                        onChanged: playbackCubit.setQuranVolume,
                        onChangeEnd: (_) => playbackCubit.persistVolumes(),
                      ),
                      const SizedBox(height: 8.0),
                      PlayerVolumeSlider(
                        label: l10n.playerAmbientSound,
                        value: playback.ambientVolume,
                        onChanged: playbackCubit.setAmbientVolume,
                        onChangeEnd: (_) => playbackCubit.persistVolumes(),
                      ),
                      const SizedBox(height: 24.0),
                      QfSectionLabel(
                        l10n.playerAmbientSound,
                        trailing: playback.ambient == AmbientSound.none
                            ? null
                            : Text(
                                ambientSoundLabel(l10n, playback.ambient),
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
                                    l10n.playerBackgroundAudioTitle,
                                    style: typography.body.copyWith(
                                      color: colors.ink,
                                      fontSize: 14.0,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    l10n.playerBackgroundAudioSubtitle,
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
                                  l10n.playerAutoNextTitle,
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2.0),
                                Text(
                                  l10n.playerAutoNextSubtitle,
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.playerSleepTimerTitle,
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (sleepEnabled) ...[
                                  const SizedBox(height: 2.0),
                                  Text(
                                    _customSelected
                                        ? _formatClock(
                                            _nowTotalMinutes +
                                                settings.sleepTimerMinutes!,
                                          )
                                        : _formatSleep(
                                            l10n,
                                            settings.sleepTimerMinutes!,
                                          ),
                                    style: typography.caption.copyWith(
                                      color: colors.accent,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12.0),
                          Switch.adaptive(
                            value: sleepEnabled,
                            activeThumbColor: colors.accent,
                            onChanged: (value) =>
                                _toggleSleepTimer(settingsCubit, value),
                          ),
                        ],
                      ),
                      if (sleepEnabled) ...[
                        const SizedBox(height: 10.0),
                        QfSegmentedTabs(
                          labels: [
                            l10n.playerDurationMinutes(15),
                            l10n.playerDurationMinutes(30),
                            l10n.playerDurationMinutes(60),
                            l10n.playerSleepTimerCustom,
                          ],
                          selectedIndex: sleepIndex,
                          onChanged: (index) =>
                              _onSleepOptionChanged(settingsCubit, index),
                        ),
                        if (_customSelected) ...[
                          const SizedBox(height: 2.0),
                          Center(
                            child: QfInlineTimePicker(
                              hour: _customHour,
                              minute: _customMinute,
                              hourStart: 0,
                              hourCount: 24,
                              disabledHourBefore: _nowHour,
                              disabledMinuteBefore: _nowMinute,
                              onChanged: _onCustomChanged,
                              onMinuteSelected: () =>
                                  Navigator.of(context).pop(),
                            ),
                          ),
                        ],
                      ],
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
