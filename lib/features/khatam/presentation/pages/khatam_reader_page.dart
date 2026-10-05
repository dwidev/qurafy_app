import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_bloc.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_event.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_state.dart';
import 'package:qurafy_app/features/saved_verses/presentation/widgets/add_bookmark_note_sheet.dart';

import '../../../../core/router/app_router.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/complete_schedule_result.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_verse_card.dart';
import '../../../../core/widgets/reader/qf_surah_bismillah_header.dart';
import '../../../../core/widgets/reader/qf_verse_list_view.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_event.dart';
import '../../../quran/domain/entities/verse.dart';
import '../../../quran/domain/utils/surah_bismillah_helper.dart';
import '../../../quran/presentation/bloc/reader/reader_bloc.dart';
import '../../../quran/presentation/bloc/reader/reader_event.dart';
import '../../../quran/presentation/bloc/reader/reader_state.dart';
import '../../../read/presentation/widgets/finish_target_button.dart';
import '../../../read/presentation/widgets/ready_to_read_sheet.dart';
import '../../../read/presentation/widgets/schedule_boundary_lock.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../../domain/entities/reading_position.dart';
import '../../domain/usecases/complete_schedule_use_case.dart';
import '../bloc/today_schedule/today_schedule_bloc.dart';
import '../bloc/today_schedule/today_schedule_event.dart';
import '../bloc/today_schedule/today_schedule_state.dart';
import '../widgets/feel_after_read_overlay.dart';
import '../widgets/save_session_dialog.dart';
import 'khatam_reader_header_delegate.dart';
import 'khatam_reader_scroll_tracker.dart';
import 'reading_session_controller.dart';

class KhatamReaderPage extends StatefulWidget {
  final String title;
  final String scheduleId;
  final ReadingPosition startPosition;
  final ReadingPosition? endPosition;
  final int initialSessionCount;
  final bool initialFocusMode;

  /// Judul plan, dipakai layar khatam selesai kalau sesi ini yang menuntaskannya.
  final String? planTitle;

  const KhatamReaderPage({
    super.key,
    required this.title,
    required this.scheduleId,
    this.initialSessionCount = 0,
    this.startPosition = const ReadingPosition(page: 1, surah: 1, verse: 1),
    this.endPosition,
    this.initialFocusMode = false,
    this.planTitle,
  });

  @override
  State<KhatamReaderPage> createState() => _KhatamReaderPageState();
}

