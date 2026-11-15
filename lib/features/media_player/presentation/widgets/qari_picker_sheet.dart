import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/pickers/qf_reciter_preview_grid.dart';

import '../bloc/catalog/media_catalog_cubit.dart';
import '../bloc/catalog/media_catalog_state.dart';
import '../bloc/playback/media_playback_cubit.dart';
import 'player_sheet_header.dart';

/// Lembar pemilihan qari murottal di pemutar.
///
/// Grid-nya memakai `QfReciterPreviewGrid` yang sama dengan pemilih qari di
/// preferensi bacaan, lengkap dengan tombol cuplikan audio.
class QariPickerSheet extends StatelessWidget {
  final VoidCallback? onSampleStarted;

  const QariPickerSheet({super.key, this.onSampleStarted});

  static Future<void> show(BuildContext context) {
    final colors = context.colors;
    final catalogCubit = context.read<MediaCatalogCubit>();
    final playbackCubit = context.read<MediaPlaybackCubit>();

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) => BlocProvider.value(
        value: catalogCubit,
        child: QariPickerSheet(
          onSampleStarted: () {
            if (playbackCubit.state.isPlaying) playbackCubit.togglePlay();
          },
        ),
      ),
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
          child: BlocBuilder<MediaCatalogCubit, MediaCatalogState>(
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
                    child: QfReciterPreviewGrid(
                      reciters: state.reciters,
                      selectedReciterId: state.selectedReciter?.id,
                      onSampleStarted: onSampleStarted,
                      onSelected: (reciter) async {
                        final selected = await context
                            .read<MediaCatalogCubit>()
                            .selectReciter(reciter);
                        if (!selected) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Qari ini belum punya audio full-surah.',
                                ),
                              ),
                            );
                          }
                          return;
                        }
                        if (context.mounted) Navigator.pop(context);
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
