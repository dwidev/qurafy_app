import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../features/khatam/domain/entities/reading_position.dart';
import '../../../features/quran/domain/entities/verse.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_cubit.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_state.dart';
import '../../../features/quran/presentation/bloc/reader/reader_bloc.dart';
import '../../../features/quran/presentation/bloc/reader/reader_state.dart';
import '../../../features/saved_verses/presentation/bloc/saved_verses_bloc.dart';
import '../../../features/saved_verses/presentation/bloc/saved_verses_event.dart';
import '../../../features/saved_verses/presentation/bloc/saved_verses_state.dart';
import '../../../features/saved_verses/presentation/widgets/add_bookmark_note_sheet.dart';
import '../../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../../features/settings/presentation/bloc/settings_state.dart';
import '../../design_system/spacing.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';
import '../../reader/reader_verse_source.dart';
import 'qf_audio_player_bar.dart';
import 'qf_verse_list_view.dart';

/// Compact bottom-sheet reader.
///
/// Displays a surah (or any [ReaderVerseSource]) inside a draggable sheet
/// without the full page scaffolding, focus lock, save/completion policies, or
/// timer used by [QfReaderShell].
class QfReaderBottomSheet extends StatefulWidget {
  final ReaderVerseSource verseSource;
  final String title;
  final ReadingPosition startPosition;
  final bool enableAudio;
  final double initialChildSize;
  final double minChildSize;
  final double maxChildSize;

  const QfReaderBottomSheet({
    super.key,
    required this.verseSource,
    required this.title,
    this.startPosition = const ReadingPosition(page: 1, surah: 1, verse: 1),
    this.enableAudio = false,
    this.initialChildSize = 0.6,
    this.minChildSize = 0.3,
    this.maxChildSize = 0.95,
  });

  /// Convenience: shows the bottom sheet via [showModalBottomSheet].
  static Future<void> show(
    BuildContext context, {
    required ReaderVerseSource verseSource,
    required String title,
    ReadingPosition startPosition = const ReadingPosition(
      page: 1,
      surah: 1,
      verse: 1,
    ),
    bool enableAudio = false,
    double initialChildSize = 0.6,
    double minChildSize = 0.3,
    double maxChildSize = 0.95,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: false,
      builder: (_) => QfReaderBottomSheet(
        verseSource: verseSource,
        title: title,
        startPosition: startPosition,
        enableAudio: enableAudio,
        initialChildSize: initialChildSize,
        minChildSize: minChildSize,
        maxChildSize: maxChildSize,
      ),
    );
  }

  @override
  State<QfReaderBottomSheet> createState() => _QfReaderBottomSheetState();
}

class _QfReaderBottomSheetState extends State<QfReaderBottomSheet> {
  late final ReaderBloc _readerBloc;
  late final SavedVersesBloc _savedVersesBloc;
  QuranAudioCubit? _audioCubit;
  late final ScrollController _scrollController;
  final Map<String, GlobalKey> _verseKeys = {};

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _readerBloc = getIt<ReaderBloc>()..add(widget.verseSource.buildLoadEvent());
    _savedVersesBloc = getIt<SavedVersesBloc>()
      ..add(LoadSurahSavedStatusEvent(widget.startPosition.surah ?? 1));
    if (widget.enableAudio) {
      _audioCubit = getIt<QuranAudioCubit>();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _readerBloc.close();
    _savedVersesBloc.close();
    if (_audioCubit case final cubit?) {
      cubit.stop();
      cubit.close();
    }
    super.dispose();
  }

  void _maybeLoadMore(ReaderLoaded state) {
    final event = widget.verseSource.buildLoadMoreEvent(state);
    if (event == null) return;
    if (state.isLoadingMore || !state.hasNextPage) return;
    _readerBloc.add(event);
  }

  void _onFavoriteVerse(BuildContext context, Verse verse) {
    final surahNum = verse.surahNumber > 0
        ? verse.surahNumber
        : (widget.startPosition.surah ?? 1);
    context.read<SavedVersesBloc>().add(
      ToggleFavoriteVerseEvent(
        surahNumber: surahNum,
        verseNumber: verse.verseNumber,
      ),
    );
  }