class _KhatamReaderPageState extends State<KhatamReaderPage>
    with WidgetsBindingObserver {
  late bool _isFocusMode;
  bool _isSubmitting = false;
  String? _selectedFeelingEmoji;
  bool _hasShownReadySheet = false;

  late final TodayScheduleBloc _todayScheduleBloc;
  late final ReadingSessionController _session;
  late final VerseScrollOptions _scrollOptions;
  late final VerseScrollTracker _scrollTracker;
  late final FocusLockBloc _focusLockBloc;

  /// Shield dipasang hanya untuk sesi fokus. Flag ini mencegah perintah lepas
  /// dikirim untuk sesi biasa yang tidak pernah mengunci aplikasi apa pun.
  bool _focusLockApplied = false;

  final AutoScrollController _scrollController = AutoScrollController();
  final Map<String, GlobalKey> _verseKeys = {};

  @override
  void initState() {
    super.initState();
    _todayScheduleBloc = getIt<TodayScheduleBloc>();
    _focusLockBloc = context.read<FocusLockBloc>();
    _isFocusMode = widget.initialFocusMode;

    _session = ReadingSessionController(
      todayScheduleBloc: _todayScheduleBloc,
      scheduleId: widget.scheduleId,
      initialSessionCount: widget.initialSessionCount,
      startPosition: widget.startPosition,
    )..addListener(_onSessionChanged);

    _scrollOptions = VerseScrollOptions(verseKeys: _verseKeys);
    _scrollTracker = VerseScrollTracker(options: _scrollOptions);

    WidgetsBinding.instance.addObserver(this);
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // Sesi digital berakhir saat halaman ini dibuang, lewat tombol kembali
    // maupun setelah target selesai. Karena itu pelepasan shield cukup di sini,
    // dan tidak perlu diduplikasi di tiap jalur keluar.
    _releaseFocusLock();
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    _todayScheduleBloc.close();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _session.saveSilently();
    } else if (state == AppLifecycleState.resumed) {
      // Shield bertahan melewati force-quit dan reboot, jadi statusnya
      // disamakan lagi dengan sesi yang sedang jalan.
      _focusLockBloc.add(
        FocusLockReconcileRequested(hasActiveSession: _focusLockApplied),
      );
    }
  }

  void _onScrollNotification(List<Verse> verses) {
    if (verses.isEmpty || !_session.isStarted) return;

    final statusBarHeight = MediaQuery.paddingOf(context).top;
    final headerHeight = statusBarHeight + kToolbarHeight + 8;

    final result = _scrollTracker.evaluate(
      context: context,
      verses: verses,
      currentPosition: _session.currentPosition,
      progressFraction: _session.progressFraction,
      headerHeight: headerHeight,
    );

    if (result != null) {
      _session.updatePosition(result.position, result.progress);
    }
  }

  // ---------------------------------------------------------------------
  // Auto-scroll to the initial / resume position
  // ---------------------------------------------------------------------

  void _scrollToInitialVerse(List<Verse> verses, int targetIndex) {
    if (verses.isEmpty || targetIndex <= 0) return;

    void performScroll() {
      if (!mounted) return;
      _scrollOptions.isAutoScrolling = true;

      void finishAutoScroll() {
        if (!mounted) return;
        final activeVerse = verses[targetIndex];
        _session.updatePosition(
          activeVerse.toReadingPosition(),
          _session.progressFraction,
        );
        _scrollOptions.isAutoScrolling = false;
        _scrollTracker.reset();
      }

      _scrollController
          .scrollToIndex(
            targetIndex,
            preferPosition: AutoScrollPosition.begin,
            duration: const Duration(milliseconds: 400),
          )
          .then((_) => finishAutoScroll())
          .catchError((_) => finishAutoScroll());
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      performScroll();
    });
  }

  void _checkAndShowReadySheet(BuildContext context, ReaderState state) {
    final valid =
        state is ReaderLoaded &&
        !_hasShownReadySheet &&
        state.verses.isNotEmpty;

    if (valid) {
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
            final last = state.verses.last;
            final targetIndex = findInitialVerseIndex(
              state.verses,
              widget.startPosition,
            );
            final isResume = targetIndex > 0;
            final validIndex = targetIndex >= 0 ? targetIndex : 0;
            final remainingCount = state.verses.length - validIndex;

            return ReadyToReadSheet(
              title: state.title,
              totalVerses: state.verses.length,
              isKhatamMode: true,
              isResume: isResume,
              startVerse: widget.startPosition.verse ?? 1,
              endVerse: last.verseNumber,
              remainingVerses: remainingCount,
              onStart: () => _onReadyToStart(state.verses, validIndex),
            );
          },
        );
      });
    }
  }

  /// Finds the index in [verses] that best matches [startPosition].
  ///
  /// Falls through several strategies in order of precision:
  /// 1. exact surah + verse match
  /// 2. same surah, first verse >= target verse
  /// 3. first verse of the next surah >= target surah
  /// 4. first verse overall >= target verse
  /// 5. index 0
  int findInitialVerseIndex(List<Verse> verses, ReadingPosition startPosition) {
    if (verses.isEmpty) return 0;

    final targetSurah = startPosition.surah ?? 1;
    final targetVerse = startPosition.verse ?? 1;

    if (targetSurah > 0 && targetVerse > 0) {
      final exactIndex = verses.indexWhere((v) {
        return v.surahNumber == targetSurah && v.verseNumber == targetVerse;
      });
      if (exactIndex != -1) return exactIndex;

      final surahVerseIndex = verses.indexWhere((v) {
        return v.surahNumber == targetSurah && v.verseNumber >= targetVerse;
      });
      if (surahVerseIndex != -1) return surahVerseIndex;

      final surahIndex = verses.indexWhere((v) {
        return v.surahNumber >= targetSurah;
      });
      if (surahIndex != -1) return surahIndex;
    }

    final verseIndex = verses.indexWhere((v) => v.verseNumber >= targetVerse);
    if (verseIndex != -1) return verseIndex;

    return 0;
  }

  void _onReadyToStart(List<Verse> verses, int validIndex) {
    final activeVerse = verses[validIndex];
    final initialPosition = activeVerse.toReadingPosition();
    final initialProgress = ((validIndex + 1) / verses.length).clamp(0.0, 1.0);

    _session.start(initialPosition, initialProgress);
    _scrollOptions.isStarted = true;
    _scrollTracker.reset();
    _scrollToInitialVerse(verses, validIndex);
    _applyFocusLock();
  }

  /// Memasang shield hanya kalau sesi ini sesi fokus. Sesi biasa tidak boleh
  /// mengunci aplikasi lain.
  void _applyFocusLock() {
    if (!_isFocusMode || _focusLockApplied) return;
    _focusLockApplied = true;
    _focusLockBloc.add(const FocusLockApplyRequested());
  }

  void _releaseFocusLock() {
    if (!_focusLockApplied) return;
    _focusLockApplied = false;
    _focusLockBloc.add(const FocusLockReleaseRequested());
  }

  // ---------------------------------------------------------------------
  // Finish target / back navigation
  // ---------------------------------------------------------------------

  Future<void> _onFinishTargetPressed(
    BuildContext blocContext,
    List<Verse> verses,
  ) async {
    final scheduleId = widget.scheduleId;
    final lastVerse = verses.isNotEmpty ? verses.last : null;
    final endPos = lastVerse != null
        ? lastVerse.toReadingPosition()
        : (widget.endPosition ?? _session.currentPosition);

    final durationText = _session.secondsElapsed > 0
        ? _session.formattedTimer
        : '< 1 mnt';
    final startSurah = widget.startPosition.surahName ?? 'Al-Qur\'an';
    final startV = widget.startPosition.verse ?? 1;
    final endSurah = endPos.surahName ?? startSurah;
    final endV = endPos.verse ?? (verses.isNotEmpty ? verses.length : 1);
    final surahRangeText = startSurah == endSurah
        ? '$startSurah : $startV - $endV'
        : '$startSurah:$startV - $endSurah:$endV';
    final targetText = '${verses.length} Ayat Tilawah';

    await FeelAfterReadOverlay.show(
      context,
      durationText: durationText,
      targetText: targetText,
      surahRangeText: surahRangeText,
      onComplete: (result) {
        _selectedFeelingEmoji = result.feeling.emoji;
        setState(() {
          _isSubmitting = true;
        });
        QfLoadingDialog.show(context);

        blocContext.read<TodayScheduleBloc>().add(
          CompleteTodayScheduleEvent(
            CompleteScheduleWithReflectionParams(
              scheduleId: scheduleId,
              endPosition: endPos,
              durationSeconds: _session.secondsElapsed > 0
                  ? _session.secondsElapsed
                  : 900,
              feelingEmoji: result.feeling.emoji,
              feelingLabel: result.feeling.label,
              plainReflectionText: result.reflectionText,
            ),
          ),
        );
      },
    );
  }

  Future<void> _onBack() async {
    final navigator = Navigator.of(context);
    if (!_session.isEligibleToSave) {
      navigator.pop();
      return;
    }

    final currentSurahName = _session.currentPosition.surahName ?? "";

    final confirmed = await SaveSessionDialog.show(
      context,
      session: _session,
      currentSurahName: currentSurahName,
    );

    if (confirmed) {
      if (_session.isEligibleToSave) _session.saveSilently(force: true);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final bloc = getIt<ReaderBloc>();
            bloc.add(
              LoadScheduleReaderEvent(
                scheduleId: widget.scheduleId,
                title: widget.title,
              ),
            );
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) => getIt<SavedVersesBloc>()
            ..add(LoadSurahSavedStatusEvent(widget.startPosition.surah ?? 1)),
        ),
        BlocProvider.value(value: _todayScheduleBloc),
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
                if (mounted) {
                  _finishSession(context, state.result);
                }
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
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _onBack();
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
                                  fontSize: 10.0,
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

  /// Menutup sesi: hasil yang menuntaskan plan dibawa ke layar khatam selesai,
  /// sesi biasa kembali ke halaman sebelumnya seperti dulu.
  ///
  /// Yang ditukar, bukan yang ditumpuk: sesi baca yang sudah tuntas tidak
  /// meninggalkan apa pun untuk dikembalikan, dan menumpuknya membuat tombol
  /// kembali di layar selesai menuju layar yang sudah selesai.
  void _finishSession(BuildContext context, CompleteScheduleResult result) {
    if (!result.isPlanCompleted) {
      context.pop(_selectedFeelingEmoji);
      return;
    }

    AppRouter.openKhatamCompletion(
      context: context,
      daysDone: result.progress.exactDaysDone,
      totalDays: result.progress.totalDays,
      percentCompleted: result.progress.percentCompleted,
      streakDays: result.progress.streak,
      planTitle: widget.planTitle,
      replace: true,
    );
  }

  Widget _buildReaderContent(BuildContext blocContext) {
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return BlocBuilder<ReaderBloc, ReaderState>(
      builder: (context, state) {
        final title = (state is ReaderLoaded) ? state.title : widget.title;
        final verses = (state is ReaderLoaded) ? state.verses : <Verse>[];
        final nextVerse = (state is ReaderLoaded) ? state.nextVerse : null;
        final totalCount = verses.isNotEmpty ? verses.length : 30;
        final currentVerse = _session.currentPosition.verse ?? 1;
        final progressFraction = _session.progressFraction.clamp(0.0, 1.0);
        final isLoading = state is ReaderLoading;
        final errorMessage = (state is ReaderError) ? state.message : null;

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            _onScrollNotification(verses);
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
                  statusBarHeight: _isFocusMode ? 8 : statusBarHeight,
                  timerText: _session.formattedTimer,
                  currentVerseNumber: currentVerse,
                  totalVersesCount: totalCount,
                  progressFraction: progressFraction,
                  onBackPressed: _onBack,
                  onSettingsPressed: () {
                    context.push(AppRouter.readerPreferencesPath);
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

                  return BlocBuilder<SavedVersesBloc, SavedVersesState>(
                    builder: (context, savedState) {
                      return QfVerseListView(
                        verses: verses,
                        isLoading: isLoading,
                        errorMessage: errorMessage,
                        verseKeyMap: _verseKeys,
                        arabicFontFamily: fontFamily,
                        arabicFontSize: fontSize,
                        autoScrollController: _scrollController,
                        showSurahBismillahHeader: true,
                        favoriteVerseNumbers: savedState.currentSurahFavorites,
                        bookmarkedVerseNumbers:
                            savedState.currentSurahBookmarks,
                        onFavoriteVerse: (v) {
                          final surahNum = v.surahNumber > 0
                              ? v.surahNumber
                              : (widget.startPosition.surah ?? 1);
                          blocContext.read<SavedVersesBloc>().add(
                            ToggleFavoriteVerseEvent(
                              surahNumber: surahNum,
                              verseNumber: v.verseNumber,
                            ),
                          );
                        },
                        onBookmarkVerse: (v) {
                          final surahNum = v.surahNumber > 0
                              ? v.surahNumber
                              : (widget.startPosition.surah ?? 1);
                          final isBookmarked = savedState.currentSurahBookmarks
                              .contains(v.verseNumber);
                          if (isBookmarked) {
                            blocContext.read<SavedVersesBloc>().add(
                              RemoveBookmarkVerseEvent(
                                surahNumber: surahNum,
                                verseNumber: v.verseNumber,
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
                              surahName: widget.title,
                              verseNumber: v.verseNumber,
                              onSave: (note) {
                                blocContext.read<SavedVersesBloc>().add(
                                  CreateBookmarkVerseEvent(
                                    surahNumber: surahNum,
                                    verseNumber: v.verseNumber,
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
                        },
                        onRetry: () {
                          context.read<ReaderBloc>().add(
                            LoadScheduleReaderEvent(
                              scheduleId: widget.scheduleId,
                              title: widget.title,
                            ),
                          );
                        },
                        footerWidgets: [
                          if (nextVerse != null) ...[
                            const SizedBox(height: QurafySpacing.space4),
                            if (SurahBismillahHelper.shouldShowBismillahForNextVerse(
                              verses,
                              nextVerse,
                            ))
                              QfSurahBismillahHeader(
                                surahName: nextVerse.surahName,
                                surahNameArabic: nextVerse.surahNameArabic,
                                showBismillah: true,
                                arabicFontFamily: fontFamily,
                                arabicFontSize: fontSize,
                              ),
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
                            onPressed: () =>
                                _onFinishTargetPressed(blocContext, verses),
                          ),
                          const SizedBox(height: 48),
                        ],
                      );
                    },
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
