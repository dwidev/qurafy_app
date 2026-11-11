import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/pickers/qf_reciter_grid.dart';

import '../bloc/player/media_player_cubit.dart';
import '../bloc/player/media_player_state.dart';
import 'player_sheet_header.dart';

/// Lembar pemilihan qari murottal di pemutar.
///
/// Grid-nya memakai `QfReciterGrid` yang sama dengan pemilih qari di
/// preferensi bacaan.
class QariPickerSheet extends StatelessWidget {
  const QariPickerSheet({super.key});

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
          BlocProvider.value(value: cubit, child: const QariPickerSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.8;

    return SizedBox(
      height: height,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 0.0),
          child: BlocBuilder<MediaPlayerCubit, MediaPlayerState>(
            builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PlayerSheetHeader(
                    title: 'Pilih qari',
                    subtitle:
                        'Seluruh antrean diputar dengan qari yang dipilih.',
                  ),
                  const SizedBox(height: 16.0),
                  Expanded(
                    child: QfReciterGrid(
                      reciters: state.reciters,
                      selectedReciterId: state.currentReciter?.id,
                      onSelected: (reciter) {
                        context.read<MediaPlayerCubit>().selectReciter(reciter);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
