import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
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
import '../../../quran/domain/entities/position.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';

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

  /// ID jadwal plan, dipakai untuk integrasi simpan sesi.
  final String? scheduleId;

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
    this.startPosition,
    this.endPosition,
  });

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
  final Position? startPosition;
  final Position? endPosition;

  const _KhatamMushafView({
    required this.initialPage,
    this.planTitle,
    this.targetTitle,
    this.scheduleId,
    this.startPosition,
    this.endPosition,
  });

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

  /// Timer dijeda otomatis karena audio ayat diputar. Dipakai supaya timer
  /// hanya dilanjutkan kalau memang dijeda oleh audio.
  bool _timerPausedByAudio = false;

  final GlobalKey<QfMushafShellState> _shellKey =
      GlobalKey<QfMushafShellState>();

  late int _activePage;

  @override
  void initState() {
    super.initState();
    _activePage = widget.initialPage;
    _isGuest = getIt<AuthBloc>().state is! Authenticated;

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
    return QfNativeConfirmDialog.show(
      context: context,
      title: 'Keluar Sesi?',
      message:
          'Target hari ini: ${widget.targetTitle ?? widget.planTitle ?? 'Halaman $_activePage'}.\n\n'
          'Waktu baca ${_formatTimer(_secondsElapsed)} akan dihentikan dan '
          'posisi bacaan plan ini tidak tersimpan.',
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
      shell.playAyah('$surahId:$ayahNumber');
    }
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
    return _buildShell(saved);
  }

  Widget _buildShell(SavedVersesState saved) {
    final settingsState = context.read<SettingsBloc>().state;
    final recitationId = settingsState is SettingsLoaded
        ? settingsState.settings.recitationId
        : 7;

    return QfMushafShell(
      key: _shellKey,
      initialPage: widget.initialPage,
      maxPage: widget.endPosition?.page ?? 604,
      targetEndPosition: widget.endPosition,
      recitationId: recitationId,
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
      onAudioPlayingChanged: _handleAudioPlayingChanged,
      onBack: _handleBack,
      onPageChanged: (page) {
        if (page != _activePage) setState(() => _activePage = page);
      },
      overlay: _showOverlay
          ? MushafGestureHintOverlay(onDismiss: _dismissOverlay)
          : null,
      headerBuilder: (context, info) {
        _loadSavedStatuses(
          info.page?.surahsOnPage.map((surah) => surah.id) ?? const [],
        );
        final surah = info.page?.surahsOnPage.firstOrNull;
        return QfMushafHeader(
          surahName: surah?.nameSimple ?? '',
          surahNameArabic: surah?.nameArabic ?? '',
          pageNumber: info.page?.pageNumber ?? info.activePage,
          juzNumber: info.page?.juzNumber ?? 1,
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
