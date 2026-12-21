import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import '../../constants/feature_flags.dart';
import '../../localization/locale_cubit.dart';
import '../../../features/focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../features/haid/presentation/widgets/haid_quran_notice.dart';
import '../../../features/focus_lock/presentation/bloc/focus_lock_event.dart';
import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/bloc/auth_state.dart';
import '../../../features/quran/domain/entities/position.dart';
import '../../../features/khatam/presentation/pages/khatam_reader_header_delegate.dart';
import '../../../features/khatam/presentation/pages/khatam_reader_scroll_tracker.dart';
import '../../../features/khatam/presentation/pages/reading_session_controller.dart';
import '../../../features/quran/presentation/pages/quran_reader_header_delegate.dart';
import '../../../features/quran/presentation/pages/tajweed_info_page.dart';
import '../../../features/quran/domain/entities/schedule_verses.dart';
import '../../../features/quran/domain/entities/verse.dart';
import '../../../features/quran/domain/utils/surah_bismillah_helper.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_cubit.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_state.dart';
import '../../../features/quran/presentation/bloc/reader/reader_bloc.dart';
import '../../../features/quran/presentation/bloc/reader/reader_state.dart';
import '../../../features/read/presentation/bloc/reading_session_draft_bloc.dart';
import '../../../features/read/presentation/widgets/finish_target_button.dart';
import '../../../features/read/presentation/widgets/ready_to_read_sheet.dart';
import '../../../features/read/presentation/widgets/schedule_boundary_lock.dart';
import '../../../features/saved_verses/presentation/bloc/saved_verses_bloc.dart';
import '../../../features/saved_verses/presentation/bloc/saved_verses_event.dart';
import '../../../features/saved_verses/presentation/bloc/saved_verses_state.dart';
import '../../../features/saved_verses/presentation/widgets/add_bookmark_note_sheet.dart';
import '../../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../../features/settings/presentation/bloc/settings_state.dart';
import '../../../features/share_card/presentation/share_card_data.dart';
import '../../design_system/spacing.dart';
import '../../localization/app_language.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';
import '../../reader/reader_completion_policy.dart';
import '../../reader/reader_save_policy.dart';
import '../../reader/reader_verse_source.dart';
import '../../reader/reading_session_start_time.dart';
import '../../reader/save_context.dart';
import '../../router/app_router.dart';
import '../../router/params/tafsir_route_params.dart';
import '../qf_mini_toast.dart';
import '../qf_snack_bar.dart';
import '../qf_verse_card.dart';
import 'verse/qf_surah_bismillah_header.dart';
import 'verse/qf_verse_list_view.dart';

/// Reusable Quran reader shell.
///
/// Hosts ([KhatamReaderPage], [GroupReaderPage], [QuranReaderPage], ...) supply
/// a [ReaderVerseSource] describing how verses are loaded and — optionally — a
/// [ReadingSessionController], [ReaderSavePolicy], [ReaderCompletionPolicy],
/// and [FocusLockBloc] describing the per-feature behaviour around that data.
///
/// The shell owns the **UI only**: it builds the collapsing header, the verse
/// list, the timer/finish button, the "ready to read" sheet, scroll tracking,
/// lifecycle save, and back handling. It never imports any feature-specific
/// BLoC (TodayScheduleBloc, GroupReadingSessionBloc, ...) or repository.
class QfVerseReaderShell extends StatefulWidget {
  final ReaderVerseSource verseSource;

  /// Fallback title used before [ReaderBloc] emits [ReaderLoaded].
  final String title;

  /// Position to resume / scroll to once verses are loaded.
  final Position startPosition;

  /// `true` bila sesi ini **melanjutkan** bacaan yang sudah ada (mis. porsi grup
  /// dengan `resumeFrom`, §3.20.0). Mengubah judul & tombol "ready to read"
  /// sheet dari "Siap Membaca?" menjadi "Lanjutkan Sesi Membaca?".
  ///
  /// Ditentukan host dari fakta sesi (ada titik resume), bukan ditebak dari
  /// posisi ayat — supaya porsi yang kebetulan mulai di ayat pertama tidak
  /// salah dilabeli, dan resume yang jatuh di ayat pertama tetap benar.
  final bool isResuming;

  /// Optional boundary (e.g. the schedule's end position). Currently only
  /// informational; reserved for future boundary enforcement.
  final Position? endPosition;

  /// Whether focus-lock should engage once the session starts. When `false`
  /// (or when [focusLockBloc] is `null`) the shield is never touched.
  final bool initialFocusMode;

  /// `null` => free reader (no timer, no save, no finish button, no ready
  /// sheet). Non-null => full khatam-style session.
  final ReadingSessionController? session;

  /// Called on app pause / back / finish. `null` => nothing is persisted.
  final ReaderSavePolicy? savePolicy;

  /// Run after a save completes (e.g. FeelAfterReadOverlay). `null` => no
  /// completion flow.
  final ReaderCompletionPolicy? completionPolicy;

  /// Owns focus-lock dispatch. `null` => focus lock is a no-op.
  final FocusLockBloc? focusLockBloc;

  /// Custom back handler. When `null`, the shell calls `context.pop()`.
  final VoidCallback? onBack;

  /// Whether to enable audio features: per-verse play buttons, audio highlight,
  /// scroll-physics lock while playing, and auto-scroll to the active verse.
  /// Defaults to `false` so group hosts are unaffected.
  final bool enableAudio;

