import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/reader/qf_audio_player_bar.dart';
import '../../../../core/widgets/reader/qf_verse_list_view.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_state.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../../domain/entities/verse.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_bloc.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_event.dart';
import '../../../saved_verses/presentation/widgets/add_bookmark_note_sheet.dart';
import '../bloc/audio/quran_audio_cubit.dart';
import '../bloc/audio/quran_audio_state.dart';
import '../bloc/reader/reader_bloc.dart';
import '../bloc/reader/reader_event.dart';
import '../bloc/reader/reader_state.dart';

class QuranReaderPage extends StatefulWidget {
  final String surahName;
  final int chapterNumber;
  final int initialVerse;

  const QuranReaderPage({
    super.key,
    required this.surahName,
    required this.chapterNumber,
    this.initialVerse = 1,
  });

  @override
  State<QuranReaderPage> createState() => _QuranReaderPageState();
}

class _QuranReaderPageState extends State<QuranReaderPage> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _verseKeyMap = {};
  late final QuranAudioCubit _audioCubit;
  bool _hasInitialScrolled = false;

  @override
  void initState() {
    super.initState();
    _audioCubit = getIt<QuranAudioCubit>();
  }

  void _loadMoreWhenNeeded(BuildContext blocContext) {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;
    final prefetchThreshold = position.viewportDimension * 2.5;
    if (position.extentAfter > prefetchThreshold) {
      return;
    }
    blocContext.read<ReaderBloc>().add(const LoadMoreSurahReaderEvent());
  }

  void _scrollToVerseKey(String verseKey) {
    final key = _verseKeyMap[verseKey];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: Duration.zero,
        alignment: 0.15,
      );
    }
  }

  @override
  void dispose() {
    _audioCubit.stop().then((_) {
      _audioCubit.close();
      _scrollController.dispose();
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (ctx) {
            final settingsState = ctx.read<SettingsBloc>().state;
            final recitationId = settingsState is SettingsLoaded
                ? settingsState.settings.recitationId
                : 7;

            return getIt<ReaderBloc>()..add(
              LoadSurahReaderEvent(
                chapterNumber: widget.chapterNumber,
                surahName: widget.surahName,
                recitationId: recitationId,
              ),
            );
          },
        ),
        BlocProvider(
          create: (_) =>
              getIt<SavedVersesBloc>()
                ..add(LoadSurahSavedStatusEvent(widget.chapterNumber)),
        ),
        BlocProvider.value(value: _audioCubit),
      ],
      child: BlocConsumer<ReaderBloc, ReaderState>(
        listener: (context, state) {
          if (state is ReaderLoaded) {
            if (state.hasNextPage && !state.isLoadingMore) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _loadMoreWhenNeeded(context);
              });
            }

            if (!_hasInitialScrolled && widget.initialVerse > 1) {
              _hasInitialScrolled = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _scrollToVerseKey(
                  '${widget.chapterNumber}:${widget.initialVerse}',
                );
              });
            }
          }
        },
        builder: (context, state) {
          final title = (state is ReaderLoaded)
              ? state.title
              : widget.surahName;
          final verses = (state is ReaderLoaded) ? state.verses : <Verse>[];
          final isLoading = state is ReaderLoading;
          final errorMessage = (state is ReaderError) ? state.message : null;

          return Scaffold(
            backgroundColor: colors.paper,
            body: SafeArea(
              top: false,
              child: BlocBuilder<SettingsBloc, SettingsState>(
                builder: (context, settingsState) {
                  final settings = (settingsState is SettingsLoaded)
                      ? settingsState.settings
                      : null;
                  final fontFamily = settings?.arabicFontFamily;
                  final fontSize = settings?.arabicFontSize;
                  final showTranslation = settings?.showTranslation ?? true;
                  final showTransliteration =
                      settings?.showTransliteration ?? false;
                  final recitationId = settings?.recitationId ?? 7;

                  return BlocConsumer<QuranAudioCubit, QuranAudioState>(
                    listenWhen: (previous, current) =>
                        previous.activeVerse?.verseKey !=
                        current.activeVerse?.verseKey,
                    listener: (context, audioState) {
                      final activeVerse = audioState.activeVerse;
                      if (activeVerse != null) {
                        _scrollToVerseKey(activeVerse.verseKey);
                      }
                    },
                    builder: (context, audioState) {
                      final activeVerseKey = audioState.activeVerse?.verseKey;
                      final activeWordPos = audioState.activeWordPosition;
                      final isPlaying = audioState.isPlaying;
                      final hasActiveAudio = audioState.hasActiveAudio;

                      return Stack(
                        children: [
                          NotificationListener<ScrollUpdateNotification>(
                            onNotification: (notification) {
                              _loadMoreWhenNeeded(context);
                              return false;
                            },
                            child: CustomScrollView(
                              controller: _scrollController,
                              physics: hasActiveAudio
                                  ? const NeverScrollableScrollPhysics()
                                  : const AlwaysScrollableScrollPhysics(),
                              slivers: [
                                SliverPersistentHeader(
                                  pinned: true,
                                  delegate: _QuranReaderHeaderDelegate(
                                    surahName: title,
                                    statusBarHeight: statusBarHeight,
                                    onBackPressed: () => context.pop(),
                                    onPlayAllPressed: verses.isNotEmpty
                                        ? () {
                                            if (audioState.isPlaying) {
                                              _audioCubit.pause();
                                            } else {
                                              _audioCubit.playVerses(verses);
                                            }
                                          }
                                        : null,
                                    isPlayingAll: audioState.isPlaying,
                                  ),
                                ),
                                BlocBuilder<SavedVersesBloc, SavedVersesState>(
                                  builder: (context, savedState) {
                                    return QfVerseListView(
                                      verses: verses,
                                      verseKeyMap: _verseKeyMap,
                                      isLoading: isLoading,
                                      errorMessage: errorMessage,
                                      arabicFontFamily: fontFamily,
                                      arabicFontSize: fontSize,
                                      showTranslation: showTranslation,
                                      showTransliteration: showTransliteration,
                                      activeVerseKey: activeVerseKey,
                                      activeWordPosition: activeWordPos,
                                      isAudioPlaying: isPlaying,
                                      favoriteVerseNumbers:
                                          savedState.currentSurahFavorites,
                                      bookmarkedVerseNumbers:
                                          savedState.currentSurahBookmarks,
                                      onPlayVerse: (v) {
                                        if (activeVerseKey == v.verseKey &&
                                            audioState.isPlaying) {
                                          _audioCubit.pause();
                                        } else {
                                          final targetIndex = verses.indexOf(v);
                                          _audioCubit.playVerses(
                                            verses,
                                            initialIndex: targetIndex >= 0
                                                ? targetIndex
                                                : 0,
                                          );
                                        }
                                      },
                                      onFavoriteVerse: (v) {
                                        context.read<SavedVersesBloc>().add(
                                          ToggleFavoriteVerseEvent(
                                            surahNumber: widget.chapterNumber,
                                            verseNumber: v.verseNumber,
                                          ),
                                        );
                                      },
                                      onBookmarkVerse: (v) {
                                        final isBookmarked = savedState
                                            .currentSurahBookmarks
                                            .contains(v.verseNumber);
                                        if (isBookmarked) {
                                          // Unbookmark immediately
                                          context.read<SavedVersesBloc>().add(
                                            RemoveBookmarkVerseEvent(
                                              surahNumber: widget.chapterNumber,
                                              verseNumber: v.verseNumber,
                                            ),
                                          );
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Bookmark berhasil dihapus',
                                              ),
                                              duration: Duration(seconds: 2),
                                            ),
                                          );
                                        } else {
                                          // Show note sheet to add bookmark
                                          AddBookmarkNoteSheet.show(
                                            context,
                                            surahNumber: widget.chapterNumber,
                                            surahName: widget.surahName,
                                            verseNumber: v.verseNumber,
                                            onSave: (note) {
                                              context
                                                  .read<SavedVersesBloc>()
                                                  .add(
                                                    CreateBookmarkVerseEvent(
                                                      surahNumber:
                                                          widget.chapterNumber,
                                                      verseNumber:
                                                          v.verseNumber,
                                                      note: note,
                                                    ),
                                                  );
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Bookmark berhasil disimpan',
                                                      ),
                                                      duration: Duration(
                                                        seconds: 2,
                                                      ),
                                                    ),
                                                  );
                                            },
                                          );
                                        }
                                      },
                                      isLoadingMore:
                                          state is ReaderLoaded &&
                                          state.isLoadingMore,
                                      onRetry: () {
                                        context.read<ReaderBloc>().add(
                                          LoadSurahReaderEvent(
                                            chapterNumber: widget.chapterNumber,
                                            surahName: widget.surahName,
                                            recitationId: recitationId,
                                          ),
                                        );
                                      },
                                      footerWidgets: [
                                        SizedBox(
                                          height: hasActiveAudio
                                              ? 90
                                              : QurafySpacing.space8,
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),

                          // Floating Audio Player Bar
                          if (hasActiveAudio)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: MediaQuery.of(context).padding.bottom,
                              child: QfAudioPlayerBar(
                                title:
                                    'QS. $title : Ayat ${audioState.activeVerse!.verseNumber}',
                                subtitle: 'Murottal Al-Qur\'an',
                                isPlaying: audioState.isPlaying,
                                isBuffering: audioState.isBuffering,
                                position: audioState.position,
                                duration: audioState.duration,
                                onPlayPause: () =>
                                    _audioCubit.togglePlayPause(),
                                onPrevious: () => _audioCubit.previous(),
                                onNext: () => _audioCubit.next(),
                                onClose: () => _audioCubit.stop(),
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _QuranReaderHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String surahName;
  final double statusBarHeight;
  final VoidCallback onBackPressed;
  final VoidCallback? onPlayAllPressed;
  final bool isPlayingAll;

  const _QuranReaderHeaderDelegate({
    required this.surahName,
    required this.statusBarHeight,
    required this.onBackPressed,
    this.onPlayAllPressed,
    this.isPlayingAll = false,
  });

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => minExtent;

  @override
  bool shouldRebuild(covariant _QuranReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.statusBarHeight != statusBarHeight ||
        oldDelegate.isPlayingAll != isPlayingAll;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: Stack(
        children: [
          Positioned(
            top: statusBarHeight + 4,
            left: 4,
            child: IconButton(
              icon: Icon(LucideIcons.chevronLeft, color: colors.ink, size: 24),
              onPressed: onBackPressed,
            ),
          ),
          Positioned(
            top: statusBarHeight + 16,
            left: 56,
            right: 96,
            child: Center(
              child: Text(
                surahName,
                style: typography.fontVoice.copyWith(
                  color: colors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Positioned(
            top: statusBarHeight + 4,
            right: 44,
            child: IconButton(
              icon: Icon(
                isPlayingAll ? LucideIcons.pause : LucideIcons.play,
                color: isPlayingAll ? colors.accent : colors.ink,
                size: 20,
              ),
              tooltip: isPlayingAll ? 'Jeda Audio' : 'Putar Surah',
              onPressed: onPlayAllPressed,
            ),
          ),
          Positioned(
            top: statusBarHeight + 4,
            right: 4,
            child: IconButton(
              icon: Icon(
                LucideIcons.slidersHorizontal,
                color: colors.ink,
                size: 20,
              ),
              tooltip: 'Preferensi Bacaan',
              onPressed: () {
                context.push(AppRouter.readerPreferencesPath);
              },
            ),
          ),
        ],
      ),
    );
  }
}
