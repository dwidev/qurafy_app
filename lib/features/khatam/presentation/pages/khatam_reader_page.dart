import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/data/quran_data.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_verse_card.dart';
import '../../../../core/widgets/reader/qf_verse_list_view.dart';
import '../../../quran/domain/entities/verse.dart';
import '../../../quran/presentation/bloc/reader/reader_bloc.dart';
import '../../../quran/presentation/bloc/reader/reader_event.dart';
import '../../../quran/presentation/bloc/reader/reader_state.dart';
import '../../../read/presentation/widgets/finish_target_button.dart';
import '../../../read/presentation/widgets/ready_to_read_sheet.dart';
import '../../../read/presentation/widgets/schedule_boundary_lock.dart';
import '../../domain/entities/reading_position.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../bloc/today_schedule/today_schedule_bloc.dart';
import '../bloc/today_schedule/today_schedule_event.dart';
import '../bloc/today_schedule/today_schedule_state.dart';

class KhatamReaderPage extends StatefulWidget {
  final String surahName;
  final int chapterNumber;
  final String? scheduleId;
  final bool initialFocusMode;
  final int initialVerse;

  const KhatamReaderPage({
    super.key,
    required this.surahName,
    required this.chapterNumber,
    this.scheduleId,
    this.initialFocusMode = false,
    this.initialVerse = 1,
  });

  @override
  State<KhatamReaderPage> createState() => _KhatamReaderPageState();
}

