import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/quran_data.dart';
import '../../design_system/spacing.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';
import '../../constants/feature_flags.dart';
import '../../reader/reader_completion_policy.dart';
import '../../reader/reading_session_draft.dart';
import '../../reader/reading_session_start_time.dart';
import '../../reader/save_context.dart';
import '../../../features/focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../features/focus_lock/presentation/bloc/focus_lock_event.dart';
import '../../../features/read/presentation/bloc/reading_session_draft_bloc.dart';
import '../../../features/read/presentation/bloc/reading_session_draft_event.dart';
import '../../../features/read/presentation/bloc/reading_session_draft_state.dart';
import '../../../features/quran/domain/entities/position.dart';
import '../../services/live_activity_service.dart';
import '../qf_native_confirm_dialog.dart';
import '../qf_snack_bar.dart';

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
/// [ReaderCompletionPolicy] and a [FocusLockBloc]. The
/// shell owns the **UI only**: the focus banner, the timer circle, the target
/// card, the exit/complete buttons, the elapsed-time ticker, local session
/// persistence (for crash recovery) and focus-lock lifecycle.
///
/// It never imports `TodayScheduleBloc`, `GroupReadingSessionBloc`, or any
/// router type. State listeners (BLoC) live in the host page, exactly like
/// [QfVerseReaderShell].
class PhysicalTimerShell extends StatefulWidget {
  final PhysicalTimerSession session;

  /// Whether focus mode (system shield) is enabled for this session.
  final bool isFocusMode;

  /// Completion flow run when the user finishes. Required: every physical
  /// session ends through a flow — a feeling overlay (personal) or a confirm
  /// dialog (group) — both implemented as [ReaderCompletionPolicy] by the host.
  /// The shell stays agnostic and simply pauses the timer, runs [complete],
  /// and resumes if the user cancels.
  final ReaderCompletionPolicy completionPolicy;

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
    required this.completionPolicy,
    this.focusLockBloc,
    required this.onBack,
    this.onSubmittingStarted,
  });

  @override
  State<PhysicalTimerShell> createState() => PhysicalTimerShellState();

  static Widget create({
    Key? key,
    required PhysicalTimerSession session,
    required bool isFocusMode,
    required ReaderCompletionPolicy completionPolicy,
    FocusLockBloc? focusLockBloc,
    required VoidCallback onBack,
    VoidCallback? onSubmittingStarted,
  }) {
    return BlocProvider<ReadingSessionDraftBloc>(
      create: (_) =>
          getIt<ReadingSessionDraftBloc>()
            ..add(const ReadingSessionDraftLoadRequested()),
      child: PhysicalTimerShell(
        key: key,
        session: session,
        isFocusMode: isFocusMode,
        completionPolicy: completionPolicy,
        focusLockBloc: focusLockBloc,
        onBack: onBack,
        onSubmittingStarted: onSubmittingStarted,
      ),
    );
  }
}

