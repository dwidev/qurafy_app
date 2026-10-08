import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/data/quran_data.dart';
import '../../../../core/reader/reader_completion_policy.dart';
import '../../../../core/reader/reader_save_policy.dart';
import '../../../../core/reader/save_context.dart';
import '../../../../core/router/params/physical_route_params.dart';
import '../../../../core/services/live_activity_service.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_event.dart';
import '../../../khatam/domain/entities/reading_position.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_state.dart';
import '../../data/datasources/focus_session_local_data_source.dart';
import '../../domain/entities/focus_session.dart';
import '../reader/physical_reader_completion_policy.dart';
import '../reader/physical_reader_save_policy.dart';

class PhysicalTimerPage extends StatelessWidget {
  final PhysicalTimerParams params;

  /// Sesi jadwal personal default: bila null, page membuat
  /// [PhysicalReaderSavePolicy] + [PhysicalReaderCompletionPolicy] sendiri
  /// dengan [TodayScheduleBloc]. Untuk grup, kirim policy yang menyimpan ke
  /// endpoint grup.
  final ReaderSavePolicy? savePolicy;
  final ReaderCompletionPolicy? completionPolicy;

  /// Widget wrapper untuk listen state bloc yang relevan. Default: listen
  /// [TodayScheduleBloc]. Untuk grup, kirim [BlocListener] untuk
  /// [GroupReadingSessionBloc].
  final Widget Function(BuildContext context, Widget child)?
  stateListenerBuilder;

  const PhysicalTimerPage({
    super.key,
    required this.params,
    this.savePolicy,
    this.completionPolicy,
    this.stateListenerBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<TodayScheduleBloc>()..add(const LoadTodayScheduleEvent()),
      child: _PhysicalTimerView(
        params: params,
        savePolicy: savePolicy,
        completionPolicy: completionPolicy,
        stateListenerBuilder: stateListenerBuilder,
      ),
    );
  }
}

class _PhysicalTimerView extends StatefulWidget {
  final PhysicalTimerParams params;
  final ReaderSavePolicy? savePolicy;
  final ReaderCompletionPolicy? completionPolicy;
  final Widget Function(BuildContext context, Widget child)?
  stateListenerBuilder;

  const _PhysicalTimerView({
    required this.params,
    required this.savePolicy,
    required this.completionPolicy,
    required this.stateListenerBuilder,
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

  late final PhysicalTimerParams _p;
  String _loadedDayInfo = '';
  String _loadedStartSurahName = '';
  String _loadedEndSurahName = '';

  late final FocusSessionLocalDataSource _sessionStorage;
  late final LiveActivityService _liveActivityService;
  late final FocusLockBloc _focusLockBloc;
  late final ReaderSavePolicy _savePolicy;
  late final ReaderCompletionPolicy _completionPolicy;
  int _startedAtMillis = 0;
  int _accumulatedSeconds = 0;

  /// Shield dipasang hanya saat sesi fokus berjalan. Flag ini mencegah
  /// perintah lepas dikirim untuk sesi biasa yang tidak pernah mengunci apa pun.
  bool _focusLockApplied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sessionStorage = getIt<FocusSessionLocalDataSource>();
    _liveActivityService = getIt<LiveActivityService>();
    _focusLockBloc = context.read<FocusLockBloc>();

    _p = widget.params;
    _isFocusMode = _p.isFocus;
    _secondsElapsed = 0;

    // Kalau host menyediakan policy sendiri (mis. grup), pakai itu. Kalau
    // null, buat default personal plan dengan TodayScheduleBloc dari context.
    if (widget.savePolicy != null) {
      _savePolicy = widget.savePolicy!;
    } else {
      final todayScheduleBloc = context.read<TodayScheduleBloc>();
      _savePolicy = PhysicalReaderSavePolicy(
        todayScheduleBloc,
        _p.scheduleId,
      );
    }

    _completionPolicy = widget.completionPolicy ??
        PhysicalReaderCompletionPolicy(
          bloc: context.read<TodayScheduleBloc>(),
          params: _p,
          onFeelingSelected: (emoji) => _selectedFeelingEmoji = emoji,
          onSubmittingStarted: () => setState(() => _isSubmitting = true),
        );

    final sSurahNum = _p.startSurah;
    final eSurahNum = _p.endSurah;
    _loadedStartSurahName =
        "${quranSurahs[sSurahNum - 1].name} (${quranSurahs[sSurahNum - 1].arabicName})";
    _loadedEndSurahName =
        "${quranSurahs[eSurahNum - 1].name} (${quranSurahs[eSurahNum - 1].arabicName})";

    _loadedDayInfo = 'Hari (${_p.dayNumber}/${_p.totalDays})';

    _initOrRestore();
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Jaring pengaman terakhir: shield tidak boleh hidup lebih lama dari
    // sesinya, termasuk kalau halaman ini dibuang tanpa lewat _clearSession().
    _releaseFocusLock();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _persistSession();
      _saveViaPolicy();
    } else if (state == AppLifecycleState.resumed) {
      _syncElapsed();
      // Shield bertahan melewati force-quit dan reboot, jadi statusnya
      // disamakan lagi dengan sesi yang sedang jalan.
      _focusLockBloc.add(
        FocusLockReconcileRequested(hasActiveSession: _focusLockApplied),
      );
    }
  }

