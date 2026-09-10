import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/core/widgets/qf_verse_card.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_bloc.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';

import '../widgets/finish_target_button.dart';
import '../widgets/schedule_boundary_lock.dart';

class ReaderPage extends StatelessWidget {
  final String surahName;
  final int chapterNumber;
  final String? scheduleId;
  final bool isKhatamMode;
  final bool initialFocusMode;

  const ReaderPage({
    super.key,
    this.surahName = 'Al-Baqarah',
    this.chapterNumber = 2,
    this.scheduleId,
    this.isKhatamMode = false,
    this.initialFocusMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final bloc = getIt<ReaderBloc>();
        if (isKhatamMode && scheduleId != null) {
          bloc.add(
            LoadScheduleReaderEvent(scheduleId: scheduleId!, title: surahName),
          );
        } else {
          bloc.add(
            LoadSurahReaderEvent(
              chapterNumber: chapterNumber,
              surahName: surahName,
            ),
          );
        }
        if (initialFocusMode) {
          bloc.add(const ToggleReaderFocusModeEvent(true));
        }
        return bloc;
      },
      child: _ReaderPageView(
        surahName: surahName,
        chapterNumber: chapterNumber,
        isKhatamMode: isKhatamMode,
        initialFocusMode: initialFocusMode,
      ),
    );
  }
}

class _ReaderPageView extends StatefulWidget {
  final String surahName;
  final int chapterNumber;
  final bool isKhatamMode;
  final bool initialFocusMode;

  const _ReaderPageView({
    required this.surahName,
    required this.chapterNumber,
    required this.isKhatamMode,
    required this.initialFocusMode,
  });

  @override
  State<_ReaderPageView> createState() => _ReaderPageViewState();
}

class _ReaderPageViewState extends State<_ReaderPageView> {
  Future<bool?> _showExitConfirmDialog(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          'Matikan Focus Mode?',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Keluar sekarang akan menonaktifkan mode fokus dan menghentikan timer.',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Batal',
              style: typography.body.copyWith(color: colors.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Keluar & Matikan',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return BlocBuilder<ReaderBloc, ReaderState>(
      builder: (context, state) {
        final isFocusMode = (state is ReaderLoaded)
            ? state.isFocusMode
            : widget.initialFocusMode;

        if (state is ReaderLoading) {
          return Scaffold(
            backgroundColor: colors.paper,
            appBar: AppBar(
              title: Text(widget.surahName, style: typography.heading),
            ),
            body: const QfShimmer(
              child: SingleChildScrollView(
                physics: NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
                child: Column(
                  children: [
                    QfVerseCardSkeleton(),
                    QfVerseCardSkeleton(),
                    QfVerseCardSkeleton(),
                  ],
                ),
              ),
            ),
          );
        }

        if (state is ReaderError) {
          return Scaffold(
            backgroundColor: colors.paper,
            appBar: AppBar(
              title: Text(widget.surahName, style: typography.heading),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    state.message,
                    style: typography.body.copyWith(color: colors.muted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  TextButton.icon(
                    onPressed: () {
                      context.read<ReaderBloc>().add(
                        LoadSurahReaderEvent(
                          chapterNumber: widget.chapterNumber,
                          surahName: widget.surahName,
                        ),
                      );
                    },
                    icon: Icon(
                      LucideIcons.refreshCw,
                      size: 16,
                      color: colors.accent,
                    ),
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

        final verses = (state is ReaderLoaded) ? state.verses : [];
        final title = (state is ReaderLoaded) ? state.title : widget.surahName;

        return PopScope(
          canPop: !isFocusMode,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            final confirm = await _showExitConfirmDialog(context);
            if (confirm == true && context.mounted) {
              context.pop();
            }
          },
          child: Scaffold(
            backgroundColor: colors.paper,
            body: CustomScrollView(
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: ReaderHeaderDelegate(
                    surahName: title,
                    isKhatamMode: widget.isKhatamMode,
                    isFocusMode: isFocusMode,
                    statusBarHeight: isFocusMode ? 0 : statusBarHeight,
                    onBackPressed: () async {
                      if (isFocusMode) {
                        final confirm = await _showExitConfirmDialog(context);
                        if (confirm == true && context.mounted) {
                          context.pop();
                        }
                      } else {
                        context.pop();
                      }
                    },
                  ),
                ),
                SliverPadding(
                  padding: QurafySpacing.horizontal4,
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index < verses.length) {
                          final verse = verses[index];
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: QurafySpacing.space3,
                            ),
                            child: QfVerseCard(
                              verseNumber: '${verse.verseNumber}',
                              arabicText: verse.textUthmani,
                              translation: verse.translation,
                            ),
                          );
                        }

                        // Bottom actions for Khatam Mode
                        if (widget.isKhatamMode) {
                          return const Column(
                            children: [
                              SizedBox(height: QurafySpacing.space4),
                              ScheduleBoundaryLock(
                                isLocked: true,
                                child: SizedBox(height: 80),
                              ),
                              SizedBox(height: QurafySpacing.space6),
                              FinishTargetButton(),
                              SizedBox(height: QurafySpacing.space8),
                            ],
                          );
                        }

                        return const SizedBox(height: QurafySpacing.space8);
                      },
                      childCount: verses.length + (widget.isKhatamMode ? 1 : 0),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ReaderHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String surahName;
  final bool isKhatamMode;
  final bool isFocusMode;
  final double statusBarHeight;
  final VoidCallback onBackPressed;

  ReaderHeaderDelegate({
    required this.surahName,
    required this.isKhatamMode,
    required this.isFocusMode,
    required this.statusBarHeight,
    required this.onBackPressed,
  });

  @override
  double get minExtent => isFocusMode ? 60.0 : statusBarHeight + 60.0;

  @override
  double get maxExtent =>
      isKhatamMode && !isFocusMode ? minExtent + 110.0 : minExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;
    final t = maxExtent == minExtent
        ? 0.0
        : (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent || t > 0.8
                ? colors.edgeSoft
                : Colors.transparent,
            width: 1,
          ),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Standard Top Bar
          Positioned(
            left: 8,
            top: statusBarHeight + 8,
            child: IconButton(
              icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
              onPressed: onBackPressed,
            ),
          ),

          // Surah Title in Top Bar
          Positioned(
            left: 56,
            right: 56,
            top: statusBarHeight + 16,
            child: Text(
              surahName,
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant ReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.isKhatamMode != isKhatamMode ||
        oldDelegate.isFocusMode != isFocusMode ||
        oldDelegate.statusBarHeight != statusBarHeight;
  }
}