/// Public state so hosts can drive the shell from their BLoC listener
/// (e.g. reset the submitting gate on success/error). Mirrors the way
/// `KhatamReaderPage` calls back into its own state.
class PhysicalTimerShellState extends State<PhysicalTimerShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late bool _isFocusMode;
  late int _secondsElapsed;
  Timer? _timer;
  bool _isPlaying = true;

  /// Denyut halus lingkaran timer saat berjalan (breathing). Diam saat jeda.
  late final AnimationController _pulse;

  /// Guard agar denyut hanya dimulai sekali (dari didChangeDependencies).
  bool _pulseStarted = false;

  /// True once the host has armed the submit flow (loading shown).
  bool _isSubmitting = false;

  /// Guards against double-taps on the finish button before the overlay opens.
  bool _isCompleting = false;

  late final PhysicalTimerSession _s;
  String _loadedDayInfo = '';
  String _loadedStartSurahName = '';
  String _loadedEndSurahName = '';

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
    _liveActivityService = getIt<LiveActivityService>();

    _s = widget.session;
    _isFocusMode = widget.isFocusMode;
    _secondsElapsed = 0;

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    final sSurahNum = _s.startSurah;
    final eSurahNum = _s.endSurah;
    _loadedStartSurahName =
        "${quranSurahs[sSurahNum - 1].name} (${quranSurahs[sSurahNum - 1].arabicName})";
    _loadedEndSurahName =
        "${quranSurahs[eSurahNum - 1].name} (${quranSurahs[eSurahNum - 1].arabicName})";
  }

  /// Denyut timer baru boleh dimulai di sini: `MediaQuery` (via
  /// `MediaQuery.disableAnimationsOf`) belum boleh diakses di `initState`,
  /// dan `localizations`/tema juga belum siap.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadedDayInfo = context.l10n.corePhysicalDayProgress(
      _s.dayNumber,
      _s.totalDays,
    );
    if (_pulseStarted) return;
    _pulseStarted = true;
    if (_isPlaying && !MediaQuery.disableAnimationsOf(context)) {
      _pulse.repeat(reverse: true);
    }
  }

  /// Membersihkan timer, animasi pulse, shield focus-lock, dan Live Activity.
  /// Pembersihan draft sesi ditangani oleh `_handleExit` dan `handleFinished`
  /// sebelum widget dibongkar.
  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    _releaseFocusLock();
    _liveActivityService.endPhysicalTimer();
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
  /// exactly like `QfVerseReaderShell` hosts do.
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

  /// Dipanggil dari `BlocListener` begitu draft sesi berhasil dimuat.
  ///
  /// Menampilkan dialog pemulihan bila ada sesi tersimpan yang cocok dengan
  /// `sessionId`; sebaliknya langsung mulai sesi baru.
  void _handleDraftLoaded(ReadingSessionDraft? stored) {
    if (stored != null && stored.key.isNotEmpty && stored.key == _s.sessionId) {
      // Sesi tersimpan membawa preferensi fokusnya sendiri, dan shield-nya
      // sudah dilepas reconcile cold-start di splash. Pasang lagi sekarang,
      // jangan tunggu user menjawab dialog pemulihan.
      _isFocusMode = FeatureFlags.focusLockEnabled && stored.isFocusMode;
      _applyFocusLock();
      // Bekukan durasi ke storage lokal **sebelum** dialog muncul. Tanpa ini,
      // `startedAtMillis` di draft tetap "berjalan" (wall-clock), sehingga bila
      // user kill app dari dialog lalu membukanya lagi, angka recovery terus
      // bertambah. Persist snapshot `isPlaying: false` supaya `computeElapsed`
      // mengembalikan angka tetap (tidak lagi menambah live delta).
      _freezeDraft(stored);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showRecoveryDialog(stored);
      });
      return;
    }
    _startFresh();
  }

  /// Menulis ulang draft sebagai "beku" (paused) ke storage lokal.
  ///
  /// `isPlaying: false` + `startedAtMillis: 0` membuat `computeElapsedSeconds()`
  /// mengembalikan `accumulatedSeconds` secara statis — bukan `now - startedAt`
  /// yang terus bertambah — sehingga angka recovery stabil walau app di-kill
  /// dan dibuka kembali berkali-kali dari dialog.
  void _freezeDraft(ReadingSessionDraft stored) {
    final frozenElapsed = stored.computeElapsedSeconds();
    context.read<ReadingSessionDraftBloc>().add(
      ReadingSessionDraftSaveRequested(
        stored.copyWith(
          isPlaying: false,
          startedAtMillis: 0,
          accumulatedSeconds: frozenElapsed,
          durationSeconds: frozenElapsed,
        ),
      ),
    );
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
    if (!FeatureFlags.focusLockEnabled || !_isFocusMode || _focusLockApplied) {
      return;
    }
    _focusLockApplied = true;
    widget.focusLockBloc?.add(const FocusLockApplyRequested());
  }

  void _releaseFocusLock() {
    if (!_focusLockApplied) return;
    _focusLockApplied = false;
    widget.focusLockBloc?.add(const FocusLockReleaseRequested());
  }

  void _restoreSession(
    ReadingSessionDraft stored, {
    required int frozenElapsedSeconds,
  }) {
    if (!mounted) return;
    _accumulatedSeconds = frozenElapsedSeconds;
    _isFocusMode = FeatureFlags.focusLockEnabled && stored.isFocusMode;
    // Timer baru berjalan dari angka beku saat "Lanjutkan" ditekan — waktu yang
    // user habiskan menunggu di dialog recovery tidak ikut dihitung.
    _startedAtMillis = DateTime.now().millisecondsSinceEpoch;
    _isPlaying = true;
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
    context.read<ReadingSessionDraftBloc>().add(
      ReadingSessionDraftSaveRequested(
        ReadingSessionDraft(
          kind: ReadingSessionKind.physical,
          key: _s.sessionId,
          durationSeconds: _computeElapsed(),
          isPlaying: _isPlaying,
          isFocusMode: _isFocusMode,
          startedAtMillis: _startedAtMillis,
          accumulatedSeconds: _accumulatedSeconds,
          targetTitle: _s.targetTitle,
          endSurah: _s.endSurah,
          endVerse: _s.endVerse,
          endPage: _s.endPage,
        ),
      ),
    );
  }

  void _clearSession() {
    context.read<ReadingSessionDraftBloc>().add(
      const ReadingSessionDraftClearRequested(),
    );
    _liveActivityService.endPhysicalTimer();
    _releaseFocusLock();
  }

  SaveContext _buildSaveContext() {
    return ReadingSessionStartTime.build(
      now: DateTime.now(),
      secondsElapsed: _secondsElapsed,
      earliestPossible: _openedAt,
      assemble: (startedAt, endedAt) => SaveContext(
        start: Position(
          surah: _s.startSurah,
          verse: _s.startVerse,
          page: _s.startPage,
          juz: _s.juz,
          surahNameId: _s.startSurahNameId,
          surahNameArabic: _s.startSurahNameArabic,
        ),
        end: Position(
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

  void _showRecoveryDialog(ReadingSessionDraft stored) {
    final colors = context.colors;
    final typography = context.typography;
    // Bekukan durasi saat dialog muncul: waktu yang user habiskan menunggu di
    // dialog **tidak** boleh ikut dihitung. "Lanjutkan" akan melanjutkan dari
    // angka ini, bukan dari wall-clock yang terus berjalan.
    final frozenElapsed = stored.computeElapsedSeconds();
    final elapsedText = _formatDuration(frozenElapsed);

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
          context.l10n.corePhysicalResumeTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          context.l10n.corePhysicalResumeBody(elapsedText),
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
              context.l10n.corePhysicalStartFresh,
              style: typography.body.copyWith(color: colors.muted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _restoreSession(stored, frozenElapsedSeconds: frozenElapsed);
            },
            child: Text(
              context.l10n.commonContinue,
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
      startTimeMillis: _startedAtMillis - (_accumulatedSeconds * 1000),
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
        newStartTimeMillis: _startedAtMillis - (_accumulatedSeconds * 1000),
        targetTitle: _s.targetTitle,
      );
      // Ticker mungkin sudah dimatikan (mis. `_completeReading` membatalkan
      // `_timer` sebelum overlay perasaan). Pasang ulang supaya angka berjalan
      // tiap detik lagi setelah resume.
      _startTicker();
    }
    setState(() {
      _isPlaying = !_isPlaying;
      _secondsElapsed = _computeElapsed();
    });
    // Denyut hanya saat berjalan; saat jeda animasi berhenti tenang.
    if (_isPlaying) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _pulse.repeat(reverse: true);
      }
    } else {
      _pulse.stop();
    }
    _persistSession();
  }

  String _formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Kolom/istilah "hari" hanya relevan untuk plan berhari-hari. Sesi grup
  /// adalah porsi relay tanpa konsep hari, jadi metrik hari disembunyikan.
  bool get _showDay => _s.totalDays > 1;

  /// Rentang target sesi: "Al-Mursalat 11 → An-Naba 21".
  String _targetRange(BuildContext context) {
    final l10n = context.l10n;
    final startName = _s.startSurahNameId.isNotEmpty
        ? _s.startSurahNameId
        : l10n.coreSurahNumber(_s.startSurah);
    final endName = _s.endSurahNameId.isNotEmpty
        ? _s.endSurahNameId
        : l10n.coreSurahNumber(_s.endSurah);
    return '$startName ${_s.startVerse} \u2192 $endName ${_s.endVerse}';
  }

  /// Konfirmasi keluar berupa sheet dari bawah (gaya native, seperti logout):
  /// `CupertinoActionSheet` di iOS, dialog Material di Android.
  Future<bool?> _showExitConfirmDialog() {
    final l10n = context.l10n;
    final isFocus = _isFocusMode;
    final targetLabel = _showDay
        ? l10n.corePhysicalTodayTargetLabel
        : l10n.corePhysicalPortionTargetLabel;
    final range = _targetRange(context);
    return QfNativeConfirmDialog.show(
      context: context,
      title: isFocus
          ? l10n.corePhysicalExitFocusTitle
          : l10n.corePhysicalExitTitle,
      message: isFocus
          ? l10n.corePhysicalExitFocusMessage(targetLabel, range)
          : l10n.corePhysicalExitMessage(targetLabel, range),
      confirmLabel: isFocus
          ? l10n.corePhysicalExitAndDisable
          : l10n.corePhysicalExitConfirm,
      cancelLabel: l10n.commonCancel,
      isDestructive: true,
    );
  }

  Future<void> _handleExit() async {
    final confirm = await _showExitConfirmDialog();
    if (!mounted) return;
    if (confirm == true) {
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
      QfSnackBar.error(context, context.l10n.corePhysicalScheduleNotFound);
      return;
    }

    // Pause timer dulu (simpan elapsed) supaya waktu berhenti saat completion
    // flow tampil. Bila user membatalkan, timer di-resume dari titik berhenti.
    _pauseTimer();

    widget.onSubmittingStarted?.call();
    final saveContext = _buildSaveContext();
    final completed = await widget.completionPolicy.complete(
      context,
      saveContext,
    );

    if (!mounted) return;

    if (completed) {
      // User submit — sesi selesai. Reset `_isSubmitting`/`_isCompleting`
      // ditangani host lewat [handleFinished] / [handleFailed].
      return;
    }

    // Dibatalkan: lanjutkan lagi bacaan dari titik yang sama.
    if (!_isPlaying) _togglePlayPause();
    _isCompleting = false;
  }

  /// Pause timer dengan benar: simpan elapsed ke `_accumulatedSeconds` dan
  /// matikan anchor start — persis seperti `_togglePlayPause`. Tanpa ini, saat
  /// user membatalkan overlay lalu mengetuk lingkaran untuk melanjutkan,
  /// `_togglePlayPause` mereset `_startedAtMillis` ke sekarang sementara
  /// `_accumulatedSeconds` masih 0, sehingga timer mulai lagi dari 00:00.
  void _pauseTimer() {
    if (_isPlaying) {
      _accumulatedSeconds = _computeElapsed();
      _startedAtMillis = 0;
    }
    _timer?.cancel();
    setState(() {
      _isPlaying = false;
      _secondsElapsed = _computeElapsed();
    });
    _pulse.stop();
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    // Halaman sesi dirancang gelap & modern apa pun tema app: latar gradasi
    // hitam (bukan pekat rata) supaya terasa dalam dan tenang saat membaca.
    const pageGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_Palette.bgTop, _Palette.bgBottom],
    );

    final child = AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _Palette.bgBottom,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: pageGradient),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                SizedBox(height: statusBarHeight),

                // ── Top bar ─────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.only(
                    top: 8,
                    left: 8,
                    right: QurafySpacing.space4,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          LucideIcons.chevronLeft,
                          color: _Palette.textPrimary,
                          size: 24,
                        ),
                        onPressed: _handleExit,
                      ),
                      const SizedBox(width: QurafySpacing.space1),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.l10n.corePhysicalTitle,
                              style: typography.heading.copyWith(
                                fontWeight: FontWeight.w600,
                                color: _Palette.textPrimary,
                                fontSize: 17.0,
                              ),
                            ),
                            if (_s.planTitle.isNotEmpty)
                              Text(
                                _s.planTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.caption.copyWith(
                                  color: _Palette.textMuted,
                                  fontSize: 12.0,
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Label mode fokus sebagai pil kecil di sisi kanan top bar —
                      // sejajar judul, bukan menggantung di tengah atas.
                      if (_isFocusMode) ...[
                        const SizedBox(width: QurafySpacing.space2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _Palette.surface,
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusPill,
                            ),
                            border: Border.all(
                              color: _Palette.surfaceBorder,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.lock,
                                color: _Palette.textMuted,
                                size: 12,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                context.l10n.coreFocusModeLabel,
                                style: typography.caption.copyWith(
                                  color: _Palette.textMuted,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const Spacer(flex: 2),
                        // Satu lingkaran saja: border + shadow, dengan denyut
                        // halus saat berjalan. Tidak ada cincin/halo kedua.
                        GestureDetector(
                          onTap: _togglePlayPause,
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (context, child) {
                              final t = _isPlaying ? _pulse.value : 0.0;
                              final scale = 1.0 + 0.015 * t;
                              return Transform.scale(
                                scale: scale,
                                child: child,
                              );
                            },
                            child: _TimerCircle(
                              running: _isPlaying,
                              text: _formatDuration(_secondsElapsed),
                              hint: _isPlaying
                                  ? context.l10n.corePhysicalTapToPause
                                  : context.l10n.corePhysicalTapToResume,
                            ),
                          ),
                        ),
                        const Spacer(flex: 2),

                        // ── Target hari ini (rentang surah) ───────────────
                        _TargetRangeLine(
                          range: _targetRange(context),
                          label: _showDay
                              ? context.l10n.corePhysicalTodayTargetHeader
                              : context.l10n.corePhysicalPortionTargetHeader,
                        ),
                        const SizedBox(height: QurafySpacing.space3),

                        // ── Metadata sesi ────────────────────────────────
                        _SessionMeta(
                          session: _s,
                          dayInfo: _loadedDayInfo,
                          showDay: _showDay,
                        ),
                        const Spacer(flex: 2),
                      ],
                    ),
                  ),
                ),

                // ── Action bar ──────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Column(
                    children: [
                      _PrimaryPillButton(
                        onPressed: _completeReading,
                        icon: LucideIcons.check,
                        label: context.l10n.corePhysicalFinishReading,
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: TextButton(
                          onPressed: _handleExit,
                          style: TextButton.styleFrom(
                            foregroundColor: _Palette.textMuted,
                          ),
                          child: Text(
                            context.l10n.commonCancel,
                            style: typography.body.copyWith(
                              color: _Palette.textMuted,
                              fontWeight: FontWeight.w600,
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

    // Halaman sesi sengaja **tidak bisa** di-drag/gesek tutup: `canPop: false`
    // mematikan gestur gesek-tepi iOS & back sistem. Keluar harus lewat tombol
    // eksplisit (back di app bar / "Batal"), yang memunculkan konfirmasi lebih
    // dulu — supaya sesi tak tertutup tak sengaja saat mushaf dipegang.
    return BlocListener<ReadingSessionDraftBloc, ReadingSessionDraftState>(
      listener: (context, state) {
        if (state is ReadingSessionDraftLoaded) {
          _handleDraftLoaded(state.draft);
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await _handleExit();
        },
        child: child,
      ),
    );
  }
}

/// Palet elegant-dark khusus halaman sesi fisik.
///
/// Sengaja lokal, bukan token tema: suasana halaman ini memang selalu gelap,
/// dan angkanya dipilih agar tidak "pekat rata" — latar bergradasi, permukaan
/// sedikit terangkat, dan aksen hijau hanya di tempat yang perlu.
abstract final class _Palette {
  static const Color bgTop = Color(0xFF17191E);
  static const Color bgBottom = Color(0xFF0B0C0F);
  static const Color surface = Color(0xFF1C1F25);
  static const Color surfaceBorder = Color(0x14FFFFFF); // white 8%
  static const Color hairline = Color(0x14FFFFFF);
  static const Color textPrimary = Color(0xFFF5F6F7);
  static const Color textMuted = Color(0xFF9AA0A6);
  static const Color accent = Color(0xFF22C55E);

  /// Gradasi putih untuk tombol aksi utama.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFE6E8EB)],
  );
}

/// Baris label + rentang surah sesi aktif (mis. "TARGET HARI INI").
class _TargetRangeLine extends StatelessWidget {
  final String range;
  final String label;

  const _TargetRangeLine({required this.range, required this.label});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: _Palette.textMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          range,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.body.copyWith(
            color: _Palette.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14.0,
          ),
        ),
      ],
    );
  }
}

