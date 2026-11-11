import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_segmented_tabs.dart';

import '../bloc/player/media_player_cubit.dart';
import '../../domain/entities/ambient_sound.dart';
import '../bloc/player/media_player_state.dart';
import 'ambient_sound_picker.dart';
import 'player_sheet_header.dart';
import 'player_transport_controls.dart';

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
    final cubit = context.read<MediaPlayerCubit>();

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const PlayerSettingsSheet()),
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
        child: BlocBuilder<MediaPlayerCubit, MediaPlayerState>(
          builder: (context, state) {
            final cubit = context.read<MediaPlayerCubit>();
            final speedIndex = _speeds.indexOf(state.speed);
            final sleepIndex = state.sleepTimerMinutes == null
                ? 0
                : _sleepOptions.indexOf(state.sleepTimerMinutes!) + 1;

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
                    onChanged: (index) => cubit.setSpeed(_speeds[index]),
                  ),
                  const SizedBox(height: 24.0),
                  const QfSectionLabel('Ulangi'),
                  const SizedBox(height: 10.0),
                  QfSegmentedTabs(
                    labels: const ['Mati', 'Semua', 'Satu'],
                    selectedIndex: state.repeatMode.index,
                    onChanged: (index) =>
                        cubit.setRepeatMode(PlayerRepeatMode.values[index]),
                  ),
                  const SizedBox(height: 24.0),
                  QfSectionLabel(
                    'Suara latar',
                    trailing: state.ambient == AmbientSound.none
                        ? null
                        : Text(
                            state.ambient.label,
                            style: typography.caption.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                  ),
                  const SizedBox(height: 4.0),
                  AmbientSoundPicker(
                    selected: state.ambient,
                    volume: state.ambientVolume,
                    onSelected: cubit.setAmbient,
                    onVolumeChanged: cubit.setAmbientVolume,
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
                        value: state.autoNext,
                        activeThumbColor: colors.accent,
                        onChanged: (_) => cubit.toggleAutoNext(),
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
                      if (state.sleepTimerMinutes == null)
                        Icon(LucideIcons.moon, size: 15.0, color: colors.faint)
                      else
                        Text(
                          '${state.sleepTimerMinutes} menit',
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
                    onChanged: (index) => cubit.setSleepTimer(
                      index == 0 ? null : _sleepOptions[index - 1],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
