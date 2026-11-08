import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/reader/reading_session_start_time.dart';
import '../../../../core/reader/save_context.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_ayah_save_actions.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_gesture_hint_overlay.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_tutorial_prefs.dart';
import '../../../../core/widgets/reader/mushaf/qf_mushaf_ayah_sheet.dart';
import '../../../../core/widgets/reader/mushaf/qf_mushaf_header.dart';
import '../../../../core/widgets/reader/qf_mushaf_shell.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_bloc.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_event.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_state.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../khatam_group/presentation/bloc/group_reading_session/group_reading_session_bloc.dart';
import '../../../khatam_group/presentation/bloc/group_reading_session/group_reading_session_state.dart';
import '../../../quran/domain/entities/mushaf_page.dart';
import '../../../quran/domain/entities/position.dart';
import '../../../quran/presentation/pages/tajweed_info_page.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../bloc/today_schedule/today_schedule_bloc.dart';
import '../bloc/today_schedule/today_schedule_state.dart';
import '../reader/group_mushaf_session.dart';
import '../reader/khatam_mushaf_session.dart';
import '../reader/khatam_reader_policies.dart';
import '../reader/plan_mushaf_session.dart';
import 'reading_session_controller.dart';

/// Reader mushaf mode sesi plan khatam.
///
/// Menambahkan perilaku sesi di atas [QfMushafShell]: timer bacaan, panduan
/// gestur pembuka, modal konfirmasi target, batas halaman target, dan blur ayat
/// setelah target harian.
class KhatamMushafPage extends StatelessWidget {
  final int initialPage;

  /// Judul plan (mis. "Target Khatam Ramadhan").
  final String? planTitle;

  /// Rincian target hari ini (mis. "Al-Baqarah 1 → 10").
  final String? targetTitle;

  /// ID jadwal plan, dipakai untuk integrasi simpan sesi **personal**.
  final String? scheduleId;

  /// ID grup Khatam Bareng. Bila terisi (bersama [slotId]), sesi disimpan ke
  /// endpoint grup, bukan jadwal personal.
  final String? groupId;

  /// ID porsi relay milik pemanggil (§3.20.0).
  final String? slotId;

  /// Posisi awal bacaan.
  final Position? startPosition;

  /// Posisi akhir bacaan. Membatasi swipe dan memblur ayat setelahnya.
  final Position? endPosition;

  const KhatamMushafPage({
    super.key,
    this.initialPage = 1,
    this.planTitle,
    this.targetTitle,
    this.scheduleId,
    this.groupId,
    this.slotId,
    this.startPosition,
    this.endPosition,
  });

  /// `true` bila halaman melayani porsi Khatam Bareng.
  bool get isGroupSession => groupId != null && groupId!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    // Provider harus di atas State: lembar ayat membaca bloc lewat `context`
    // milik State, yang berada di bawah provider ini.
    return BlocProvider<SavedVersesBloc>(
      create: (_) => getIt<SavedVersesBloc>(),
      child: _KhatamMushafView(
        initialPage: initialPage,
        planTitle: planTitle,
        targetTitle: targetTitle,
        scheduleId: scheduleId,
        groupId: groupId,
        slotId: slotId,
        startPosition: startPosition,
        endPosition: endPosition,
      ),
    );
  }
}

class _KhatamMushafView extends StatefulWidget {
  final int initialPage;
  final String? planTitle;
  final String? targetTitle;
  final String? scheduleId;
  final String? groupId;
  final String? slotId;
  final Position? startPosition;
  final Position? endPosition;

  const _KhatamMushafView({
    required this.initialPage,
    this.planTitle,
    this.targetTitle,
    this.scheduleId,
    this.groupId,
    this.slotId,
    this.startPosition,
    this.endPosition,
  });

  /// `true` bila halaman melayani porsi Khatam Bareng.
  bool get isGroupSession => groupId != null && groupId!.isNotEmpty;

