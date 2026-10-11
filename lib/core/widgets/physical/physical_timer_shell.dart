import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/quran_data.dart';
import '../../design_system/spacing.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';
import '../../reader/reader_completion_policy.dart';
import '../../reader/reader_save_policy.dart';
import '../../reader/reading_session_start_time.dart';
import '../../reader/save_context.dart';
import '../../../features/focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../features/focus_lock/presentation/bloc/focus_lock_event.dart';
import '../../../features/khatam/domain/entities/reading_position.dart';
import '../../../features/read/data/datasources/focus_session_local_data_source.dart';
import '../../../features/read/domain/entities/focus_session.dart';
import '../../services/live_activity_service.dart';

/// Immutable configuration for a physical (mushaf) timer session.
///
/// Kept free of routing/feature types on purpose: any host — the individual
/// khatam plan or a Khatam Bareng relay slot — can describe its session with
/// this struct. Mirrors the role [Position] + name fields play for the app
/// reader, without dragging `PhysicalTimerParams` (a router concern) into core.
class PhysicalTimerSession {
  final String sessionId;
  final int startSurah;
  final int startVerse;
  final int startPage;
  final int endSurah;
  final int endVerse;
  final int endPage;
  final int juz;
  final int dayNumber;
  final int totalDays;
  final String planTitle;
  final String targetTitle;

  /// Nama surah (Indonesia & Arab) untuk posisi awal/akhir. Diisi host dari
  /// data lokal supaya posisi yang dikirim ke backend lengkap.
  final String startSurahNameId;
  final String startSurahNameArabic;
  final String endSurahNameId;
  final String endSurahNameArabic;

  const PhysicalTimerSession({
    required this.sessionId,
    required this.startSurah,
    required this.startVerse,
    required this.startPage,
    required this.endSurah,
    required this.endVerse,
    required this.endPage,
    required this.juz,
    required this.dayNumber,
    required this.totalDays,
    required this.planTitle,
    required this.targetTitle,
    this.startSurahNameId = '',
    this.startSurahNameArabic = '',
    this.endSurahNameId = '',
    this.endSurahNameArabic = '',
  });
}

/// Reusable physical (mushaf) reading timer shell.
///
/// Hosts (`PhysicalTimerPage` for individual plans, group physical timer for
/// Khatam Bareng) supply a [PhysicalTimerSession] plus the per-feature
/// [ReaderSavePolicy] / [ReaderCompletionPolicy] and a [FocusLockBloc]. The
/// shell owns the **UI only**: the focus banner, the timer circle, the target
/// card, the exit/complete buttons, the elapsed-time ticker, local session
/// persistence (for crash recovery) and focus-lock lifecycle.
///
/// It never imports `TodayScheduleBloc`, `GroupReadingSessionBloc`, or any
/// router type. State listeners (BLoC) live in the host page, exactly like
/// [QfReaderShell].
class PhysicalTimerShell extends StatefulWidget {
  final PhysicalTimerSession session;

  /// Whether focus mode (system shield) is enabled for this session.
  final bool isFocusMode;

  /// Persists the finished session. Required: every physical session saves.
  final ReaderSavePolicy savePolicy;

  /// Optional completion flow (feeling overlay). When `null` or
  /// [ReaderCompletionPolicy.hasCompletionFlow] is `false` (e.g. group), the
  /// shell just saves on finish. Navigation is always the host's job.
  final ReaderCompletionPolicy? completionPolicy;

  /// Owns focus-lock dispatch. `null` => focus lock is a no-op.
  final FocusLockBloc? focusLockBloc;

  /// Called when the user exits (back button / "Batal"). The host decides
  /// whether to show a confirmation dialog before popping.
  final VoidCallback onBack;

  /// Called when the user submits the completion flow (finish button pressed
  /// and overlay confirmed). Lets the host arm its BLoC listener's loading gate.
  final VoidCallback? onSubmittingStarted;

  const PhysicalTimerShell({
    super.key,
    required this.session,
    required this.isFocusMode,
    required this.savePolicy,
    this.completionPolicy,
    this.focusLockBloc,
    required this.onBack,
    this.onSubmittingStarted,
  });

  @override
  State<PhysicalTimerShell> createState() => PhysicalTimerShellState();
}