  /// Saat `true`, memutar satu ayat tidak berlanjut ke ayat berikutnya. Dipakai
  /// sesi khatam: audio hanya alat bantu, bukan mode mendengarkan.
  final bool singleVerseAudio;

  const QfVerseReaderShell({
    super.key,
    required this.verseSource,
    required this.title,
    this.startPosition = const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    this.isResuming = false,
    this.endPosition,
    this.initialFocusMode = false,
    this.session,
    this.savePolicy,
    this.completionPolicy,
    this.focusLockBloc,
    this.onBack,
    this.enableAudio = false,
    this.singleVerseAudio = false,
  });

  @override
  State<QfVerseReaderShell> createState() => _QfReaderShellState();

  /// Membungkus shell dengan [ReadingSessionDraftBloc]-nya sendiri, konsisten
  /// dengan `PhysicalTimerShell.create`.
  ///
  /// Host memakai factory ini (bukan constructor langsung) supaya persistensi
  /// draft sesi di-inject lewat `BlocProvider` di level widget — shell tidak
  /// pernah memanggil `getIt` di method UI. App reader saat ini belum melakukan
  /// persist/recovery draft, tapi provider disediakan untuk konsistensi pola dan
  /// siap dipakai bila recovery app reader dibutuhkan nanti.
  static Widget create({
    Key? key,
    required ReaderVerseSource verseSource,
    required String title,
    Position startPosition = const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    bool isResuming = false,
    Position? endPosition,
    bool initialFocusMode = false,
    ReadingSessionController? session,
    ReaderSavePolicy? savePolicy,
    ReaderCompletionPolicy? completionPolicy,
    FocusLockBloc? focusLockBloc,
    VoidCallback? onBack,
    bool enableAudio = false,
    bool singleVerseAudio = false,
  }) {
    return BlocProvider<ReadingSessionDraftBloc>(
      create: (_) => getIt<ReadingSessionDraftBloc>(),
      child: QfVerseReaderShell(
        key: key,
        verseSource: verseSource,
        title: title,
        startPosition: startPosition,
        isResuming: isResuming,
        endPosition: endPosition,
        initialFocusMode: initialFocusMode,
        session: session,
        savePolicy: savePolicy,
        completionPolicy: completionPolicy,
        focusLockBloc: focusLockBloc,
        onBack: onBack,
        enableAudio: enableAudio,
        singleVerseAudio: singleVerseAudio,
      ),
    );
  }
}