  void _onBookmarkVerse(
    BuildContext context,
    Verse verse,
    SavedVersesState savedState,
  ) {
    final surahNum = verse.surahNumber > 0
        ? verse.surahNumber
        : (widget.startPosition.surah ?? 1);
    final isBookmarked = savedState.currentSurahBookmarks.contains(
      verse.verseNumber,
    );

    if (isBookmarked) {
      context.read<SavedVersesBloc>().add(
        RemoveBookmarkVerseEvent(
          surahNumber: surahNum,
          verseNumber: verse.verseNumber,
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bookmark berhasil dihapus'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      AddBookmarkNoteSheet.show(
        context,
        surahNumber: surahNum,
        surahName: widget.verseSource.title,
        verseNumber: verse.verseNumber,
        onSave: (note) {
          context.read<SavedVersesBloc>().add(
            CreateBookmarkVerseEvent(
              surahNumber: surahNum,
              verseNumber: verse.verseNumber,
              note: note,
            ),
          );
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bookmark berhasil disimpan'),
              duration: Duration(seconds: 2),
            ),
          );
        },
      );
    }
  }

  ValueChanged<Verse>? _buildOnPlayVerse(
    BuildContext context,
    ReaderLoaded state,
  ) {
    if (!widget.enableAudio || _audioCubit == null) return null;

    return (verse) {
      final audioState = _audioCubit!.state;
      final isThisActive =
          audioState.activeVerse?.verseKey == verse.verseKey &&
          audioState.isPlaying;
      if (isThisActive) {
        _audioCubit!.pause();
      } else {
        final index = state.verses.indexOf(verse);
        _audioCubit!.playVerses(
          state.verses,
          initialIndex: index >= 0 ? index : 0,
        );
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    final providers = <BlocProvider<Object?>>[
      BlocProvider<ReaderBloc>.value(value: _readerBloc),
      BlocProvider<SavedVersesBloc>.value(value: _savedVersesBloc),
      if (_audioCubit != null)
        BlocProvider<QuranAudioCubit>.value(value: _audioCubit!),
    ];

    return MultiBlocProvider(
      providers: providers,
      child: Builder(builder: _buildSheet),
    );
  }

  Widget _buildSheet(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: widget.initialChildSize,
      minChildSize: widget.minChildSize,
      maxChildSize: widget.maxChildSize,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: context.colors.paper,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(child: _buildBody(context)),
              if (widget.enableAudio) _buildAudioBar(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space2,
        QurafySpacing.space2,
        QurafySpacing.space2,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.muted.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.title,
              style: typography.heading.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: Icon(LucideIcons.x, color: colors.muted),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return BlocBuilder<ReaderBloc, ReaderState>(
      builder: (context, state) {
        if (state is ReaderLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ReaderError) {
          return _buildError(context, state.message);
        }

        if (state is ReaderLoaded) {
          if (widget.enableAudio) {
            return BlocBuilder<QuranAudioCubit, QuranAudioState>(
              builder: (context, audioState) {
                return _buildLoaded(context, state, audioState);
              },
            );
          }
          return _buildLoaded(context, state, null);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildError(BuildContext context, String message) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.alertCircle, size: 40, color: colors.muted),
            const SizedBox(height: 12),
            Text(
              message,
              style: typography.body.copyWith(color: colors.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () =>
                  _readerBloc.add(widget.verseSource.buildLoadEvent()),
              icon: Icon(LucideIcons.refreshCw, size: 16, color: colors.accent),
              label: Text(
                'Coba Lagi',
                style: typography.caption.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoaded(
    BuildContext context,
    ReaderLoaded state,
    QuranAudioState? audioState,
  ) {
    final activeVerseKey = audioState?.activeVerse?.verseKey;
    final activeWordPosition = audioState?.activeWordPosition;
    final isPlaying = audioState?.isPlaying ?? false;
    final onPlayVerse = _buildOnPlayVerse(context, state);

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollUpdateNotification) {
          final metrics = notification.metrics;
          if (metrics.extentAfter < 500) {
            _maybeLoadMore(state);
          }
        }
        return false;
      },
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, settingsState) {
              final settings = settingsState is SettingsLoaded
                  ? settingsState.settings
                  : null;

              return BlocBuilder<SavedVersesBloc, SavedVersesState>(
                builder: (context, savedState) {
                  return QfVerseListView(
                    verses: state.verses,
                    isLoading: false,
                    verseKeyMap: _verseKeys,
                    arabicFontFamily: settings?.arabicFontFamily,
                    arabicFontSize: settings?.arabicFontSize,
                    showTranslation: settings?.showTranslation ?? true,
                    showTransliteration: settings?.showTransliteration ?? false,
                    showSurahBismillahHeader: true,
                    isLoadingMore: state.isLoadingMore,
                    activeVerseKey: activeVerseKey,
                    activeWordPosition: activeWordPosition,
                    isAudioPlaying: isPlaying,
                    onPlayVerse: onPlayVerse,
                    favoriteVerseNumbers: savedState.currentSurahFavorites,
                    bookmarkedVerseNumbers: savedState.currentSurahBookmarks,
                    onFavoriteVerse: (verse) =>
                        _onFavoriteVerse(context, verse),
                    onBookmarkVerse: (verse) =>
                        _onBookmarkVerse(context, verse, savedState),
                    onRetry: () =>
                        _readerBloc.add(widget.verseSource.buildLoadEvent()),
                    footerWidgets: [
                      const SizedBox(height: QurafySpacing.space4),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAudioBar(BuildContext context) {
    return BlocBuilder<QuranAudioCubit, QuranAudioState>(
      builder: (context, audioState) {
        if (!audioState.hasActiveAudio || _audioCubit == null) {
          return const SizedBox.shrink();
        }

        final activeVerse = audioState.activeVerse!;
        return QfAudioPlayerBar(
          title: 'QS. ${widget.title} : Ayat ${activeVerse.verseNumber}',
          subtitle: "Murottal Al-Qur'an",
          isPlaying: audioState.isPlaying,
          isBuffering: audioState.isBuffering,
          position: audioState.position,
          duration: audioState.duration,
          onPlayPause: () => _audioCubit!.togglePlayPause(),
          onPrevious: () => _audioCubit!.previous(),
          onNext: () => _audioCubit!.next(),
          onClose: () => _audioCubit!.stop(),
        );
      },
    );
  }
}