/// Public state so hosts can drive the shell from their BLoC listener
/// (e.g. reset the submitting gate on success/error). Mirrors the way
/// `KhatamReaderPage` calls back into its own state.
class PhysicalTimerShellState extends State<PhysicalTimerShell>
    with WidgetsBindingObserver {
  late bool _isFocusMode;
  late int _secondsElapsed;
  Timer? _timer;
  bool _isPlaying = true;

  /// True once the host has armed the submit flow (loading shown).
  bool _isSubmitting = false;

  /// Guards against double-taps on the finish button before the overlay opens.
  bool _isCompleting = false;

  late final PhysicalTimerSession _s;
  String _loadedDayInfo = '';
  String _loadedStartSurahName = '';
  String _loadedEndSurahName = '';

  late final FocusSessionLocalDataSource _sessionStorage;
  late final LiveActivityService _liveActivityService;
  int _startedAtMillis = 0;
  int _accumulatedSeconds = 0;

  /// Shield dipasang hanya saat sesi fokus berjalan. Flag ini mencegah
  /// perintah lepas dikirim untuk sesi biasa yang tidak pernah mengunci apa pun.
  bool _focusLockApplied = false;

  /// Whether the host currently has an in-flight submit (loading dialog open).
  bool get isSubmitting => _isSubmitting;

  /// Jam dinding saat shell ini hidup — batas bawah jam mulai sesi, supaya jam
  /// perangkat yang mundur tak menggeser sesi ke hari yang salah
  /// (`docs/api-contract.md` §3.20.20).
  late final DateTime _openedAt;

  @override
  void initState() {
    super.initState();
    _openedAt = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
    _sessionStorage = getIt<FocusSessionLocalDataSource>();
    _liveActivityService = getIt<LiveActivityService>();

    _s = widget.session;
    _isFocusMode = widget.isFocusMode;
    _secondsElapsed = 0;

    final sSurahNum = _s.startSurah;
    final eSurahNum = _s.endSurah;
    _loadedStartSurahName =
        "${quranSurahs[sSurahNum - 1].name} (${quranSurahs[sSurahNum - 1].arabicName})";
    _loadedEndSurahName =
        "${quranSurahs[eSurahNum - 1].name} (${quranSurahs[eSurahNum - 1].arabicName})";

    _loadedDayInfo = 'Hari (${_s.dayNumber}/${_s.totalDays})';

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
      // Hanya simpan state timer ke storage lokal supaya sesi bisa dipulihkan.
      // Sesi **tidak** dikirim ke server di sini: auto-save saat lock device
      // menembakkan banyak POST berturut-turut (lifecycle iOS beruntun) dan
      // menghasilkan sesi duplikat. Pengiriman hanya saat user menekan
      // "Selesai Membaca".
      _persistSession();
    } else if (state == AppLifecycleState.resumed) {
      _syncElapsed();
      // Shield bertahan melewati force-quit dan reboot, jadi statusnya
      // disamakan lagi dengan sesi yang sedang jalan.
      widget.focusLockBloc?.add(
        FocusLockReconcileRequested(hasActiveSession: _focusLockApplied),
      );
    }
  }

  /// Called by the host when the server confirms the session finished.
  ///
  /// Clears the local session (Live Activity, focus-lock) and resets the submit
  /// gate. **Navigation is the host's job**, not the shell's — the host decides
  /// whether to pop or open a post-session screen from its own BLoC listener,
  /// exactly like `QfReaderShell` hosts do.
  void handleFinished() {
    _isSubmitting = false;
    _isCompleting = false;
    _clearSession();
  }

  /// Called by the host when the server rejects the session. Resets the submit
  /// gate so the user can retry.
  void handleFailed() {
    _isSubmitting = false;
    _isCompleting = false;
  }

  /// Called by the host's completion overlay to arm the submit gate.
  void handleSubmittingStarted() {
    if (!mounted) return;
    setState(() => _isSubmitting = true);
  }

  void _initOrRestore() {
    final stored = _sessionStorage.load();
    if (stored != null &&
        stored.scheduleId.isNotEmpty &&
        stored.scheduleId == _s.sessionId) {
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
    if (!mounted) return;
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
    widget.focusLockBloc?.add(const FocusLockApplyRequested());
  }

  void _releaseFocusLock() {
    if (!_focusLockApplied) return;
    _focusLockApplied = false;
    widget.focusLockBloc?.add(const FocusLockReleaseRequested());
  }

  void _restoreSession(FocusSession stored) {
    if (!mounted) return;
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
      // Timer bisa menembak satu tick terakhir setelah widget di-dispose
      // (mis. saat lock/navigasi cepat). Tanpa guard ini, setState pada
      // element yang tak lagi di-build memicu 'node.built is not true'.
      if (!mounted) return;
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
    if (!mounted) return;
    setState(() {
      _secondsElapsed = _computeElapsed();
    });
  }

  void _persistSession() {
    if (_s.sessionId.isEmpty) return;
    _sessionStorage.save(
      FocusSession(
        scheduleId: _s.sessionId,
        startedAtMillis: _startedAtMillis,
        accumulatedSeconds: _accumulatedSeconds,
        isPlaying: _isPlaying,
        isFocusMode: _isFocusMode,
        targetTitle: _s.targetTitle,
        endSurah: _s.endSurah,
        endVerse: _s.endVerse,
        endPage: _s.endPage,
      ),
    );
  }

  void _clearSession() {
    _sessionStorage.clear();
    _liveActivityService.endPhysicalTimer();
    _releaseFocusLock();
  }

  SaveContext _buildSaveContext() {
    return ReadingSessionStartTime.build(
      now: DateTime.now(),
      secondsElapsed: _secondsElapsed,
      earliestPossible: _openedAt,
      assemble: (startedAt, endedAt) => SaveContext(
        start: ReadingPosition(
          surah: _s.startSurah,
          verse: _s.startVerse,
          page: _s.startPage,
          juz: _s.juz,
          surahNameId: _s.startSurahNameId,
          surahNameArabic: _s.startSurahNameArabic,
        ),
        end: ReadingPosition(
          page: _s.endPage,
          surah: _s.endSurah,
          verse: _s.endVerse,
          juz: _s.juz,
          surahNameId: _s.endSurahNameId,
          surahNameArabic: _s.endSurahNameArabic,
        ),
        startedAt: startedAt,
        endedAt: endedAt,
        durationSeconds: _secondsElapsed,
      ),
    );
  }

  /// Saves the current session snapshot via [PhysicalTimerShell.savePolicy].
  Future<void> saveNow() async {
    await widget.savePolicy.save(_buildSaveContext());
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
    if (_s.sessionId.isEmpty) return;

    _liveActivityService.startPhysicalTimer(
      scheduleId: _s.sessionId,
      startTimeMillis: _startedAtMillis,
      planTitle: _s.planTitle,
      dayInfo: _loadedDayInfo,
      startSurahName: _loadedStartSurahName,
      startVerse: _s.startVerse,
      endSurahName: _loadedEndSurahName,
      endVerse: _s.endVerse,
    );
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _accumulatedSeconds = _computeElapsed();
      _startedAtMillis = 0;
      _liveActivityService.pausePhysicalTimer(
        elapsedSeconds: _accumulatedSeconds,
        targetTitle: _s.targetTitle,
      );
    } else {
      _startedAtMillis = DateTime.now().millisecondsSinceEpoch;
      _liveActivityService.resumePhysicalTimer(
        elapsedSeconds: _accumulatedSeconds,
        newStartTimeMillis: _startedAtMillis,
        targetTitle: _s.targetTitle,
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
        widget.onBack();
      }
    } else {
      _clearSession();
      widget.onBack();
    }
  }

  Future<void> _completeReading() async {
    // Guard: cegah klik beruntun membuka overlay & menembak POST berkali-kali.
    if (_isCompleting || _isSubmitting) return;
    _isCompleting = true;

    if (_s.sessionId.isEmpty) {
      _isCompleting = false;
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

    // Tidak ada completion flow (mis. grup): simpan sesi langsung saat user
    // selesai. Sesi personal dengan completion flow menyimpan lewat endpoint
    // `complete` di dalam policy-nya. Navigasi tetap tanggung jawab host: grup
    // akan pop dari BlocListener saat `Saved` tiba.
    final completion = widget.completionPolicy;
    if (completion == null || !completion.hasCompletionFlow) {
      await saveNow();
      _isCompleting = false;
      return;
    }

    widget.onSubmittingStarted?.call();
    await completion.complete(context, _buildSaveContext(), null);

    // Kalau user menutup overlay tanpa men-submit (tap di luar / batal), tidak
    // ada POST yang berjalan — buka lagi guard-nya supaya tombol bisa dicoba
    // ulang. Bila user men-submit, `_isSubmitting` sudah true dan reset sisanya
    // ditangani host lewat [handleFinished] / [handleFailed].
    if (!_isSubmitting) {
      _isCompleting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    final child = Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_isFocusMode)
              Container(
                color: colors.accent,
                padding: EdgeInsets.only(top: statusBarHeight + 6, bottom: 8),
                width: double.infinity,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.lock, color: colors.onAccent, size: 14),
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
                      _s.targetTitle,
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