class _QfReaderShellState extends State<QfVerseReaderShell>
    with WidgetsBindingObserver {
  late final AutoScrollController _scrollController;
  late final Map<String, GlobalKey> _verseKeys;
  late final VerseScrollOptions _scrollOptions;
  late final VerseScrollTracker _scrollTracker;

  late bool _isFocusMode;

  /// Shield is only engaged for focus sessions. Prevents dispatching a release
  /// for a session that never locked anything in the first place.
  bool _focusLockApplied = false;

  bool _hasShownReadySheet = false;
  bool _hasAutoScrolled = false;

  /// Kata terakhir yang sudah dibawa ke dalam layar, dalam format
  /// `verseKey:wordPosition`. Mencegah gulir berulang di kata yang sama.
  String? _lastFollowedWord;

  /// Ayat terakhir yang sudah ditempatkan di awal pembacaannya.
  String? _lastPositionedVerse;

  /// Ayat yang sedang dianimasikan ke posisi awalnya. Mencegah laporan rect
  /// berikutnya memulai animasi tandingan di ayat yang sama.
  String? _positioningVerseKey;

  /// Ayat audio yang aktif pada build terakhir, dipakai memastikan animasi yang
  /// selesai belakangan tidak menggulir ke ayat yang sudah tidak aktif.
  String? _activeAudioVerseKey;

  /// Daftar ayat pada build terakhir, dipakai menjadwalkan ulang gulir saat
  /// ayat aktif berganti sebelum animasi sebelumnya selesai.
  List<Verse> _currentVerses = const [];

  /// Jam dinding saat layar ini hidup. Dipakai sebagai batas bawah jam mulai
  /// sesi: sesi tak mungkin dimulai sebelum halamannya ada, jadi bila jam
  /// perangkat mundur dan rekonstruksi `now - durasi` tergelincir ke belakang,
  /// ia ditarik maju ke sini (`docs/api-contract.md` §3.20.20).
  late final DateTime _openedAt;

  /// Cubit audio milik shell ini. Dibuat sekali (bukan tiap build) supaya
  /// langganan stream tidak menumpuk dan bisa dihentikan saat halaman ditutup.
  late final QuranAudioCubit _audioCubit;

  /// `true` selama layar preferensi terbuka, supaya henti-audio tidak
  /// melanjutkan timer sesi di belakang layar pengaturan.
  bool _isPreferencesOpen = false;

  @override
  void initState() {
    super.initState();
    _isFocusMode = widget.initialFocusMode;
    _openedAt = DateTime.now();
    _audioCubit = getIt<QuranAudioCubit>();

    _scrollController = AutoScrollController();
    _verseKeys = {};
    _scrollOptions = VerseScrollOptions(verseKeys: _verseKeys);
    _scrollTracker = VerseScrollTracker(options: _scrollOptions);

    widget.session?.addListener(_onSessionChanged);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeShowHaidQuranNotice(context);
    });
  }

  @override
  void dispose() {
    // Reading sessions end when this page is disposed — via the back button or
    // after the finish target. Releasing the shield here avoids duplicating
    // the release on every exit path.
    _releaseFocusLock();
    WidgetsBinding.instance.removeObserver(this);
    widget.session?.removeListener(_onSessionChanged);
    _audioCubit.stop();
    _audioCubit.close();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  // -------------------------------------------------------------------------
  // Lifecycle / save
  // -------------------------------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Shield survives force-quit and reboot, so its state is reconciled
      // against the session that is still running when the app returns.
      widget.focusLockBloc?.add(
        FocusLockReconcileRequested(hasActiveSession: _focusLockApplied),
      );
    }
  }

  Future<void> _saveViaPolicy() async {
    final session = widget.session;
    final policy = widget.savePolicy;
    if (session == null || policy == null) return;
    await policy.save(_buildSaveContext(session));
  }

  SaveContext _buildSaveContext(ReadingSessionController session) {
    return ReadingSessionStartTime.build(
      now: DateTime.now(),
      secondsElapsed: session.secondsElapsed,
      earliestPossible: _openedAt,
      assemble: (startedAt, endedAt) => SaveContext(
        start: session.startPosition,
        end: session.currentPosition,
        startedAt: startedAt,
        endedAt: endedAt,
        durationSeconds: session.secondsElapsed,
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Focus lock
  // -------------------------------------------------------------------------

  /// Engages the shield only for focus sessions. Non-focus sessions never lock
  /// other apps.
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

  // -------------------------------------------------------------------------
  // Scroll tracking
  // -------------------------------------------------------------------------

  void _onScrollNotification(List<Verse> verses, ScrollMetrics metrics) {
    final session = widget.session;
    if (verses.isEmpty || session == null || !session.isStarted) return;

    final statusBarHeight = MediaQuery.paddingOf(context).top;
    final headerHeight = statusBarHeight + kToolbarHeight + 8;

    final result = _scrollTracker.evaluate(
      context: context,
      verses: verses,
      currentPosition: session.currentPosition,
      progressFraction: session.progressFraction,
      headerHeight: headerHeight,
      isAtBottom: metrics.pixels > 0 && metrics.extentAfter <= 24.0,
    );

    if (result != null) {
      session.updatePosition(result.position, result.progress);
    }
  }

  /// Fetches more verses once the user approaches the bottom of the list.
  void _maybeLoadMore(BuildContext context, ReaderLoaded state) {
    final event = widget.verseSource.buildLoadMoreEvent(state);
    if (event == null) return;
    if (state.isLoadingMore || !state.hasNextPage) return;
    context.read<ReaderBloc>().add(event);
  }

  /// Menyambung playlist audio dengan ayat halaman berikutnya yang sudah
  /// dimuat, supaya pemutaran tidak berhenti di ayat terakhir halaman lama.
  /// Mode satu ayat sengaja tidak disambung.
  void _syncAudioPlaylist(List<Verse> verses) {
    if (widget.singleVerseAudio) return;
    final playlist = _audioCubit.state.playlist;
    if (playlist.isEmpty) return;
    final playlistIds = playlist.map((v) => v.id).toSet();
    if (verses.every((v) => playlistIds.contains(v.id))) return;
    _audioCubit.appendVerses(verses);
  }

  /// Meminta halaman berikutnya saat ayat yang diputar mendekati ayat terakhir
  /// yang sudah dimuat. Playlist audio hanya bisa disambung kalau halamannya
  /// lebih dulu ada, jadi permintaan tidak boleh menunggu gulir pengguna.
  void _prefetchAheadOfAudio(
    BuildContext context,
    QuranAudioState audioState,
    ReaderState readerState,
  ) {
    final activeVerseKey = audioState.activeVerse?.verseKey;
    if (activeVerseKey == null || readerState is! ReaderLoaded) return;
    final index = readerState.verses.indexWhere(
      (v) => v.verseKey == activeVerseKey,
    );
    if (index >= 0 && index >= readerState.verses.length - 5) {
      _maybeLoadMore(context, readerState);
    }
  }

  // -------------------------------------------------------------------------
  // Auto-scroll to the initial / resume position
  // -------------------------------------------------------------------------

  void _maybeAutoScrollToStart(List<Verse> verses) {
    if (_hasAutoScrolled) return;
    final targetIndex = _findInitialVerseIndex(verses, widget.startPosition);
    if (targetIndex <= 0) return;
    _hasAutoScrolled = true;
    _scrollToInitialVerse(verses, targetIndex);
  }

  /// Menempatkan awal ayat aktif di paling atas area baca (di bawah header).
  ///
  /// Posisi dihitung ulang dari render box ayat (bukan rect laporan lama) dan
  /// diulang setelah animasi selesai sampai benar-benar sejajar. Ayat panjang
  /// yang lebih tinggi dari layar butuh beberapa kali gulir; tanpa pemeriksaan
  /// ulang, gulir berhenti di akhir ayat dan fokus tidak pindah ke ayat
  /// berikutnya.
  void _ensureActiveVersePosition(String verseKey, Rect reportedRect) {
    if (_lastPositionedVerse == verseKey) return;
    _positionActiveVerse(verseKey, reportedRect, 0);
  }

  void _positionActiveVerse(String verseKey, Rect reportedRect, int attempt) {
    if (!mounted || _lastPositionedVerse == verseKey) return;
    if (_activeAudioVerseKey != verseKey) return;
    if (!_scrollController.hasClients) return;
    if (_positioningVerseKey == verseKey) return;

    final currentRect = _renderedVerseRect(verseKey) ?? reportedRect;
    final media = MediaQuery.of(context);
    final headerBottom =
        (_isFocusMode ? 8.0 : media.padding.top) + kToolbarHeight;
    final desiredTop = headerBottom + 8.0;
    final delta = currentRect.top - desiredTop;

    if (delta.abs() < 1.0) {
      _lastPositionedVerse = verseKey;
      return;
    }

    final position = _scrollController.position;
    final target = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final distance = (target - position.pixels).abs();
    if (distance < 1.0) {
      if (attempt >= 3) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _positionActiveVerse(verseKey, currentRect, attempt + 1);
      });
      return;
    }

    _positioningVerseKey = verseKey;
    _scrollController
        .animateTo(
          target,
          duration: Duration(
            milliseconds: (distance * 1.0).clamp(350.0, 800.0).round(),
          ),
          curve: Curves.easeInOutCubic,
        )
        .whenComplete(() {
          if (_positioningVerseKey == verseKey) _positioningVerseKey = null;
          if (!mounted) return;
          final currentKey = _activeAudioVerseKey;
          if (currentKey != null && currentKey != verseKey) {
            _ensureActiveVerseBuilt(currentKey, _currentVerses);
            return;
          }
          if (attempt >= 6) return;
          _positionActiveVerse(verseKey, currentRect, attempt + 1);
        });
  }

  /// Memastikan kartu ayat aktif sudah terbangun di dalam SliverList.
  ///
  /// Ayat panjang (terutama dengan terjemahan panjang) bisa mendorong kartu
  /// ayat berikutnya keluar dari cacheExtent, sehingga tidak ada reporter rect
  /// yang memicu penempatan posisi. Untuk kasus itu reader melompat ke indeks
  /// ayat lewat [AutoScrollController], lalu menyerahkan perataan akhir ke
  /// [_positionActiveVerse].
  void _ensureActiveVerseBuilt(String verseKey, List<Verse> verses) {
    if (!mounted || _lastPositionedVerse == verseKey) return;
    if (_renderedVerseRect(verseKey) != null) return;
    if (_positioningVerseKey != null || _scrollController.isAutoScrolling) {
      return;
    }

    final index = verses.indexWhere((verse) => verse.verseKey == verseKey);
    if (index < 0) return;

    _positioningVerseKey = verseKey;
    _scrollController
        .scrollToIndex(
          index,
          preferPosition: AutoScrollPosition.begin,
          duration: const Duration(milliseconds: 350),
        )
        .catchError((Object _) {})
        .whenComplete(() {
          if (_positioningVerseKey == verseKey) _positioningVerseKey = null;
          if (!mounted) return;
          final currentKey = _activeAudioVerseKey;
          if (currentKey != null && currentKey != verseKey) {
            _ensureActiveVerseBuilt(currentKey, _currentVerses);
            return;
          }
          final rect = _renderedVerseRect(verseKey);
          if (rect != null) _positionActiveVerse(verseKey, rect, 0);
        });
  }

  /// Rect render box ayat saat ini; `null` bila kartunya belum terpasang.
  Rect? _renderedVerseRect(String verseKey) {
    final context = _verseKeys[verseKey]?.currentContext;
    final box = context?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Membawa kata yang sedang diputar kembali ke garis baca di bagian atas
  /// layar. Setiap kali kata melewati garis itu, teks naik satu baris dengan
  /// animasi pendek — jadi ayat panjang tergulir pelan mengikuti bacaan dan
  /// ayat berikutnya tidak melompat dari dasar layar.
  ///
  /// Hanya bergerak sekali per kata; kalau kata berikutnya masih di atas garis,
  /// tidak ada gulir.
  void _ensureActiveWordVisible(String anchor, Rect rect) {
    if (_positioningVerseKey != null) return;
    if (_lastFollowedWord == anchor) return;
    if (!_scrollController.hasClients) return;

    final media = MediaQuery.of(context);
    final headerBottom =
        (_isFocusMode ? 8.0 : media.padding.top) + kToolbarHeight;
    final viewportBottom = media.size.height - media.padding.bottom;
    final readingLine = headerBottom + (viewportBottom - headerBottom) * 0.32;

    if (rect.bottom <= readingLine) return;

    final delta = rect.bottom - readingLine;
    final position = _scrollController.position;
    final target = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final distance = (target - position.pixels).abs();
    if (distance < 1.0) return;

    _lastFollowedWord = anchor;
    _scrollController.animateTo(
      target,
      duration: Duration(
        milliseconds: (distance * 1.1).clamp(180.0, 420.0).round(),
      ),
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToInitialVerse(List<Verse> verses, int targetIndex) {
    if (verses.isEmpty || targetIndex <= 0) return;

    void performScroll() {
      if (!mounted) return;
      _scrollOptions.isAutoScrolling = true;

      void finishAutoScroll() {
        if (!mounted) return;
        final activeVerse = verses[targetIndex];
        widget.session?.updatePosition(
          activeVerse.toReadingPosition(),
          widget.session?.progressFraction ?? 0.0,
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

  /// Finds the index in [verses] that best matches [startPosition].
  ///
  /// Falls through several strategies in order of precision:
  /// 1. exact surah + verse match
  /// 2. same surah, first verse >= target verse
  /// 3. first verse of the next surah >= target surah
  /// 4. first verse overall >= target verse
  /// 5. index 0
  int _findInitialVerseIndex(List<Verse> verses, Position startPosition) {
    if (verses.isEmpty) return 0;

    final targetSurah = startPosition.surah;
    final targetVerse = startPosition.verse;

    if (targetSurah > 0 && targetVerse > 0) {
      final exactIndex = verses.indexWhere(
        (v) => v.surahNumber == targetSurah && v.verseNumber == targetVerse,
      );
      if (exactIndex != -1) return exactIndex;

      final surahVerseIndex = verses.indexWhere(
        (v) => v.surahNumber == targetSurah && v.verseNumber >= targetVerse,
      );
      if (surahVerseIndex != -1) return surahVerseIndex;

      final surahIndex = verses.indexWhere((v) => v.surahNumber >= targetSurah);
      if (surahIndex != -1) return surahIndex;
    }

    final verseIndex = verses.indexWhere((v) => v.verseNumber >= targetVerse);
    if (verseIndex != -1) return verseIndex;

    return 0;
  }

  // -------------------------------------------------------------------------
  // Ready-to-read sheet (session only)
  // -------------------------------------------------------------------------

  void _checkAndShowReadySheet(BuildContext context, ReaderLoaded state) {
    final session = widget.session;
    if (session == null || _hasShownReadySheet) return;
    if (state.verses.isEmpty) return;

    _hasShownReadySheet = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final verses = state.verses;
      final last = verses.last;
      final targetIndex = _findInitialVerseIndex(verses, widget.startPosition);
      // Host yang tahu pasti apakah ini sesi lanjutan (mis. porsi grup dengan
      // `resumeFrom`). Bila host tidak menyatakannya, jatuh ke deteksi lama
      // (posisi awal di ayat > pertama) agar sesi personal tetap sama.
      final isResume = widget.isResuming || targetIndex > 0;
      final validIndex = targetIndex >= 0 ? targetIndex : 0;
      final remainingCount = verses.length - validIndex;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => ReadyToReadSheet(
          title: state.title,
          totalVerses: verses.length,
          isKhatamMode: true,
          isResume: isResume,
          startVerse: widget.startPosition.verse,
          endVerse: last.verseNumber,
          remainingVerses: remainingCount,
          onStart: () => _onReadyToStart(verses, validIndex),
        ),
      );
    });
  }

  void _onReadyToStart(List<Verse> verses, int validIndex) {
    final activeVerse = verses[validIndex];
    final initialPosition = activeVerse.toReadingPosition();
    final initialProgress = ((validIndex + 1) / verses.length).clamp(0.0, 1.0);

    widget.session?.start(initialPosition, initialProgress);
    _scrollOptions.isStarted = true;
    _scrollTracker.reset();
    _scrollToInitialVerse(verses, validIndex);
    _applyFocusLock();
  }

  // -------------------------------------------------------------------------
  // Finish target / back navigation
  // -------------------------------------------------------------------------

  Future<void> _onFinishTargetPressed(
    BuildContext context,
    List<Verse> verses,
  ) async {
    final session = widget.session;
    if (session == null) return;

    // "Selesai" berarti seluruh porsi tuntas: posisi akhir dipaksa ke ayat
    // terakhir porsi, bukan ayat yang terakhir menyentuh garis baca.
    if (verses.isNotEmpty) {
      session.updatePosition(verses.last.toReadingPosition(), 1.0);
    }

    // Persist before completion so the saved snapshot reflects the session.
    session.saveSilently(force: true);
    await _saveViaPolicy();
    if (!mounted) return;

    if (!context.mounted) return;

    final policy = widget.completionPolicy;
    if (policy != null) {
      // Hasil (submit vs batal) tidak dipakai di app reader: sesi sudah di-save
      // di atas, dan timer `ReadingSessionController` berjalan terus.
      await policy.complete(context, _buildSaveContext(session));
    }
  }

  /// Membuka preferensi dari pembaca. Audio dihentikan lebih dulu supaya tidak
  /// terus berputar di belakang layar pengaturan. Pada sesi baca, timer dijeda
  /// selama layar terbuka lalu dilanjutkan saat kembali — dengan toast yang
  /// sama seperti perilaku audio. Mode dan qari dikunci selama membaca.
  Future<void> _openPreferences() async {
    final session = widget.session;
    final hasTimer = session != null && session.isStarted;

    _isPreferencesOpen = true;
    _audioCubit.stop();
    if (hasTimer) {
      session.pauseTimer();
      QfMiniToast.show(
        context,
        context.l10n.coreTimerPausedPreferences,
        icon: LucideIcons.pause,
      );
    }

    await context.push('${AppRouter.readerPreferencesPath}?lockMode=true');
    if (!mounted) return;

    _isPreferencesOpen = false;
    if (hasTimer) {
      session.resumeTimer();
      QfMiniToast.show(
        context,
        context.l10n.coreTimerResumed,
        icon: LucideIcons.play,
        accent: true,
      );
    }
  }

  Future<void> _onBack() async {
    // Bila host menyediakan callback [onBack], host yang bertanggung jawab
    // penuh atas flow keluar — termasuk dialog konfirmasi, save, dan pop.
    // Shell tidak boleh menyimpan lebih dulu karena host mungkin membatalkan.
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }

    // Default: save silently lalu pop.
    widget.session?.saveSilently();
    await _saveViaPolicy();
    if (!mounted) return;

    context.pop();
  }

  void _onStopAudio() {
    _audioCubit.stop();
  }

  // -------------------------------------------------------------------------
  // Saved-verse interactions
  // -------------------------------------------------------------------------

  /// Membuka layar kartu bagikan untuk satu ayat dari daftar.
  void _onShareVerse(BuildContext context, Verse verse) {
    _audioCubit.stop();
    final surahNumber = verse.surahNumber > 0
        ? verse.surahNumber
        : widget.startPosition.surah;
    context.push(
      AppRouter.shareCardPath,
      extra: ShareCardVerseData.fromVerse(
        surahName: verse.surahName ?? widget.verseSource.title,
        surahNameArabic:
            verse.surahNameArabic ?? widget.startPosition.surahNameArabic,
        surahNumber: '$surahNumber',
        verseLabel: '${verse.verseNumber}',
        arabicText: verse.textForFont('uthmanic'),
        arabicTextIndopak: verse.textIndopak ?? '',
        translation: verse.translationIndo(_activeLanguage(context)),
        positionLabel: context.l10n.coreJuzLabel(verse.juzNumber),
      ),
    );
  }

  void _onFavoriteVerse(BuildContext context, Verse verse) {
    final surahNum = verse.surahNumber > 0
        ? verse.surahNumber
        : widget.startPosition.surah;
    context.read<SavedVersesBloc>().add(
      ToggleFavoriteVerseEvent(
        surahNumber: surahNum,
        verseNumber: verse.verseNumber,
      ),
    );
  }

  void _onBookmarkVerse(
    BuildContext context,
    Verse verse,
    SavedVersesState savedState,
  ) {
    final surahNum = verse.surahNumber > 0
        ? verse.surahNumber
        : widget.startPosition.surah;
    final isBookmarked = savedState.currentSurahBookmarks.contains(
      verse.verseNumber,
    );

    if (isBookmarked) {
      context.read<SavedVersesBloc>().add(
        RemoveBookmarkVerseEvent(
          surahNumber: surahNum,
          verseNumber: verse.verseNumber,
        ),
      );
      QfSnackBar.success(context, context.l10n.coreBookmarkRemoved);
    } else {
      AddBookmarkNoteSheet.show(
        context,
        surahNumber: surahNum,
        surahName: widget.verseSource.title,
        verseNumber: verse.verseNumber,
        onSave: (note) {
          context.read<SavedVersesBloc>().add(
            CreateBookmarkVerseEvent(
              surahNumber: surahNum,
              verseNumber: verse.verseNumber,
              note: note,
            ),
          );
          QfSnackBar.success(context, context.l10n.coreBookmarkSaved);
        },
      );
    }
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    // Guest tidak boleh menyentuh bookmark/favorit (endpoint butuh auth).
    // Cukup jangan muat status saved-verse; callback-nya dibuat null di
    // `_buildView` sehingga ikon bookmark & favorit tidak dirender.
    final isGuest = context.read<AuthBloc>().state is! Authenticated;

    return MultiBlocProvider(
      providers: [
        BlocProvider<ReaderBloc>(
          create: (_) => getIt<ReaderBloc>()
            ..add(
              widget.verseSource.buildLoadEvent(
                language: context.read<LocaleCubit>().state.code,
              ),
            ),
        ),
        BlocProvider<SavedVersesBloc>(
          create: (_) {
            final bloc = getIt<SavedVersesBloc>();
            if (!isGuest) {
              bloc.add(LoadSurahSavedStatusEvent(widget.startPosition.surah));
            }
            return bloc;
          },
        ),
        BlocProvider<QuranAudioCubit>.value(value: _audioCubit),
      ],
      child: Builder(
        builder: (blocContext) => _buildView(blocContext, isGuest: isGuest),
      ),
    );
  }

  Widget _buildView(BuildContext blocContext, {required bool isGuest}) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return MultiBlocListener(
      listeners: [
        BlocListener<ReaderBloc, ReaderState>(
          listener: (context, state) {
            if (state is ReaderLoaded && state.verses.isNotEmpty) {
              _maybeAutoScrollToStart(state.verses);
              _checkAndShowReadySheet(blocContext, state);
              _syncAudioPlaylist(state.verses);
            }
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
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            top: false,
            child: _isFocusMode
                ? AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SystemUiOverlayStyle.light,
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.only(
                            top: statusBarHeight + 6,
                            bottom: 8,
                          ),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                colors.planSurfaceStart,
                                colors.planSurfaceEnd,
                              ],
                            ),
                            border: Border(
                              bottom: BorderSide(
                                color: colors.planSurfaceBorder,
                                width: 1.0,
                              ),
                            ),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  LucideIcons.lock,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  context.l10n.coreFocusModeActiveBanner,
                                  style: typography.caption.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                    fontSize: 10.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: _buildReaderContent(blocContext, isGuest),
                        ),
                      ],
                    ),
                  )
                : _buildReaderContent(blocContext, isGuest),
          ),
        ),
      ),
    );
  }

  Widget _buildReaderContent(BuildContext blocContext, bool isGuest) {
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return BlocBuilder<ReaderBloc, ReaderState>(
      builder: (context, state) {
        final title = (state is ReaderLoaded) ? state.title : widget.title;
        final verses = (state is ReaderLoaded) ? state.verses : <Verse>[];
        final nextVerse = (state is ReaderLoaded) ? state.nextVerse : null;
        final totalCount = verses.isNotEmpty ? verses.length : 30;
        final session = widget.session;
        final currentVerse = session?.currentPosition.verse ?? 1;
        final progressFraction =
            session?.progressFraction.clamp(0.0, 1.0) ?? 0.0;
        final isLoading = state is ReaderLoading;
        final isLoadingMore = state is ReaderLoaded && state.isLoadingMore;
        final errorMessage = (state is ReaderError) ? state.message : null;

        if (!widget.enableAudio) {
          return _buildScrollContent(
            blocContext,
            context,
            state: state,
            title: title,
            verses: verses,
            nextVerse: nextVerse,
            totalCount: totalCount,
            currentVerse: currentVerse,
            progressFraction: progressFraction,
            isLoading: isLoading,
            isLoadingMore: isLoadingMore,
            errorMessage: errorMessage,
            statusBarHeight: statusBarHeight,
            session: session,
            hasActiveAudio: false,
            activeVerseKey: null,
            activeWordPosition: null,
            isPlaying: false,
            onPlayVerse: null,
            physics: null,
            isGuest: isGuest,
          );
        }

        // Audio-enabled path: lock scroll physics while playing. Mengikuti
        // kata aktif ditangani `_ensureActiveWordVisible`, jadi tidak ada lagi
        // lompatan ke awal ayat setiap kali ayat berganti.
        //
        // Timer sesi berhenti selama audio diputar: waktu mendengarkan bukan
        // waktu membaca.
        return BlocListener<QuranAudioCubit, QuranAudioState>(
          listenWhen: (previous, current) =>
              previous.isPlaying != current.isPlaying ||
              previous.activeVerse?.verseKey != current.activeVerse?.verseKey ||
              previous.errorMessage != current.errorMessage,
          listener: (context, audioState) {
            if (audioState.errorMessage != null) {
              QfMiniToast.show(
                context,
                context.l10n.quranAudioPlaybackFailed,
                icon: LucideIcons.alertCircle,
              );
              return;
            }
            _prefetchAheadOfAudio(blocContext, audioState, state);
            final activeVerse = audioState.activeVerse;
            if (activeVerse != null && state is ReaderLoaded) {
              _activeAudioVerseKey = activeVerse.verseKey;
              _ensureActiveVerseBuilt(activeVerse.verseKey, state.verses);
            }
            final session = widget.session;
            if (session == null || _isPreferencesOpen) return;

            if (audioState.isPlaying) {
              if (!session.isTimerPaused) {
                session.pauseTimer();
                QfMiniToast.show(
                  context,
                  context.l10n.coreTimerPausedAudio,
                  icon: LucideIcons.pause,
                );
              }
            } else if (session.isTimerPaused) {
              session.resumeTimer();
              QfMiniToast.show(
                context,
                context.l10n.coreTimerResumed,
                icon: LucideIcons.play,
                accent: true,
              );
            }
          },
          child: BlocBuilder<QuranAudioCubit, QuranAudioState>(
            builder: (context, audioState) {
              final activeVerseKey = audioState.activeVerse?.verseKey;
              final activeWordPos = audioState.activeWordPosition;
              final isPlaying = audioState.isPlaying;
              final hasActiveAudio = audioState.hasActiveAudio;
              final audioCubit = context.read<QuranAudioCubit>();

              _activeAudioVerseKey = activeVerseKey;

              return _buildScrollContent(
                blocContext,
                context,
                state: state,
                title: title,
                verses: verses,
                nextVerse: nextVerse,
                totalCount: totalCount,
                currentVerse: currentVerse,
                progressFraction: progressFraction,
                isLoading: isLoading,
                isLoadingMore: isLoadingMore,
                errorMessage: errorMessage,
                statusBarHeight: statusBarHeight,
                session: session,
                hasActiveAudio: hasActiveAudio,
                activeVerseKey: activeVerseKey,
                activeWordPosition: activeWordPos,
                isPlaying: isPlaying,
                onPlayVerse: verses.isEmpty
                    ? null
                    : (v) {
                        _lastFollowedWord = null;
                        _lastPositionedVerse = null;
                        _positioningVerseKey = null;

                        // Tap pada ayat yang sedang aktif langsung menghentikan
                        // audio — tidak ada pause, supaya state bersih.
                        if (activeVerseKey == v.verseKey) {
                          audioCubit.stop();
                          return;
                        }

                        if (widget.singleVerseAudio) {
                          audioCubit.playVerses([v]);
                          return;
                        }

                        final targetIndex = verses.indexOf(v);
                        audioCubit.playVerses(
                          verses,
                          initialIndex: targetIndex >= 0 ? targetIndex : 0,
                        );
                      },
                physics: hasActiveAudio
                    ? const NeverScrollableScrollPhysics()
                    : const AlwaysScrollableScrollPhysics(),
                onActiveWordRect:
                    activeVerseKey == null || activeWordPos == null
                    ? null
                    : (rect) => _ensureActiveWordVisible(
                        '$activeVerseKey:$activeWordPos',
                        rect,
                      ),
                onActiveVerseRect: activeVerseKey == null
                    ? null
                    : (rect) =>
                          _ensureActiveVersePosition(activeVerseKey, rect),
                audioPosition: audioState.position,
                isGuest: isGuest,
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildScrollContent(
    BuildContext blocContext,
    BuildContext context, {
    required ReaderState state,
    required String title,
    required List<Verse> verses,
    required NextVerse? nextVerse,
    required int totalCount,
    required int currentVerse,
    required double progressFraction,
    required bool isLoading,
    required bool isLoadingMore,
    required String? errorMessage,
    required double statusBarHeight,
    required ReadingSessionController? session,
    required bool hasActiveAudio,
    required String? activeVerseKey,
    required int? activeWordPosition,
    required bool isPlaying,
    required ValueChanged<Verse>? onPlayVerse,
    required ScrollPhysics? physics,
    required bool isGuest,
    ValueChanged<Rect>? onActiveWordRect,
    ValueChanged<Rect>? onActiveVerseRect,
    Duration audioPosition = Duration.zero,
  }) {
    _currentVerses = verses;
    final (showTajweed, recitationId) = context
        .select<SettingsBloc, (bool, int)>((bloc) {
          final state = bloc.state;
          if (state is SettingsLoaded) {
            return (state.settings.showTajweed, state.settings.recitationId);
          }
          return (false, 7);
        });
    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        _onScrollNotification(verses, scrollInfo.metrics);
        if (scrollInfo is ScrollUpdateNotification && state is ReaderLoaded) {
          final metrics = scrollInfo.metrics;
          final prefetchThreshold = metrics.viewportDimension * 2.5;
          if (metrics.extentAfter < prefetchThreshold) {
            _maybeLoadMore(blocContext, state);
          }
        }
        return false;
      },
      child: CustomScrollView(
        controller: _scrollController,
        physics: physics,
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: (session != null)
                ? KhatamReaderHeaderDelegate(
                    surahName: title,
                    isFocusMode: _isFocusMode,
                    statusBarHeight: _isFocusMode ? 8 : statusBarHeight,
                    timerText: session.formattedTimer,
                    isTimerPaused: session.isTimerPaused,
                    currentVerseNumber: currentVerse,
                    totalVersesCount: totalCount,
                    progressFraction: progressFraction,
                    onBackPressed: _onBack,
                    onPreferencesPressed: _openPreferences,
                    onTajweedInfoPressed: showTajweed
                        ? () => context.push(TajweedInfoPage.path)
                        : null,
                    isAudioPlaying: isPlaying,
                    reciterId: recitationId,
                    onAudioTap: _onStopAudio,
                  )
                : QuranReaderHeaderDelegate(
                    surahName: title,
                    statusBarHeight: _isFocusMode ? 8 : statusBarHeight,
                    onBackPressed: _onBack,
                    onPreferencesPressed: widget.enableAudio
                        ? _openPreferences
                        : null,
                    onTajweedInfoPressed: showTajweed
                        ? () => context.push(TajweedInfoPage.path)
                        : null,
                    isAudioPlaying: isPlaying,
                    reciterId: recitationId,
                    onAudioTap: _onStopAudio,
                  ),
          ),
          BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, settingsState) {
              final settings = (settingsState is SettingsLoaded)
                  ? settingsState.settings
                  : null;
              final showTajweed = settings?.showTajweed ?? false;
              final fontFamily = settings?.arabicFontFamily;
              final fontSize = settings?.arabicFontSize;
              final showTranslation = settings?.showTranslation ?? true;
              final showTransliteration =
                  settings?.showTransliteration ?? false;

              return BlocBuilder<SavedVersesBloc, SavedVersesState>(
                builder: (context, savedState) {
                  return QfVerseListView(
                    verses: verses,
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                    verseKeyMap: _verseKeys,
                    attachVerseKeys: true,
                    arabicFontFamily: fontFamily,
                    arabicFontSize: fontSize,
                    showTranslation: showTranslation,
                    showTransliteration: showTransliteration,
                    showTajweed: showTajweed,
                    autoScrollController: _scrollController,
                    showSurahBismillahHeader: true,
                    isLoadingMore: isLoadingMore,
                    activeVerseKey: activeVerseKey,
                    activeWordPosition: activeWordPosition,
                    onActiveWordRect: onActiveWordRect,
                    onActiveVerseRect: onActiveVerseRect,
                    isAudioPlaying: isPlaying,
                    audioPosition: audioPosition,
                    onPlayVerse: onPlayVerse,
                    onTafsirVerse: (verse) {
                      _audioCubit.stop();
                      context.push(
                        AppRouter.tafsirPath,
                        extra: TafsirRouteParams.fromVerse(
                          verse,
                          language: _activeLanguage(context),
                        ),
                      );
                    },
                    onShareVerse: (verse) => _onShareVerse(context, verse),
                    favoriteVerseNumbers: savedState.currentSurahFavorites,
                    bookmarkedVerseNumbers: savedState.currentSurahBookmarks,
                    onFavoriteVerse: isGuest
                        ? null
                        : (v) => _onFavoriteVerse(context, v),
                    onBookmarkVerse: isGuest
                        ? null
                        : (v) => _onBookmarkVerse(context, v, savedState),
                    onRetry: () {
                      context.read<ReaderBloc>().add(
                        widget.verseSource.buildLoadEvent(
                          language: context.read<LocaleCubit>().state.code,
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
                            translationCredit: nextVerse.translationCredit,
                            isInteractive: false,
                            showBottomBorder: false,
                          ),
                        ),
                      ],
                      if (session != null) ...[
                        const SizedBox(height: QurafySpacing.space4),
                        FinishTargetButton(
                          onPressed: () =>
                              _onFinishTargetPressed(blocContext, verses),
                        ),
                      ],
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
  }
}

/// Bahasa antarmuka aktif, dibaca dari locale yang sudah dipasang MaterialApp
/// (sumbernya LocaleCubit). Tidak menambah dependensi provider baru.
AppLanguage _activeLanguage(BuildContext context) =>
    AppLanguage.fromCode(Localizations.localeOf(context).languageCode);