  @override
  State<_KhatamMushafView> createState() => _KhatamMushafViewState();
}

class _KhatamMushafViewState extends State<_KhatamMushafView> {
  Timer? _sessionTimer;
  int _secondsElapsed = 0;
  bool _isTimerRunning = false;

  bool _showOverlay = false;
  late final bool _isGuest;
  final Set<int> _loadedSurahs = {};
  bool _hasConfirmedTarget = false;

  /// Sorotan ayat mulai baru dinyalakan setelah sesi benar-benar dimulai.
  bool _highlightStart = false;

  /// Timer dijeda otomatis karena audio ayat diputar. Dipakai supaya timer
  /// hanya dilanjutkan kalau memang dijeda oleh audio.
  bool _timerPausedByAudio = false;

  /// `true` selama layar preferensi terbuka, supaya henti-audio tidak
  /// melanjutkan timer sesi di belakang layar pengaturan.
  bool _isPreferencesOpen = false;

  late final TodayScheduleBloc _todayScheduleBloc;
  late final KhatamReaderCompletionPolicy _completionPolicy;

  /// Pemilik endpoint simpan sesi: jadwal personal atau porsi Khatam Bareng.
  ///
  /// Halaman tidak pernah bercabang `if (isGroup)` di jalur simpan — semua
  /// perbedaan endpoint tinggal di implementasi [KhatamMushafSession].
  late final KhatamMushafSession _mushafSession;

  bool _isSubmitting = false;
  bool _isSavingSession = false;
  String? _selectedFeelingEmoji;

  /// Posisi ayat terakhir yang benar-benar dibuka/diputar user di halaman ini.
  Position? _lastReadPosition;

  /// Posisi akhir halaman yang sedang tampil (fallback bila user hanya
  /// menggeser halaman tanpa membuka ayat).
  Position? _currentReadPosition;

  final GlobalKey<QfMushafShellState> _shellKey =
      GlobalKey<QfMushafShellState>();

  late int _activePage;

  @override
  void initState() {
    super.initState();
    _activePage = widget.initialPage;
    _isGuest = getIt<AuthBloc>().state is! Authenticated;

    if (widget.isGroupSession) {
      _mushafSession = GroupMushafSession(
        bloc: getIt<GroupReadingSessionBloc>(),
        groupId: widget.groupId ?? '',
        slotId: widget.slotId ?? '',
      );
      // Jadwal personal tidak dipakai di sesi grup; halaman detail grup yang
      // memegang progresnya.
      _todayScheduleBloc = getIt<TodayScheduleBloc>();
      _completionPolicy = KhatamReaderCompletionPolicy(
        bloc: _todayScheduleBloc,
        planTitle: widget.planTitle ?? 'Target Khatam',
        scheduleId: '',
      );
    } else {
      _todayScheduleBloc = getIt<TodayScheduleBloc>();
      _completionPolicy = KhatamReaderCompletionPolicy(
        bloc: _todayScheduleBloc,
        planTitle: widget.planTitle ?? 'Target Khatam',
        scheduleId: widget.scheduleId ?? '',
        onFeelingSelected: (emoji) => _selectedFeelingEmoji = emoji,
        onSubmittingStarted: () {
          if (mounted) setState(() => _isSubmitting = true);
        },
      );
      _mushafSession = PlanMushafSession(
        bloc: _todayScheduleBloc,
        completion: _completionPolicy,
        scheduleId: widget.scheduleId ?? '',
      );
    }

    final startSurah = widget.startPosition?.surah;
    if (!_isGuest && startSurah != null) {
      _loadedSurahs.add(startSurah);
      context.read<SavedVersesBloc>().add(
        LoadSurahSavedStatusEvent(startSurah),
      );
    }

    _loadTutorial();
  }

