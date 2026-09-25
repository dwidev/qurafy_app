import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../khatam/domain/entities/reading_position.dart';
import '../../../khatam/domain/usecases/complete_schedule_use_case.dart';
import '../../data/datasources/focus_session_local_data_source.dart';
import '../../domain/entities/focus_session.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_state.dart';
import '../../../khatam/presentation/widgets/feel_after_read_overlay.dart';

class PhysicalTimerPage extends StatelessWidget {
  final bool initialFocusMode;
  final String? scheduleId;
  final int? endSurah;
  final int? endVerse;
  final int? endPage;
  final String? targetTitle;

  const PhysicalTimerPage({
    super.key,
    this.initialFocusMode = false,
    this.scheduleId,
    this.endSurah,
    this.endVerse,
    this.endPage,
    this.targetTitle,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final bloc = getIt<TodayScheduleBloc>();
        if (scheduleId == null || scheduleId!.isEmpty) {
          bloc.add(const LoadTodayScheduleEvent());
        }
        return bloc;
      },
      child: _PhysicalTimerView(
        initialFocusMode: initialFocusMode,
        scheduleId: scheduleId,
        endSurah: endSurah,
        endVerse: endVerse,
        endPage: endPage,
        targetTitle: targetTitle,
      ),
    );
  }
}

class _PhysicalTimerView extends StatefulWidget {
  final bool initialFocusMode;
  final String? scheduleId;
  final int? endSurah;
  final int? endVerse;
  final int? endPage;
  final String? targetTitle;

  const _PhysicalTimerView({
    required this.initialFocusMode,
    this.scheduleId,
    this.endSurah,
    this.endVerse,
    this.endPage,
    this.targetTitle,
  });

  @override
  State<_PhysicalTimerView> createState() => _PhysicalTimerViewState();
}