  void _initOrRestore() {
    final stored = _sessionStorage.load();
    if (stored != null &&
        stored.scheduleId.isNotEmpty &&
        stored.scheduleId == _p.scheduleId) {
      // Sesi tersimpan membawa preferensi fokusnya sendiri, dan shield-nya
      // sudah dilepas reconcile cold-start di splash. Pasang lagi sekarang,
      // jangan tunggu user menjawab dialog pemulihan.
      _isFocusMode = stored.isFocusMode;
      _applyFocusLock();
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
    _startLiveActivity();
    _startTicker();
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
    _startLiveActivity();
    _startTicker();
    _applyFocusLock();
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
    if (_p.scheduleId.isEmpty) return;
    _sessionStorage.save(
      FocusSession(
        scheduleId: _p.scheduleId,
        startedAtMillis: _startedAtMillis,
        accumulatedSeconds: _accumulatedSeconds,
        isPlaying: _isPlaying,
        isFocusMode: _isFocusMode,
        targetTitle: _p.targetTitle,
        endSurah: _p.endSurah,
        endVerse: _p.endVerse,
        endPage: _p.endPage,
      ),
    );
  }

  void _clearSession() {
    _sessionStorage.clear();
    _liveActivityService.endPhysicalTimer();
    _releaseFocusLock();
  }

  SaveContext _buildSaveContext() {
    final now = DateTime.now();
    return SaveContext(
      start: ReadingPosition(
        surah: _p.startSurah,
        verse: _p.startVerse,
        page: 0,
        juz: 0,
        surahNameId: '',
        surahNameArabic: '',
      ),
      end: ReadingPosition(
        page: _p.endPage,
        surah: _p.endSurah,
        verse: _p.endVerse,
        juz: 0,
        surahNameId: '',
        surahNameArabic: '',
      ),
      startedAt: now.subtract(Duration(seconds: _secondsElapsed)),
      endedAt: now,
      durationSeconds: _secondsElapsed,
    );
  }

  Future<void> _saveViaPolicy() async {
    await _savePolicy.save(_buildSaveContext());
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

  void _startLiveActivity() {
    if (_p.scheduleId.isEmpty) return;

    _liveActivityService.startPhysicalTimer(
      scheduleId: _p.scheduleId,
      startTimeMillis: _startedAtMillis,
      planTitle: _p.planTitle,
      dayInfo: _loadedDayInfo,
      startSurahName: _loadedStartSurahName,
      startVerse: _p.startVerse,
      endSurahName: _loadedEndSurahName,
      endVerse: _p.endVerse,
    );
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _accumulatedSeconds = _computeElapsed();
      _startedAtMillis = 0;
      _liveActivityService.pausePhysicalTimer(
        elapsedSeconds: _accumulatedSeconds,
        targetTitle: _p.targetTitle,
      );
    } else {
      _startedAtMillis = DateTime.now().millisecondsSinceEpoch;
      _liveActivityService.resumePhysicalTimer(
        elapsedSeconds: _accumulatedSeconds,
        newStartTimeMillis: _startedAtMillis,
        targetTitle: _p.targetTitle,
      );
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
    if (widget.savePolicy == null && _p.scheduleId.isEmpty) {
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

    await _completionPolicy.complete(context, _buildSaveContext(), null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    Widget child = Scaffold(
          backgroundColor: colors.paper,
          body: SafeArea(
            top: false,
            child: Column(
              children: [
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
                          _p.targetTitle,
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
        );

    if (widget.stateListenerBuilder != null) {
      child = widget.stateListenerBuilder!(context, child);
    } else {
      child = BlocListener<TodayScheduleBloc, TodayScheduleState>(
        listener: (context, state) {
          if (state is TodayScheduleLoading) {
            if (_isSubmitting) {
              QfLoadingDialog.show(context);
            }
          } else if (state is TodayScheduleCompleteSuccess) {
            if (_isSubmitting) {
              _isSubmitting = false;
              QfLoadingDialog.hide(context);
              _clearSession();
              if (mounted) {
                (_completionPolicy as PhysicalReaderCompletionPolicy)
                    .finishSession(
                  context,
                  state.result,
                  selectedFeelingEmoji: _selectedFeelingEmoji,
                  planTitle: _p.planTitle,
                );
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
        child: child,
      );
    }

    return PopScope(
      canPop: !_isFocusMode,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleExit();
      },
      child: child,
    );
  }
}
