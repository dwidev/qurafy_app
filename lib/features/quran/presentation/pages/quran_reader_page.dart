import '../../../../core/router/app_router.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/reader/qf_verse_list_view.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../../domain/entities/verse.dart';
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

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => getIt<ReaderBloc>()
            ..add(
              LoadSurahReaderEvent(
                chapterNumber: widget.chapterNumber,
                surahName: widget.surahName,
              ),
            ),
        ),
      ],
      child: BlocConsumer<ReaderBloc, ReaderState>(
        listener: (context, state) {
          if (state is ReaderLoaded &&
              state.hasNextPage &&
              !state.isLoadingMore) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _loadMoreWhenNeeded(context);
            });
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
              child: NotificationListener<ScrollUpdateNotification>(
                onNotification: (notification) {
                  _loadMoreWhenNeeded(context);
                  return false;
                },
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _QuranReaderHeaderDelegate(
                        surahName: title,
                        statusBarHeight: statusBarHeight,
                        onBackPressed: () => context.pop(),
                      ),
                    ),
                    BlocBuilder<SettingsBloc, SettingsState>(
                      builder: (context, settingsState) {
                        final fontFamily = (settingsState is SettingsLoaded)
                            ? settingsState.settings.arabicFontFamily
                            : null;
                        final fontSize = (settingsState is SettingsLoaded)
                            ? settingsState.settings.arabicFontSize
                            : null;

                        return QfVerseListView(
                          verses: verses,
                          verseKeyMap: {},
                          isLoading: isLoading,
                          errorMessage: errorMessage,
                          arabicFontFamily: fontFamily,
                          arabicFontSize: fontSize,
                          isLoadingMore:
                              state is ReaderLoaded && state.isLoadingMore,
                          onRetry: () {
                            context.read<ReaderBloc>().add(
                              LoadSurahReaderEvent(
                                chapterNumber: widget.chapterNumber,
                                surahName: widget.surahName,
                              ),
                            );
                          },
                          footerWidgets: const [
                            SizedBox(height: QurafySpacing.space8),
                          ],
                        );
                      },
                    ),
                  ],
                ),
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

  const _QuranReaderHeaderDelegate({
    required this.surahName,
    required this.statusBarHeight,
    required this.onBackPressed,
  });

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => minExtent;

  @override
  bool shouldRebuild(covariant _QuranReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.statusBarHeight != statusBarHeight;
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
            right: 56,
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
