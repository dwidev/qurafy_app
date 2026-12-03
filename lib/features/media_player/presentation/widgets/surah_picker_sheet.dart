import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_text_field.dart';

import '../bloc/catalog/media_catalog_cubit.dart';
import '../bloc/catalog/media_catalog_state.dart';
import '../bloc/playback/media_playback_cubit.dart';
import '../bloc/playback/media_playback_state.dart';
import 'player_progress_bar.dart';
import 'player_sheet_header.dart';

/// Lembar pemilihan surah yang akan diputar, lengkap dengan pencarian.
class SurahPickerSheet extends StatefulWidget {
  const SurahPickerSheet({super.key});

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
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: catalogCubit),
          BlocProvider.value(value: playbackCubit),
        ],
        child: const SurahPickerSheet(),
      ),
    );
  }

  @override
  State<SurahPickerSheet> createState() => _SurahPickerSheetState();
}

class _SurahPickerSheetState extends State<SurahPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<int> _filteredIndexes(MediaCatalogState state) {
    if (_query.trim().isEmpty) {
      return List<int>.generate(state.queue.length, (index) => index);
    }
    final query = _query.trim().toLowerCase();
    return [
      for (var i = 0; i < state.queue.length; i++)
        if (state.queue[i].surah.name.toLowerCase().contains(query) ||
            state.queue[i].surah.translation.toLowerCase().contains(query) ||
            state.queue[i].surah.number.toString().contains(query))
          i,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final height = MediaQuery.sizeOf(context).height * 0.85;

    return SizedBox(
      height: height,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 0.0),
          child: BlocBuilder<MediaCatalogCubit, MediaCatalogState>(
            builder: (context, catalog) {
              return BlocBuilder<MediaPlaybackCubit, MediaPlaybackState>(
                builder: (context, playback) {
                  final indexes = _filteredIndexes(catalog);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PlayerSheetHeader(
                        title: context.l10n.playerSelectSurah,
                        subtitle: context.l10n.playerSelectSurahSubtitle,
                      ),
                      const SizedBox(height: 12.0),
                      QfTextField(
                        controller: _searchController,
                        hint: context.l10n.playerSearchSurahHint,
                        onChanged: (value) => setState(() => _query = value),
                        prefixIcon: Icon(
                          LucideIcons.search,
                          size: 20.0,
                          color: colors.faint,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: context.l10n.playerClearSearchTooltip,
                                icon: Icon(
                                  LucideIcons.x,
                                  size: 18.0,
                                  color: colors.muted,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              ),
                      ),
                      const SizedBox(height: 8.0),
                      Expanded(
                        child: indexes.isEmpty
                            ? Center(
                                child: Text(
                                  context.l10n.playerSurahNotFound,
                                  style: typography.body.copyWith(
                                    color: colors.muted,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 16.0),
                                itemCount: indexes.length,
                                itemBuilder: (context, position) {
                                  final index = indexes[position];
                                  final track = catalog.queue[index];
                                  final isCurrent =
                                      index == playback.currentIndex;

                                  return InkWell(
                                    onTap: () {
                                      context
                                          .read<MediaPlaybackCubit>()
                                          .playTrackAt(index);
                                      Navigator.pop(context);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10.0,
                                      ),
                                      decoration: BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color: colors.edgeSoft,
                                            width: 1.0,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 36.0,
                                            height: 36.0,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: isCurrent
                                                  ? colors.accentSoft
                                                  : colors.edgeSoft,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    QurafySpacing.radiusXl,
                                                  ),
                                            ),
                                            child: Text(
                                              '${track.surah.number}',
                                              style: typography.caption
                                                  .copyWith(
                                                    color: isCurrent
                                                        ? colors.accent
                                                        : colors.body,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(
                                            width: QurafySpacing.space3,
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  track.surah.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: typography.body
                                                      .copyWith(
                                                        color: isCurrent
                                                            ? colors.accent
                                                            : colors.ink,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                ),
                                                const SizedBox(height: 2.0),
                                                Text(
                                                  '${track.surah.translation} • ${context.l10n.playerAyahCount(track.surah.totalVerses)}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: typography.caption
                                                      .copyWith(
                                                        color: colors.muted,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(
                                            width: QurafySpacing.space2,
                                          ),
                                          Icon(
                                            isCurrent
                                                ? LucideIcons.volume2
                                                : LucideIcons.play,
                                            size: 16.0,
                                            color: isCurrent
                                                ? colors.accent
                                                : colors.faint,
                                          ),
                                          const SizedBox(width: 8.0),
                                          Text(
                                            formatPlayerTime(track.duration),
                                            style: typography.caption.copyWith(
                                              color: colors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