/// Tombol aksi utama: pil gradasi putih dengan teks gelap — bersih dan modern.
class _PrimaryPillButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;

  const _PrimaryPillButton({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: _Palette.primaryGradient,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          child: SizedBox(
            height: 52,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: _Palette.bgBottom),
                const SizedBox(width: QurafySpacing.space2),
                Text(
                  label,
                  style: typography.body.copyWith(
                    color: _Palette.bgBottom,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.0,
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

/// Lingkaran timer tunggal: permukaan terangkat dengan border + bayangan.
///
/// Tidak ada cincin kedua. Saat berjalan border memakai aksen hijau; saat jeda
/// memudar ke garis netral.
class _TimerCircle extends StatelessWidget {
  final bool running;
  final String text;
  final String hint;

  const _TimerCircle({
    required this.running,
    required this.text,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: 288,
      height: 288,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _Palette.surface,
        border: Border.all(
          color: running ? _Palette.accent : _Palette.surfaceBorder,
          width: running ? 2.5 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
          if (running)
            BoxShadow(
              color: _Palette.accent.withValues(alpha: 0.14),
              blurRadius: 40,
              spreadRadius: 2,
            ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            style: typography.heading.copyWith(
              fontSize: 60.0,
              fontWeight: FontWeight.w600,
              color: _Palette.textPrimary,
              letterSpacing: 0.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                running ? LucideIcons.pause : LucideIcons.play,
                size: 13,
                color: _Palette.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                hint,
                style: typography.caption.copyWith(
                  color: _Palette.textMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Deret metrik sesi: halaman, juz, dan (bila relevan) hari ke-berapa.
///
/// Kolom HARI hanya muncul untuk plan berhari-hari (`totalDays > 1`). Sesi grup
/// (Khatam Bareng) adalah porsi relay tanpa konsep hari, jadi kolomnya
/// disembunyikan alih-alih menampilkan "Hari 1/1" yang menyesatkan.
class _SessionMeta extends StatelessWidget {
  final PhysicalTimerSession session;
  final String dayInfo;
  final bool showDay;

  const _SessionMeta({
    required this.session,
    required this.dayInfo,
    required this.showDay,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pageText = session.startPage == session.endPage
        ? l10n.corePageShort(session.startPage)
        : l10n.corePageRangeShort(session.startPage, session.endPage);
    final juzText = l10n.coreJuzLabel(session.juz);
    final dayText = dayInfo.isNotEmpty
        ? dayInfo
        : l10n.corePhysicalDayProgress(session.dayNumber, session.totalDays);

    return Container(
      decoration: BoxDecoration(
        color: _Palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _Palette.surfaceBorder, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MetaCell(label: l10n.corePhysicalMetaPage, value: pageText),
          ),
          const _MetaDivider(),
          Expanded(
            child: _MetaCell(label: l10n.corePhysicalMetaJuz, value: juzText),
          ),
          if (showDay) ...[
            const _MetaDivider(),
            Expanded(
              child: _MetaCell(label: l10n.corePhysicalMetaDay, value: dayText),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaDivider extends StatelessWidget {
  const _MetaDivider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 34,
      child: VerticalDivider(width: 1, thickness: 1, color: _Palette.hairline),
    );
  }
}

class _MetaCell extends StatelessWidget {
  final String label;
  final String value;

  const _MetaCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space2,
        vertical: QurafySpacing.space3,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: typography.caption.copyWith(
              color: _Palette.textMuted,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: _Palette.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