  /// Tampilkan panduan gestur hanya sekali per perangkat. Kalau sudah pernah
  /// dilihat, langsung lanjut ke konfirmasi target.
  Future<void> _loadTutorial() async {
    final shouldShow = await MushafTutorialPrefs.shouldShow();
    if (!mounted) return;
    if (shouldShow) {
      setState(() => _showOverlay = true);
    } else {
      _showTargetConfirmationDialog();
    }
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _mushafSession.dispose();
    super.dispose();
  }

  void _startSessionTimer() {
    setState(() => _isTimerRunning = true);
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _secondsElapsed++);
      }
    });
  }

  void _toggleTimer() {
    setState(() {
      _timerPausedByAudio = false;
      if (_isTimerRunning) {
        _sessionTimer?.cancel();
        _isTimerRunning = false;
      } else {
        _startSessionTimer();
      }
    });
  }

  /// Menjeda timer selama audio ayat berjalan, lalu melanjutkannya saat audio
  /// berhenti. Toast kecil menandai kedua perubahan itu.
  void _handleAudioPlayingChanged(bool isPlaying) {
    if (!mounted) return;

    if (_isPreferencesOpen) {
      if (!isPlaying) _timerPausedByAudio = false;
      return;
    }

    if (isPlaying) {
      if (!_isTimerRunning) return;
      _sessionTimer?.cancel();
      _timerPausedByAudio = true;
      setState(() => _isTimerRunning = false);
      QfMiniToast.show(
        context,
        'Timer dijeda selama audio diputar.',
        icon: LucideIcons.pause,
      );
      return;
    }

    if (!_timerPausedByAudio) return;
    _timerPausedByAudio = false;
    _startSessionTimer();
    QfMiniToast.show(
      context,
      'Timer berjalan kembali.',
      icon: LucideIcons.play,
      accent: true,
    );
  }

  /// Membuka preferensi bacaan dari sesi mushaf. Audio dihentikan dan timer
  /// dijeda selama layar terbuka, lalu keduanya dipulihkan saat kembali dengan
  /// toast yang sama seperti perilaku audio. Mode dan qari dikunci selama
  /// membaca.
  Future<void> _openPreferences() async {
    final shouldResume = _isTimerRunning || _timerPausedByAudio;

    _isPreferencesOpen = true;
    _shellKey.currentState?.stopAudio();
    _timerPausedByAudio = false;
    if (shouldResume) {
      _sessionTimer?.cancel();
      setState(() => _isTimerRunning = false);
      QfMiniToast.show(
        context,
        'Timer dijeda selama membuka preferensi.',
        icon: LucideIcons.pause,
      );
    }

    await context.push('${AppRouter.readerPreferencesPath}?lockMode=true');
    if (!mounted) return;

    _isPreferencesOpen = false;
    if (shouldResume) {
      _startSessionTimer();
      QfMiniToast.show(
        context,
        'Timer berjalan kembali.',
        icon: LucideIcons.play,
        accent: true,
      );
    }
  }

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mStr = minutes.toString().padLeft(2, '0');
    final sStr = seconds.toString().padLeft(2, '0');
    return '$mStr:$sStr';
  }

  void _dismissOverlay() {
    if (!_showOverlay) return;
    MushafTutorialPrefs.markSeen();
    setState(() => _showOverlay = false);
    if (!_hasConfirmedTarget) {
      _showTargetConfirmationDialog();
    }
  }

  /// Menampilkan modal konfirmasi target bacaan sebelum sesi dimulai.
  void _showTargetConfirmationDialog() {
    _hasConfirmedTarget = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final colors = dialogContext.colors;
          final typography = dialogContext.typography;

          return AlertDialog(
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.edgeSoft, width: 1.0),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    LucideIcons.bookOpenCheck,
                    size: 20,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Konfirmasi Target Bacaan',
                    style: typography.heading.copyWith(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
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
                  widget.planTitle ?? 'Target Khatam',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.flag, size: 16, color: colors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.targetTitle ?? 'Halaman $_activePage',
                          style: typography.body.copyWith(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Timer sesi membaca akan mulai berjalan begitu kamu menekan tombol di bawah.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.4,
                  ),
                ),
              ],
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: QfButton(
                      label: 'Mulai Membaca',
                      variant: QfButtonVariant.dark,
                      size: QfButtonSize.md,
                      expand: true,
                      onPressed: () {
                        Navigator.of(dialogContext).pop(true);
                        _startSessionTimer();
                        setState(() => _highlightStart = true);
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    });
  }

  /// Konfirmasi keluar bergaya native (CupertinoActionSheet di iOS, dialog
  /// Material di Android) — sama seperti sesi physical timer.
  Future<bool?> _showExitConfirmDialog() {
    final targetLabel = widget.isGroupSession
        ? 'Target porsi'
        : 'Target hari ini';
    final ownerLabel = widget.isGroupSession ? 'Giliran ini' : 'plan ini';

    return QfNativeConfirmDialog.show(
      context: context,
      title: 'Keluar Sesi?',
      message:
          '$targetLabel: ${widget.targetTitle ?? widget.planTitle ?? 'Halaman $_activePage'}.\n\n'
          'Waktu baca ${_formatTimer(_secondsElapsed)} akan dihentikan dan '
          'posisi bacaan $ownerLabel tidak tersimpan.',
      confirmLabel: 'Keluar',
      cancelLabel: 'Batal',
      isDestructive: true,
    );
  }

  /// Muat status simpan/favorit untuk tiap surah di halaman, sekali per surah.
  void _loadSavedStatuses(Iterable<int> surahIds) {
    if (_isGuest) return;

    final newlyLoaded = surahIds
        .where((surahId) => _loadedSurahs.add(surahId))
        .toList();
    if (newlyLoaded.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final surahId in newlyLoaded) {
        context.read<SavedVersesBloc>().add(LoadSurahSavedStatusEvent(surahId));
      }
    });
  }

  /// Apakah ayat ini sudah melewati titik mulai sesi. Ayat pada/sebelum
  /// posisi mulai belum dianggap progres, jadi belum bisa disimpan.
  bool _isAfterSessionStart(int surahId, int ayahNumber) {
    final start = widget.startPosition;
    if (start == null) return true;
    if (surahId != start.surah) return surahId > start.surah;
    return ayahNumber > start.verse;
  }

  /// Membuka lembar ayat saat badge nomor ayat diketuk.
  Future<void> _showAyahSheet(
    int surahId,
    int ayahNumber,
    String? ayahText,
    String? translation,
    int juzNumber,
  ) async {
    final surah = quranSurahs.firstWhere(
      (s) => s.number == surahId,
      orElse: () => quranSurahs.first,
    );

    _loadSavedStatuses([surahId]);

    final saved = context.read<SavedVersesBloc>().state;
    final isBookmarked =
        saved.bookmarksBySurah[surahId]?.contains(ayahNumber) ?? false;
    final isFavorite =
        saved.favoritesBySurah[surahId]?.contains(ayahNumber) ?? false;

    _markReadAyah(surahId, ayahNumber);

    final end = widget.endPosition;
    final isLastAyah =
        end != null && end.surah == surahId && end.verse == ayahNumber;
    final isAfterStart = _isAfterSessionStart(surahId, ayahNumber);

    final action = await QfMushafAyahSheet.show(
      context,
      surahName: surah.name,
      surahNameArabic: surah.arabicName,
      ayahNumber: ayahNumber,
      juzNumber: juzNumber,
      ayahText: ayahText,
      translation: translation,
      isPlaying: _shellKey.currentState?.isAudioPlaying ?? false,
      isBookmarked: isBookmarked,
      isFavorite: isFavorite,
      canSave: !_isGuest,
      showSaveSession:
          _mushafSession.canSave && !_isGuest && !isLastAyah && isAfterStart,
      showCompleteSchedule: _mushafSession.canSave && !_isGuest && isLastAyah,
    );

    if (!mounted) return;

    switch (action) {
      case MushafAyahAction.bookmark:
        context.toggleAyahBookmark(
          surahNumber: surahId,
          surahName: surah.name,
          verseNumber: ayahNumber,
          isBookmarked: isBookmarked,
        );
      case MushafAyahAction.favorite:
        context.toggleAyahFavorite(
          surahNumber: surahId,
          verseNumber: ayahNumber,
        );
      case MushafAyahAction.playAudio:
        _toggleAyahAudio(surahId, ayahNumber);
      case MushafAyahAction.saveSession:
        _saveSession(context);
      case MushafAyahAction.completeSchedule:
        _startCompletion(context);
      case null:
        break;
    }
  }

  /// Memutar/berhenti audio murottal ayat lewat shell (flowing word ikut
  /// aktif). Menekan lagi menghentikan pemutaran.
  void _toggleAyahAudio(int surahId, int ayahNumber) {
    final shell = _shellKey.currentState;
    if (shell == null) return;

    if (shell.isAudioPlaying) {
      shell.stopAudio();
    } else {
      shell.playAyah('$surahId:$ayahNumber', singleAyah: true);
    }
  }

  /// Melengkapi nama surah dan juz dari data lokal bila rute belum membawanya.
  Position _enrichPosition(Position position, {int fallbackJuz = 1}) {
    if (position.surah < 1 || position.surah > 114) return position;
    final info = quranSurahs[position.surah - 1];
    return Position(
      page: position.page,
      surah: position.surah,
      verse: position.verse,
      juz: position.juz > 0 ? position.juz : fallbackJuz,
      surahNameId: position.surahNameId.isNotEmpty
          ? position.surahNameId
          : info.name,
      surahNameArabic: position.surahNameArabic.isNotEmpty
          ? position.surahNameArabic
          : info.arabicName,
    );
  }

  /// Simpan posisi baca terakhir dari halaman yang sedang tampil: ayat terakhir
  /// di baris terakhir halaman, lengkap dengan surah dan juz.
  void _updateReadPosition(MushafPage? page) {
    if (page == null) return;

    MushafWord? lastWord;
    for (final line in page.lines.reversed) {
      for (final word in line.words.reversed) {
        if (word.ayahNumber != null) {
          lastWord = word;
          break;
        }
      }
      if (lastWord != null) break;
    }
    if (lastWord == null || lastWord.surahId < 1 || lastWord.surahId > 114) {
      return;
    }

    final info = quranSurahs[lastWord.surahId - 1];
    _currentReadPosition = Position(
      page: page.pageNumber,
      surah: lastWord.surahId,
      verse: lastWord.ayahNumber ?? 0,
      juz: page.juzNumber,
      surahNameId: info.name,
      surahNameArabic: info.arabicName,
    );
  }

  /// Catat ayat yang baru dibuka user sebagai posisi baca terakhir.
  void _markReadAyah(int surahId, int ayahNumber) {
    if (surahId < 1 || surahId > 114) return;
    final info = quranSurahs[surahId - 1];
    _lastReadPosition = Position(
      page: _activePage,
      surah: surahId,
      verse: ayahNumber,
      juz: _currentReadPosition?.juz ?? widget.startPosition?.juz ?? 1,
      surahNameId: info.name,
      surahNameArabic: info.arabicName,
    );
  }

  /// Menyimpan sesi baca berjalan ke endpoint pemilik sesi (jadwal personal
  /// atau porsi Khatam Bareng), lalu kembali setelah request selesai.
  void _saveSession(BuildContext context) {
    final start = widget.startPosition;
    if (!_mushafSession.canSave || start == null) return;

    if (_secondsElapsed < ReadingSessionController.minSessionSeconds) {
      QfMiniToast.show(
        context,
        'Simpan sesi butuh minimal 1 menit membaca.',
        icon: LucideIcons.clock,
      );
      return;
    }

    final lastRead = _lastReadPosition?.page == _activePage
        ? _lastReadPosition
        : null;
    final end =
        lastRead ??
        _currentReadPosition ??
        _enrichPosition(widget.endPosition ?? start);
    if (!_isAfterSessionStart(end.surah, end.verse)) return;

    final now = DateTime.now();
    setState(() => _isSavingSession = true);
    if (_mushafSession is GroupMushafSession) QfLoadingDialog.show(context);
    _mushafSession.save(
      SaveContext(
        start: _enrichPosition(start, fallbackJuz: end.juz),
        end: end,
        startedAt: ReadingSessionStartTime.startedAtFrom(
          now: now,
          secondsElapsed: _secondsElapsed,
        ),
        endedAt: now,
        durationSeconds: _secondsElapsed,
      ),
    );
  }

  /// Menjalankan alur tuntas sesi: personal lewat refleksi + emoji, grup
  /// langsung disimpan (relay tidak punya endpoint completion).
  Future<void> _startCompletion(BuildContext context) async {
    final start = widget.startPosition;
    if (!_mushafSession.canSave || start == null) return;

    final now = DateTime.now();
    final end = _enrichPosition(widget.endPosition ?? start);

    // Grup tidak punya alur completion: menuntaskan = menyimpan sesi, dan
    // halaman ditutup oleh listener setelah server mengonfirmasi.
    if (_mushafSession is GroupMushafSession) {
      setState(() => _isSavingSession = true);
      QfLoadingDialog.show(context);
    }

    await _mushafSession.complete(
      context,
      SaveContext(
        start: _enrichPosition(start, fallbackJuz: end.juz),
        end: end,
        startedAt: ReadingSessionStartTime.startedAtFrom(
          now: now,
          secondsElapsed: _secondsElapsed,
        ),
        endedAt: now,
        durationSeconds: _secondsElapsed,
      ),
    );
  }

  Future<void> _handleBack() async {
    final hasSession = _isTimerRunning || _secondsElapsed > 0;
    if (!hasSession) {
      if (mounted) context.pop();
      return;
    }

    final confirm = await _showExitConfirmDialog();
    if (!mounted) return;
    if (confirm == true) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<SavedVersesBloc>().state;
    final session = _mushafSession;

    // Sesi grup menyimpan lewat `GroupReadingSessionBloc`; status layarnya
    // (loading, snackbar error, lalu pop) pun dilayani bloc itu. Sesi personal
    // tetap memakai `TodayScheduleBloc` beserta alur completion-nya.
    if (session is GroupMushafSession) {
      return BlocProvider.value(
        value: session.bloc,
        child: BlocListener<GroupReadingSessionBloc, GroupReadingSessionState>(
          listener: (context, state) {
            if (state is GroupReadingSessionSaved) {
              QfLoadingDialog.hide(context);
              session.popAfterSaved(context);
            } else if (state is GroupReadingSessionError) {
              QfLoadingDialog.hide(context);
              session.clearSaving();
              if (mounted) setState(() => _isSavingSession = false);
              QfSnackBar.error(context, state.message);
            }
          },
          child: _buildShell(saved),
        ),
      );
    }

    return BlocProvider.value(
      value: _todayScheduleBloc,
      child: BlocListener<TodayScheduleBloc, TodayScheduleState>(
        listener: (context, state) {
          if (state is TodayScheduleSaving && _isSavingSession) {
            QfLoadingDialog.show(context);
          } else if (state is TodayScheduleSessionSaved) {
            QfLoadingDialog.hide(context);
            if (_isSavingSession) {
              _isSavingSession = false;
              if (context.mounted) context.pop();
            }
          } else if (state is TodayScheduleSessionSaveError) {
            QfLoadingDialog.hide(context);
            _isSavingSession = false;
            QfSnackBar.error(context, state.message);
          } else if (state is TodayScheduleLoading && _isSubmitting) {
            QfLoadingDialog.show(context);
          } else if (state is TodayScheduleCompleteSuccess) {
            if (_isSubmitting) _isSubmitting = false;
            QfLoadingDialog.hide(context);
            _completionPolicy.finishSession(
              context,
              state.result,
              selectedFeelingEmoji: _selectedFeelingEmoji,
            );
          } else if (state is TodayScheduleError) {
            if (_isSubmitting) setState(() => _isSubmitting = false);
            QfLoadingDialog.hide(context);
            QfSnackBar.error(context, state.message);
          }
        },
        child: _buildShell(saved),
      ),
    );
  }

  Widget _buildShell(SavedVersesState saved) {
    final settingsState = context.read<SettingsBloc>().state;
    final recitationId = settingsState is SettingsLoaded
        ? settingsState.settings.recitationId
        : 7;
    final showTajweed = settingsState is SettingsLoaded
        ? settingsState.settings.showTajweed
        : false;

    return QfMushafShell(
      key: _shellKey,
      initialPage: widget.initialPage,
      maxPage: (widget.endPosition?.page ?? 0) > 0
          ? widget.endPosition!.page
          : widget.initialPage,
      minPage: widget.startPosition?.page ?? widget.initialPage,
      targetEndPosition: widget.endPosition,
      recitationId: recitationId,
      showTajweed: showTajweed,
      favoriteAyahsBySurah: saved.favoritesBySurah,
      bookmarkedAyahsBySurah: saved.bookmarksBySurah,
      onUserInteraction: _dismissOverlay,
      onAyahTap: _showAyahSheet,
      onAyahFavoriteToggle: _isGuest
          ? null
          : (surahId, ayahNumber) => context.toggleAyahFavorite(
              surahNumber: surahId,
              verseNumber: ayahNumber,
            ),
      startVerseKey: widget.startPosition == null
          ? null
          : '${widget.startPosition!.surah}:${widget.startPosition!.verse}',
      highlightStartVerse: _highlightStart,
      sessionStartPosition: widget.startPosition,
      onAudioPlayingChanged: _handleAudioPlayingChanged,
      belowTargetAction: !_mushafSession.canSave
          ? null
          : QfButton(
              variant: QfButtonVariant.dark,
              size: QfButtonSize.md,
              label: widget.isGroupSession
                  ? 'Selesaikan sesi'
                  : 'Selesaikan jadwal',
              icon: LucideIcons.check,
              onPressed: () => _startCompletion(context),
            ),
      onBack: _handleBack,
      onPageChanged: (page) {
        if (page != _activePage) {
          setState(() {
            _activePage = page;
            _lastReadPosition = null;
          });
        }
      },
      overlay: _showOverlay
          ? MushafGestureHintOverlay(onDismiss: _dismissOverlay)
          : null,
      headerBuilder: (context, info) {
        _updateReadPosition(info.page);
        _loadSavedStatuses(
          info.page?.surahsOnPage.map((surah) => surah.id) ?? const [],
        );
        final surah = info.page?.surahsOnPage.firstOrNull;
        return QfMushafHeader(
          surahName: surah?.nameSimple ?? '',
          surahNameArabic: surah?.nameArabic ?? '',
          pageNumber: info.page?.pageNumber ?? info.activePage,
          juzNumber: info.page?.juzNumber ?? 1,
          onTajweedInfoPressed: showTajweed
              ? () => context.push(TajweedInfoPage.path)
              : null,
          onPreferencesPressed: _openPreferences,
          timerText: _formatTimer(_secondsElapsed),
          isTimerRunning: _isTimerRunning,
          onToggleTimer: _toggleTimer,
          targetTitle: widget.targetTitle ?? widget.planTitle,
          onBackPressed: _handleBack,
        );
      },
    );
  }
}