class _KhatamReaderPageState extends State<KhatamReaderPage>
    with WidgetsBindingObserver {
  late bool _isFocusMode;
  bool _isSubmitting = false;
  bool _hasShownReadySheet = false;
  bool _isStarted = false;

  int _secondsElapsed = 0;
  Timer? _timer;
  bool _isAutoScrolling = false;

  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};

  late int _currentChapterNumber;
  int _currentVerseNumber = 1;
  int _currentPageNumber = 1;
  int _startChapterNumber = 1;
  int _startVerseNumber = 1;
  int _startPageNumber = 1;
  double _progressFraction = 0.0;

  int _extractSurahNumber(Verse verse) {
    final parts = verse.verseKey.split(':');
    if (parts.isNotEmpty) {
      final parsed = int.tryParse(parts.first);
      if (parsed != null && parsed > 0) return parsed;
    }
    return widget.chapterNumber > 0 ? widget.chapterNumber : 1;
  }

  @override
  void initState() {
    super.initState();
    _isFocusMode = widget.initialFocusMode;
    _currentChapterNumber = widget.chapterNumber > 0 ? widget.chapterNumber : 1;
    _startChapterNumber = _currentChapterNumber;
    _currentVerseNumber = widget.initialVerse > 0 ? widget.initialVerse : 1;
    _startVerseNumber = _currentVerseNumber;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToInitialVerse(List<Verse> verses) {
    if (verses.isEmpty) return;
    final firstVerseNum = verses.first.verseNumber;
    if (widget.initialVerse <= firstVerseNum) return;

    final targetIndex = verses.indexWhere(
      (v) => v.verseNumber >= widget.initialVerse,
    );
    if (targetIndex <= 0) return;

    void performScroll() {
      if (!mounted) return;
      _isAutoScrolling = true;

      final key = _verseKeys[widget.initialVerse];
      if (key?.currentContext != null) {
        Scrollable.ensureVisible(
          key!.currentContext!,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
          alignment: 0.0,
        ).then((_) {
          if (mounted) {
            final activeVerse = verses[targetIndex];
            final activeSurah = _extractSurahNumber(activeVerse);
            setState(() {
              _currentVerseNumber = activeVerse.verseNumber;
              _currentChapterNumber = activeSurah;
              _currentPageNumber = activeVerse.pageNumber;
              _isAutoScrolling = false;
            });
          }
        });
        return;
      }

      if (_scrollController.hasClients) {
        final estimatedOffset = targetIndex * 240.0;
        final maxExtent = _scrollController.position.maxScrollExtent;
        _scrollController
            .animateTo(
              estimatedOffset.clamp(0.0, maxExtent),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
            )
            .then((_) {
              if (mounted) {
                final activeVerse = verses[targetIndex];
                final activeSurah = _extractSurahNumber(activeVerse);
                setState(() {
                  _currentVerseNumber = activeVerse.verseNumber;
                  _currentChapterNumber = activeSurah;
                  _currentPageNumber = activeVerse.pageNumber;
                  _isAutoScrolling = false;
                });
              }
            });
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final key = _verseKeys[widget.initialVerse];
      if (key?.currentContext != null) {
        performScroll();
      } else {
        Future.delayed(const Duration(milliseconds: 200), performScroll);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveReadingSessionSilently();
    }
  }

  String _getSurahName(int chapterNumber) {
    if (chapterNumber > 0 && chapterNumber <= quranSurahs.length) {
      return quranSurahs[chapterNumber - 1].name;
    }
    return widget.surahName.isNotEmpty
        ? widget.surahName
        : 'Surah $chapterNumber';
  }

  void _saveReadingSessionSilently({bool force = false}) {
    final scheduleId = widget.scheduleId;
    if (scheduleId == null || scheduleId.isEmpty) {
      return;
    }
    final hasProgress =
        _currentVerseNumber != _startVerseNumber ||
        _currentChapterNumber != _startChapterNumber ||
        _progressFraction > 0.05;

    if (!force && _secondsElapsed < 15 && !hasProgress) return;

    final now = DateTime.now();
    final startedAt = now.subtract(Duration(seconds: _secondsElapsed));

    final startSurah = _startChapterNumber > 0
        ? _startChapterNumber
        : (_currentChapterNumber > 0 ? _currentChapterNumber : 1);
    final startVerse = _startVerseNumber > 0
        ? _startVerseNumber
        : (widget.initialVerse > 0 ? widget.initialVerse : 1);
    final startPage = _startPageNumber > 0 ? _startPageNumber : 1;

    final endSurah = _currentChapterNumber > 0
        ? _currentChapterNumber
        : startSurah;
    final endVerse = _currentVerseNumber > 0 ? _currentVerseNumber : startVerse;
    final endPage = _currentPageNumber > 0 ? _currentPageNumber : startPage;

    _startChapterNumber = endSurah;
    _startVerseNumber = endVerse;
    _startPageNumber = endPage;
    _secondsElapsed = 0;

    unawaited(
      getIt<KhatamRepository>()
          .createReadingSession(
            CreateReadingSessionParams(
              scheduleId: scheduleId,
              startPosition: ReadingPosition(
                page: startPage,
                surah: startSurah,
                verse: startVerse,
              ),
              endPosition: ReadingPosition(
                page: endPage,
                surah: endSurah,
                verse: endVerse,
              ),
              startedAt: startedAt,
              endedAt: now,
              durationSeconds: _secondsElapsed,
            ),
          )
          .then((_) => null, onError: (_) => null),
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _isStarted) {
        setState(() {
          _secondsElapsed++;
        });
      }
    });
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<bool?> _showSaveSessionDialog(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final hasProgress =
        _currentVerseNumber != _startVerseNumber ||
        _currentChapterNumber != _startChapterNumber ||
        _progressFraction > 0.05;
    final isEligibleToSave = _secondsElapsed >= 15 || hasProgress;
    final currentSurahName = _getSurahName(_currentChapterNumber);

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.edgeSoft, width: 1),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isEligibleToSave ? colors.accentSoft : colors.edgeSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isEligibleToSave
                    ? LucideIcons.bookmarkCheck
                    : LucideIcons.logOut,
                size: 18,
                color: isEligibleToSave ? colors.accent : colors.muted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isEligibleToSave
                    ? 'Simpan Sesi Membaca?'
                    : 'Keluar Tanpa Menyimpan?',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEligibleToSave
                  ? 'Progres ayat dan waktu baca akan disimpan ke riwayat sesi target khatam Anda.'
                  : 'Sesi membaca belum mencapai 15 detik dan belum ada progres ayat yang dibaca. Riwayat sesi tidak akan disimpan.',
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (isEligibleToSave) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.edgeSoft, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WAKTU BACA',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _secondsElapsed > 0
                                ? _formatTimer(_secondsElapsed)
                                : '< 15 dtk',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 28, color: colors.edgeSoft),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AYAT TERAKHIR',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$currentSurahName : $_currentVerseNumber',
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.ink,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.muted,
                    side: BorderSide(color: colors.edge, width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text(
                    'Lanjut Baca',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEligibleToSave
                        ? colors.ink
                        : colors.surface,
                    foregroundColor: isEligibleToSave
                        ? colors.paper
                        : colors.ink,
                    side: isEligibleToSave
                        ? null
                        : BorderSide(color: colors.edgeSoft),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: Text(
                    isEligibleToSave ? 'Simpan & Keluar' : 'Keluar',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _onFinishTargetPressed(BuildContext blocContext, List<Verse> verses) {
    final scheduleId = widget.scheduleId;
    if (scheduleId == null || scheduleId.isEmpty) {
      context.pop();
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final lastVerse = verses.isNotEmpty ? verses.last : null;
    final endPage =
        lastVerse?.pageNumber ??
        (_currentPageNumber > 0 ? _currentPageNumber : 1);
    final endSurah = lastVerse != null
        ? _extractSurahNumber(lastVerse)
        : (_currentChapterNumber > 0 ? _currentChapterNumber : 1);
    final endVerse =
        lastVerse?.verseNumber ??
        (_currentVerseNumber > 0 ? _currentVerseNumber : 1);

    blocContext.read<TodayScheduleBloc>().add(
      CompleteTodayScheduleEvent(
        CompleteScheduleParams(
          scheduleId: scheduleId,
          endPosition: ReadingPosition(
            page: endPage,
            surah: endSurah,
            verse: endVerse,
          ),
          endedAt: DateTime.now().toUtc().toIso8601String(),
          durationSeconds: _secondsElapsed > 0 ? _secondsElapsed : 900,
        ),
      ),
    );
  }

  void _checkAndShowReadySheet(BuildContext context, ReaderState state) {
    if (state is ReaderLoaded &&
        !_hasShownReadySheet &&
        state.verses.isNotEmpty) {
      _hasShownReadySheet = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          isDismissible: false,
          enableDrag: false,
          builder: (_) {
            final first = state.verses.first;
            final last = state.verses.last;
            final isResume = widget.initialVerse > first.verseNumber;
            final targetIndex = state.verses.indexWhere(
              (v) => v.verseNumber >= widget.initialVerse,
            );
            final validIndex = targetIndex >= 0 ? targetIndex : 0;
            final remainingCount = state.verses.length - validIndex;

            return ReadyToReadSheet(
              title: state.title,
              totalVerses: state.verses.length,
              isKhatamMode: true,
              isResume: isResume,
              startVerse: widget.initialVerse,
              endVerse: last.verseNumber,
              remainingVerses: remainingCount,
              onStart: () {
                final targetIndex = state.verses.indexWhere(
                  (v) => v.verseNumber >= widget.initialVerse,
                );
                final validIndex = targetIndex >= 0 ? targetIndex : 0;
                final activeVerse = state.verses[validIndex];
                final activeSurah = _extractSurahNumber(activeVerse);

                setState(() {
                  _isStarted = true;
                  _startChapterNumber = activeSurah;
                  _startVerseNumber = activeVerse.verseNumber;
                  _startPageNumber = activeVerse.pageNumber;
                  _currentChapterNumber = activeSurah;
                  _currentVerseNumber = activeVerse.verseNumber;
                  _currentPageNumber = activeVerse.pageNumber;
                  _progressFraction = ((validIndex + 1) / state.verses.length)
                      .clamp(0.0, 1.0);
                });
                _startTimer();
                _scrollToInitialVerse(state.verses);
              },
            );
          },
        );
      });
    }
  }

  void _updateActiveVerseOnScroll(List<Verse> verses) {
    if (!_isStarted || verses.isEmpty || _isAutoScrolling) return;

    final statusBarHeight = MediaQuery.paddingOf(context).top;
    final headerHeight = statusBarHeight + kToolbarHeight + 8;

    int? visibleIndex;
    for (int i = verses.length - 1; i >= 0; i--) {
      final verse = verses[i];
      final key = _verseKeys[verse.verseNumber];
      final renderBox = key?.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox != null && renderBox.hasSize) {
        final position = renderBox.localToGlobal(Offset.zero);
        if (position.dy <= headerHeight + 20) {
          visibleIndex = i;
          break;
        }
      }
    }

    if (visibleIndex != null) {
      final activeVerse = verses[visibleIndex];
      final activeSurah = _extractSurahNumber(activeVerse);
      final calculatedProgress = ((visibleIndex + 1) / verses.length).clamp(
        0.0,
        1.0,
      );

      final isDifferentVerse =
          activeVerse.verseNumber != _currentVerseNumber ||
          activeSurah != _currentChapterNumber;
      final shouldUpdateProgress = calculatedProgress > _progressFraction;

      if (isDifferentVerse || shouldUpdateProgress) {
        setState(() {
          _currentVerseNumber = activeVerse.verseNumber;
          _currentChapterNumber = activeSurah;
          _currentPageNumber = activeVerse.pageNumber;
          if (shouldUpdateProgress) {
            _progressFraction = calculatedProgress;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final bloc = getIt<ReaderBloc>();
            if (widget.scheduleId != null && widget.scheduleId!.isNotEmpty) {
              bloc.add(
                LoadScheduleReaderEvent(
                  scheduleId: widget.scheduleId!,
                  title: widget.surahName,
                ),
              );
            } else {
              bloc.add(
                LoadSurahReaderEvent(
                  chapterNumber: widget.chapterNumber,
                  surahName: widget.surahName,
                ),
              );
            }
            return bloc;
          },
        ),
        BlocProvider(create: (_) => getIt<TodayScheduleBloc>()),
        BlocProvider(
          create: (_) => getIt<SettingsBloc>()..add(const LoadSettingsEvent()),
        ),
      ],
      child: Builder(builder: (blocContext) => _buildView(blocContext)),
    );
  }

  Widget _buildView(BuildContext blocContext) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return MultiBlocListener(
      listeners: [
        BlocListener<TodayScheduleBloc, TodayScheduleState>(
          listener: (context, state) {
            if (state is TodayScheduleLoading) {
              if (_isSubmitting) {
                QfLoadingDialog.show(context);
              }
            } else if (state is TodayScheduleCompleteSuccess) {
              if (_isSubmitting) {
                _isSubmitting = false;
                QfLoadingDialog.hide(context);
                context.pop();
              }
            } else if (state is TodayScheduleError) {
              if (_isSubmitting) {
                _isSubmitting = false;
                QfLoadingDialog.hide(context);
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(state.message)));
              }
            }
          },
        ),
        BlocListener<ReaderBloc, ReaderState>(
          listener: (context, state) {
            _checkAndShowReadySheet(context, state);
          },
        ),
      ],
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          final navigator = Navigator.of(context);
          final confirm = await _showSaveSessionDialog(context);
          if (confirm == true) {
            _saveReadingSessionSilently(force: true);
            navigator.pop();
          }
        },
        child: Scaffold(
          backgroundColor: colors.paper,
          body: SafeArea(
            top: false,
            child: _isFocusMode
                ? Column(
                    children: [
                      Container(
                        color: colors.accent,
                        padding: EdgeInsets.only(
                          top: statusBarHeight + 6,
                          bottom: 8,
                        ),
                        width: double.infinity,
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.lock,
                                color: colors.onAccent,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'FOCUS MODE ACTIVE',
                                style: typography.caption.copyWith(
                                  color: colors.onAccent,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(child: _buildReaderContent(blocContext)),
                    ],
                  )
                : _buildReaderContent(blocContext),
          ),
        ),
      ),
    );
  }

  Widget _buildReaderContent(BuildContext blocContext) {
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return BlocBuilder<ReaderBloc, ReaderState>(
      builder: (context, state) {
        final title = (state is ReaderLoaded) ? state.title : widget.surahName;
        final verses = (state is ReaderLoaded) ? state.verses : <Verse>[];
        final nextVerse = (state is ReaderLoaded) ? state.nextVerse : null;
        final totalCount = verses.isNotEmpty ? verses.length : 30;
        final currentVerse = _currentVerseNumber;
        final progressFraction = _progressFraction.clamp(0.0, 1.0);
        final isLoading = state is ReaderLoading;
        final errorMessage = (state is ReaderError) ? state.message : null;

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (verses.isNotEmpty && _isStarted) {
              _updateActiveVerseOnScroll(verses);
            }
            return false;
          },
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: KhatamReaderHeaderDelegate(
                  surahName: title,
                  isFocusMode: _isFocusMode,
                  statusBarHeight: _isFocusMode ? 0 : statusBarHeight,
                  timerText: _formatTimer(_secondsElapsed),
                  currentVerseNumber: currentVerse,
                  totalVersesCount: totalCount,
                  progressFraction: progressFraction,
                  onBackPressed: () async {
                    final navigator = Navigator.of(context);
                    final confirm = await _showSaveSessionDialog(context);
                    if (confirm == true) {
                      _saveReadingSessionSilently(force: true);
                      navigator.pop();
                    }
                  },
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
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                    verseKeys: _verseKeys,
                    arabicFontFamily: fontFamily,
                    arabicFontSize: fontSize,
                    onRetry: () {
                      if (widget.scheduleId != null) {
                        context.read<ReaderBloc>().add(
                          LoadScheduleReaderEvent(
                            scheduleId: widget.scheduleId!,
                            title: widget.surahName,
                          ),
                        );
                      } else {
                        context.read<ReaderBloc>().add(
                          LoadSurahReaderEvent(
                            chapterNumber: widget.chapterNumber,
                            surahName: widget.surahName,
                          ),
                        );
                      }
                    },
                    footerWidgets: [
                      if (nextVerse != null) ...[
                        const SizedBox(height: QurafySpacing.space4),
                        ScheduleBoundaryLock(
                          isLocked: true,
                          child: QfVerseCard(
                            verseNumber: '${nextVerse.verse}',
                            arabicText: nextVerse.textUthmani,
                            translation: nextVerse.translation ?? '',
                            isInteractive: false,
                            showBottomBorder: false,
                          ),
                        ),
                      ],
                      const SizedBox(height: QurafySpacing.space4),
                      FinishTargetButton(
                        isLoading: _isSubmitting,
                        onPressed: () =>
                            _onFinishTargetPressed(blocContext, verses),
                      ),
                      const SizedBox(height: QurafySpacing.space6),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class KhatamReaderHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String surahName;
  final bool isFocusMode;
  final double statusBarHeight;
  final String timerText;
  final int currentVerseNumber;
  final int totalVersesCount;
  final double progressFraction;
  final VoidCallback onBackPressed;

  KhatamReaderHeaderDelegate({
    required this.surahName,
    required this.isFocusMode,
    required this.statusBarHeight,
    required this.timerText,
    required this.currentVerseNumber,
    required this.totalVersesCount,
    required this.progressFraction,
    required this.onBackPressed,
  });

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => minExtent + 110.0;

  @override
  bool shouldRebuild(covariant KhatamReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.isFocusMode != isFocusMode ||
        oldDelegate.statusBarHeight != statusBarHeight ||
        oldDelegate.timerText != timerText ||
        oldDelegate.currentVerseNumber != currentVerseNumber ||
        oldDelegate.totalVersesCount != totalVersesCount ||
        oldDelegate.progressFraction != progressFraction;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    final t = maxExtent > minExtent
        ? ((shrinkOffset) / (maxExtent - minExtent)).clamp(0.0, 1.0)
        : 0.0;

    final pctCompleted = (progressFraction * 100).toInt();

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: Stack(
        children: [
          // Back Button
          Positioned(
            top: statusBarHeight + 4,
            left: 4,
            child: IconButton(
              icon: Icon(LucideIcons.chevronLeft, color: colors.ink, size: 24),
              onPressed: onBackPressed,
            ),
          ),

          // Action Buttons (Settings)
          Positioned(
            top: statusBarHeight + 4,
            right: 4,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(LucideIcons.settings, color: colors.ink, size: 20),
                  onPressed: () {},
                ),
              ],
            ),
          ),

          // Center header label: "MODE KHATAM · TARGET BACAAN" (Expanded only)
          Positioned(
            top: statusBarHeight + 18,
            left: 56,
            right: 56,
            child: Center(
              child: Opacity(
                opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
                child: Text(
                  'MODE KHATAM · TARGET BACAAN',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),

          // Collapsing / Sliding Target Title
          Positioned(
            left: _lerp(72, 56, t),
            top: _lerp(minExtent + 20, statusBarHeight + 16, t),
            child: Text(
              surahName,
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
                fontSize: _lerp(16, 14, t),
              ),
            ),
          ),

          // Left Target Icon & "TARGET HARI INI" Label (Expanded only)
          Positioned(
            left: 16,
            top: minExtent + 12,
            child: Opacity(
              opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(LucideIcons.target, color: colors.accent, size: 20),
              ),
            ),
          ),
          Positioned(
            left: 72,
            top: minExtent + 6,
            child: Opacity(
              opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
              child: Text(
                'TARGET HARI INI',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),

          // Timer Pill: sliding from right of card to before settings button
          Positioned(
            right: _lerp(16, 48, t),
            top: _lerp(minExtent + 12, statusBarHeight + 12, t),
            child: Transform.scale(
              scale: _lerp(1.0, 0.85, t),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timerText,
                      style: typography.caption.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Progress Bar: transitions smoothly with TweenAnimationBuilder
          Positioned(
            left: _lerp(16, 0, t),
            right: _lerp(16, 0, t),
            top: _lerp(minExtent + 64, minExtent - _lerp(6, 3, t), t),
            child: Container(
              height: _lerp(6, 3, t),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  t > 0.8 ? 0 : QurafySpacing.radiusPill,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: progressFraction),
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                builder: (context, animatedValue, _) {
                  return LinearProgressIndicator(
                    value: animatedValue,
                    backgroundColor: colors.edgeSoft,
                    color: colors.accent,
                    minHeight: _lerp(6, 3, t),
                  );
                },
              ),
            ),
          ),

          // Progress Labels below Progress Bar (Expanded only)
          Positioned(
            left: 16,
            right: 16,
            top: minExtent + 80,
            child: Opacity(
              opacity: (1.0 - t * 3.0).clamp(0.0, 1.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Ayat $currentVerseNumber dari $totalVersesCount',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    '$pctCompleted% selesai',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