class _PhysicalTimerViewState extends State<_PhysicalTimerView>
    with WidgetsBindingObserver {
  late bool _isFocusMode;
  late int _secondsElapsed;
  Timer? _timer;
  bool _isPlaying = true;
  bool _isSubmitting = false;
  String? _selectedFeelingEmoji;

  String? _loadedScheduleId;
  int? _loadedEndSurah;
  int? _loadedEndVerse;
  int? _loadedEndPage;
  String? _loadedTargetTitle;

  late final FocusSessionLocalDataSource _sessionStorage;
  int _startedAtMillis = 0;
  int _accumulatedSeconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sessionStorage = getIt<FocusSessionLocalDataSource>();
    _isFocusMode = widget.initialFocusMode;
    _secondsElapsed = 0;
    _loadedScheduleId = widget.scheduleId;
    _loadedEndSurah = widget.endSurah;
    _loadedEndVerse = widget.endVerse;
    _loadedEndPage = widget.endPage;
    _loadedTargetTitle = widget.targetTitle;
    _initOrRestore();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _persistSession();
    } else if (state == AppLifecycleState.resumed) {
      _syncElapsed();
    }
  }

  void _initOrRestore() {
    final stored = _sessionStorage.load();
    final currentId = _loadedScheduleId ?? '';
    if (stored != null &&
        stored.scheduleId.isNotEmpty &&
        stored.scheduleId == currentId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showRecoveryDialog(stored);
      });
      return;
    }
    _startFresh();
  }

  void _startFresh() {
    _startedAtMillis = DateTime.now().millisecondsSinceEpoch;
    _accumulatedSeconds = 0;
    _isPlaying = true;
    _secondsElapsed = 0;
    _persistSession();
    _startTicker();
  }

  void _restoreSession(FocusSession stored) {
    _accumulatedSeconds = stored.accumulatedSeconds;
    _isFocusMode = stored.isFocusMode;
    if (stored.isPlaying && stored.startedAtMillis > 0) {
      _startedAtMillis = stored.startedAtMillis;
      _isPlaying = true;
    } else {
      _startedAtMillis = DateTime.now().millisecondsSinceEpoch;
      _isPlaying = true;
    }
    setState(() {
      _secondsElapsed = _computeElapsed();
    });
    _startTicker();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isPlaying) return;
      setState(() {
        _secondsElapsed = _computeElapsed();
      });
    });
  }

  int _computeElapsed() {
    if (!_isPlaying || _startedAtMillis == 0) {
      return _accumulatedSeconds;
    }
    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final liveDelta = ((nowMillis - _startedAtMillis) / 1000).floor();
    return _accumulatedSeconds + (liveDelta > 0 ? liveDelta : 0);
  }

  void _syncElapsed() {
    setState(() {
      _secondsElapsed = _computeElapsed();
    });
  }

  void _persistSession() {
    final id = _loadedScheduleId ?? widget.scheduleId ?? '';
    if (id.isEmpty) return;
    _sessionStorage.save(
      FocusSession(
        scheduleId: id,
        startedAtMillis: _startedAtMillis,
        accumulatedSeconds: _accumulatedSeconds,
        isPlaying: _isPlaying,
        isFocusMode: _isFocusMode,
        targetTitle: _loadedTargetTitle ?? widget.targetTitle,
        endSurah: _loadedEndSurah ?? widget.endSurah,
        endVerse: _loadedEndVerse ?? widget.endVerse,
        endPage: _loadedEndPage ?? widget.endPage,
      ),
    );
  }

  void _clearSession() {
    _sessionStorage.clear();
  }

  void _showRecoveryDialog(FocusSession stored) {
    final colors = context.colors;
    final typography = context.typography;
    final elapsed = stored.computeElapsedSeconds();
    final elapsedText = _formatDuration(elapsed);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          'Lanjutkan Sesi Sebelumnya?',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Ada sesi membaca fisik yang masih berjalan ($elapsedText). Lanjutkan dari waktu terakhir?',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _clearSession();
              _startFresh();
            },
            child: Text(
              'Mulai Baru',
              style: typography.body.copyWith(color: colors.muted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _restoreSession(stored);
            },
            child: Text(
              'Lanjutkan',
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

  void _togglePlayPause() {
    if (_isPlaying) {
      _accumulatedSeconds = _computeElapsed();
      _startedAtMillis = 0;
    } else {
      _startedAtMillis = DateTime.now().millisecondsSinceEpoch;
    }
    setState(() {
      _isPlaying = !_isPlaying;
      _secondsElapsed = _computeElapsed();
    });
    _persistSession();
  }

  String _formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<bool?> _showExitConfirmDialog() {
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
          'Keluar Sesi Fokus?',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Keluar sekarang akan menonaktifkan penguncian sistem dan menghentikan pencatatan waktu membaca fisik Anda.',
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

  Future<void> _handleExit() async {
    if (_isFocusMode) {
      final confirm = await _showExitConfirmDialog();
      if (!mounted) return;
      if (confirm == true) {
        _clearSession();
        context.pop();
      }
    } else {
      _clearSession();
      context.pop();
    }
  }

  Future<void> _completeReading() async {
    final targetScheduleId = _loadedScheduleId;
    if (targetScheduleId == null || targetScheduleId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal membaca hari ini tidak ditemukan.'),
        ),
      );
      return;
    }

    _timer?.cancel();
    setState(() {
      _isPlaying = false;
    });

    final durationText = _secondsElapsed > 0
        ? _formatDuration(_secondsElapsed)
        : '< 1 mnt';
    final targetText = _loadedEndPage != null
        ? 'Mushaf Fisik • Hal $_loadedEndPage'
        : 'Mushaf Fisik';
    final surahRangeText =
        _loadedTargetTitle ?? widget.targetTitle ?? 'Target Tilawah';

    final endPage = _loadedEndPage ?? 1;
    final endSurah = _loadedEndSurah ?? 2;
    final endVerse = _loadedEndVerse ?? 30;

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

        context.read<TodayScheduleBloc>().add(
          CompleteTodayScheduleEvent(
            CompleteScheduleWithReflectionParams(
              scheduleId: targetScheduleId,
              endPosition: ReadingPosition(
                page: endPage,
                surah: endSurah,
                verse: endVerse,
              ),
              durationSeconds: _secondsElapsed > 0 ? _secondsElapsed : 60,
              feelingEmoji: result.feeling.emoji,
              feelingLabel: result.feeling.label,
              plainReflectionText: result.reflectionText,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return PopScope(
      canPop: !_isFocusMode,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleExit();
      },
      child: BlocListener<TodayScheduleBloc, TodayScheduleState>(
        listener: (context, state) {
          if (state is TodayScheduleLoaded && state.schedule != null) {
            final sched = state.schedule!;
            setState(() {
              if (_loadedScheduleId == null || _loadedScheduleId!.isEmpty) {
                _loadedScheduleId = sched.id;
              }
              _loadedEndPage ??= sched.endPosition.page;
              _loadedEndSurah ??= sched.endPosition.surah;
              _loadedEndVerse ??= sched.endPosition.verse;
              _loadedTargetTitle ??=
                  '${sched.startPosition.surahName ?? 'Al-Baqarah'} ${sched.startPosition.verse ?? 1} → ${sched.endPosition.verse ?? 10}';
            });
          } else if (state is TodayScheduleLoading) {
            if (_isSubmitting) {
              QfLoadingDialog.show(context);
            }
          } else if (state is TodayScheduleCompleteSuccess) {
            if (_isSubmitting) {
              _isSubmitting = false;
              QfLoadingDialog.hide(context);
              _clearSession();
              if (mounted) {
                context.pop(_selectedFeelingEmoji);
              }
            }
          } else if (state is TodayScheduleError) {
            if (_isSubmitting) {
              _isSubmitting = false;
              QfLoadingDialog.hide(context);
            }
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        child: Scaffold(
          backgroundColor: colors.paper,
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                // Focus Mode Indicator Banner
                if (_isFocusMode)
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
                            'FOCUS MODE AKTIF • PERANGKAT DIKUNCI',
                            style: typography.caption.copyWith(
                              color: colors.onAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 10.0,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Header
                Padding(
                  padding: EdgeInsets.only(
                    top: _isFocusMode ? 16 : statusBarHeight + 16,
                    left: 16,
                    right: 16,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(
                          LucideIcons.chevronLeft,
                          color: colors.ink,
                          size: 24,
                        ),
                        onPressed: _handleExit,
                      ),
                      Text(
                        'Sesi Quran Fisik',
                        style: typography.heading.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 16.0,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),

                const Spacer(),

                // Timer Display
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: _togglePlayPause,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.surface,
                            border: Border.all(
                              color: _isPlaying ? colors.accent : colors.edge,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: colors.ink.withValues(alpha: 0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _formatDuration(_secondsElapsed),
                                  style: typography.heading.copyWith(
                                    fontSize: 40.0,
                                    fontWeight: FontWeight.w700,
                                    color: colors.ink,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _isPlaying
                                          ? LucideIcons.pause
                                          : LucideIcons.play,
                                      size: 12,
                                      color: colors.muted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _isPlaying
                                          ? 'TAP UNTUK PAUSE'
                                          : 'TAP UNTUK MULAI',
                                      style: typography.caption.copyWith(
                                        color: colors.muted,
                                        fontSize: 10.0,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Target Card Details
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(QurafySpacing.space4),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.edgeSoft, width: 1.0),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              LucideIcons.target,
                              color: colors.accent,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'TARGET HARI INI',
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 10.0,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _loadedTargetTitle ??
                              widget.targetTitle ??
                              'Al-Baqarah 21 → 30',
                          style: typography.fontVoice.copyWith(
                            fontSize: 22.0,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Buka mushaf Al-Quran fisik Anda pada halaman / surah di atas.',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Action Buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _handleExit,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.edge, width: 1.0),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Batal',
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _completeReading,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.accent,
                            foregroundColor: colors.onAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Selesai Membaca',
                            style: typography.body.copyWith(
                              color: colors.onAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
