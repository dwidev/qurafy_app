import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../localization/locale_cubit.dart';
import '../../../features/haid/presentation/widgets/haid_quran_notice.dart';
import '../../../features/quran/domain/entities/mushaf_page.dart';
import '../../../features/quran/domain/entities/position.dart';
import '../../../features/quran/domain/entities/verse.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_cubit.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_state.dart';
import '../../../features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import '../../../features/quran/presentation/bloc/mushaf/mushaf_page_state.dart';
import 'mushaf/mushaf_madinah_page.dart';
import 'mushaf/mushaf_page_skeleton.dart';
import '../../design_system/ramadan_brand.dart';
import '../../design_system/spacing.dart';
import '../../localization/app_language.dart';
import '../../design_system/mushaf_theme.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';
import '../qf_mini_toast.dart';

/// Ringkasan data halaman aktif yang disuplai [QfMushafShell] ke [headerBuilder].
class MushafHeaderInfo {
  /// Data halaman aktif, atau `null` saat masih memuat / gagal.
  final MushafPage? page;

  /// Nomor halaman yang sedang aktif (1–604).
  final int activePage;

  /// Apakah audio murottal sedang diputar.
  final bool isAudioPlaying;

  const MushafHeaderInfo({
    required this.page,
    required this.activePage,
    this.isAudioPlaying = false,
  });
}

/// Dipanggil saat badge nomor ayat diketuk, lengkap dengan konteks halaman.
///
/// [ayahText] bernilai `null` bila ayat terpotong di antara dua halaman; host
/// cukup menampilkan lembar ayat tanpa blok teks Arab.
typedef MushafAyahTapCallback = void Function(
  int surahId,
  int ayahNumber,
  String? ayahText,
  String? translation,
  int juzNumber,
);

/// Reusable mushaf viewer shell — padanan `QfVerseReaderShell` untuk tampilan mushaf
/// 15 baris standar Madinah.
///
/// Shell ini memiliki **UI viewer saja**: header slot, `PageView`, zoom
/// interaktif, double-tap, dan overlay slot. Cache halaman dikelola di
/// repository, bukan di cubit.
///
/// Selain itu shell mengelola **audio murottal + flowing word**: memutar ayat
/// dari data halaman (dengan segmen timing per kata), menyorot kata aktif, dan
/// otomatis mengikuti halaman saat audio berlanjut. Host memicu putar lewat
/// [QfMushafShellState.playAyah].
class QfMushafShell extends StatefulWidget {
  /// Halaman pertama yang ditampilkan.
  final int initialPage;

  /// Halaman terjauh yang boleh dicapai lewat swipe. Default 604.
  ///
  /// Mode plan mengirim halaman akhir target agar pembaca tidak melewati
  /// bagian yang ditargetkan.
  final int maxPage;

  /// Halaman paling awal yang boleh dicapai. Mode khatam mengunci ini ke
  /// halaman titik mulai sesi agar tidak bisa mundur ke bagian sebelumnya.
  final int minPage;

  /// Posisi akhir target. Bila tidak null, kata setelah posisi ini di-blur.
  final Position? targetEndPosition;

  /// ID qari murottal untuk mengisi `audioVerses` di response halaman.
  final int recitationId;

  /// Status simpan per surah pada halaman yang sedang tampil. Halaman mushaf
  /// bisa memuat lebih dari satu surah, jadi penanda dicari per `surahId`.
  final Map<int, Set<int>> favoriteAyahsBySurah;
  final Map<int, Set<int>> bookmarkedAyahsBySurah;

  /// Builder header. Dipanggil ulang setiap state halaman berubah.
  final Widget Function(BuildContext context, MushafHeaderInfo info)
  headerBuilder;

  /// Overlay penuh di atas viewer, mis. panduan gestur.
  final Widget? overlay;

  /// Dipanggil setiap halaman aktif berubah.
  final ValueChanged<int>? onPageChanged;

  /// Dipanggil saat pengguna mulai menyentuh/menggeser kanvas mushaf.
  /// Host plan memakai ini untuk menutup overlay panduan gestur.
  final VoidCallback? onUserInteraction;

  /// Dipanggil saat badge nomor ayat diketuk.
  final MushafAyahTapCallback? onAyahTap;

  /// Ketuk dua kali pada nomor ayat = tandai/lepas favorit. `null` untuk tamu.
  final void Function(int surahId, int ayahNumber)? onAyahFavoriteToggle;

  /// Aksi tambahan di bawah label "Bagian Besok" (mis. selesaikan jadwal).
  final Widget? belowTargetAction;

  /// `verseKey` ayat awal sesi (format `"surah:ayat"`). Badge ayat ini diberi
  /// penanda agar pembaca tahu dari mana mulai membaca.
  final String? startVerseKey;

  /// Nyalakan sorotan ayat mulai setelah sesi benar-benar dimulai (tutorial
  /// selesai / konfirmasi target ditutup).
  final bool highlightStartVerse;

  /// Posisi mulai sesi; kata pada/sebelum posisi ini ditampilkan memudar.
  final Position? sessionStartPosition;

  /// Warnai teks mushaf dengan aturan tajwid (`textUthmaniTajweed`).
  final bool showTajweed;

  /// Id tema kertas mushaf (`classic`, `krem`, `zaitun`, `malam`).
  final String mushafTheme;

  /// Callback tombol back (header & tombol sistem).
  ///
  /// Bila `null`, shell langsung `context.pop()`. Host yang ingin menahan
  /// navigasi (mis. konfirmasi simpan sesi plan) mengisi ini dan bertanggung
  /// jawab penuh atas pop-nya.
  final Future<void> Function()? onBack;

  /// Dipanggil setiap status putar audio berubah. Host plan memakai ini untuk
  /// menjeda timer sesi selama audio berjalan.
  final ValueChanged<bool>? onAudioPlayingChanged;

  /// Dipanggil saat halaman aktif selesai dimuat. Host sesi memakai ini untuk
  /// menahan mulai membaca sampai mushaf benar-benar siap ditampilkan.
  final ValueChanged<MushafPage>? onPageLoaded;

  const QfMushafShell({
    super.key,
    required this.headerBuilder,
    this.initialPage = 1,
    this.maxPage = 604,
    this.minPage = 1,
    this.targetEndPosition,
    this.recitationId = 7,
    this.favoriteAyahsBySurah = const {},
    this.bookmarkedAyahsBySurah = const {},
    this.overlay,
    this.onPageChanged,
    this.onUserInteraction,
    this.onAyahTap,
    this.onAyahFavoriteToggle,
    this.belowTargetAction,
    this.startVerseKey,
    this.highlightStartVerse = false,
    this.sessionStartPosition,
    this.showTajweed = false,
    this.mushafTheme = 'classic',
    this.onBack,
    this.onAudioPlayingChanged,
    this.onPageLoaded,
  });

  @override
  State<QfMushafShell> createState() => QfMushafShellState();
}

class QfMushafShellState extends State<QfMushafShell>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final MushafPageCubit _mushafCubit;
  late final QuranAudioCubit _audioCubit;
  StreamSubscription<MushafPageState>? _pageSubscription;
  final TransformationController _transformController =
      TransformationController();

  /// `verseKey` ayat yang terakhir diketuk; badge nomor ayat yang cocok akan
  /// memainkan animasi mengecil-membesar. Dipakai lintas baris karena nomor
  /// ayat bisa berada di baris berbeda dari kata yang diketuk.
  final ValueNotifier<String?> _pulseVerseKey = ValueNotifier<String?>(null);

  late final AnimationController _animController;
  Animation<Matrix4>? _zoomAnimation;

  late int _activePage;
  bool _isZoomed = false;

  /// True saat audio diputar hanya untuk satu ayat (sesi khatam). Playlist
  /// seperti itu tidak boleh disambung ke ayat berikutnya.
  bool _singleAyahAudio = false;

  /// Halaman yang sudah dijadwalkan untuk disambung ke playlist audio, agar
  /// prefetch tidak mengulang request yang sama tiap ayat berganti.
  final Set<int> _audioLinkedPages = {};

  /// Penanda sesi audio. Bertambah setiap kali pemutaran dimulai/dihentikan,
  /// supaya prefetch halaman dari sesi lama tidak menyusup ke playlist baru.
  int _audioSession = 0;

  /// True selama `playVerses` masih menyiapkan playlist. Prefetch ditahan
  /// sampai playlist selesai dipasang agar `addAudioSources` tidak berlomba
  /// dengan `setAudioSources` dan memicu lompatan halaman.
  bool _startingAudio = false;

  int get _firstPage => math.max(1, widget.minPage);
  int get _lastPage => math.max(_firstPage, math.min(604, widget.maxPage));

  @override
  void initState() {
    super.initState();
    _activePage = widget.initialPage.clamp(_firstPage, _lastPage);
    _pageController = PageController(initialPage: _activePage - _firstPage);
    _mushafCubit = getIt<MushafPageCubit>();
    _mushafCubit.setPageBounds(_firstPage, _lastPage);
    _pageSubscription = _mushafCubit.stream.listen((state) {
      if (state is MushafPageLoaded && state.page.pageNumber == _activePage) {
        widget.onPageLoaded?.call(state.page);
      }
    });
    _audioCubit = getIt<QuranAudioCubit>();
    _transformController.addListener(_handleTransformChange);
    _animController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 250),
        )..addListener(() {
          if (_zoomAnimation != null) {
            _transformController.value = _zoomAnimation!.value;
          }
        });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeShowHaidQuranNotice(context);
    });
    _mushafCubit.loadPage(
      _activePage,
      recitationId: widget.recitationId,
      language: context.read<LocaleCubit>().state.code,
    );
  }

  @override
  void dispose() {
    _transformController.removeListener(_handleTransformChange);
    _pageController.dispose();
    _animController.dispose();
    _transformController.dispose();
    _pulseVerseKey.dispose();
    _pageSubscription?.cancel();
    _audioCubit.stop();
    _audioCubit.close();
    _mushafCubit.close();
    super.dispose();
  }

  /// Apakah audio murottal sedang diputar (untuk host menampilkan status).
  bool get isAudioPlaying => _audioCubit.state.isPlaying;

  /// Memutar halaman ini mulai dari [verseKey] (format `"surah:ayat"`), lengkap
  /// dengan flowing word. Tidak melakukan apa pun bila halaman tidak memuat
  /// data audio.
  /// Memutar halaman ini mulai dari [verseKey] (format `"surah:ayat"`), lengkap
  /// dengan flowing word. Bila [singleAyah] `true`, hanya ayat itu yang
  /// diputar lalu berhenti — dipakai sesi khatam.
  Future<void> playAyah(String verseKey, {bool singleAyah = false}) async {
    final page = _mushafCubit.getCachedPage(_activePage);
    if (page == null || page.verses.isEmpty) return;

    final verses = page.verses
        .map(
          (v) =>
              v.toVerse(pageNumber: page.pageNumber, juzNumber: page.juzNumber),
        )
        .toList();

    var index = verses.indexWhere((v) => v.verseKey == verseKey);
    if (index < 0) index = 0;

    _singleAyahAudio = singleAyah;
    _audioSession += 1;
    _startingAudio = true;
    _audioLinkedPages
      ..clear()
      ..add(_activePage);

    try {
      if (singleAyah) {
        await _audioCubit.playVerses([verses[index]]);
        return;
      }
      await _audioCubit.playVerses(verses, initialIndex: index);
    } finally {
      _startingAudio = false;
    }

    _prefetchAudioNextPage();
  }

  void stopAudio() {
    _audioSession += 1;
    _audioCubit.stop();
  }

  /// Menandai status zoom agar geser halaman tidak aktif saat halaman
  /// sedang diperbesar, sehingga pan pada kanvas tidak memicu pindah halaman.
  void _handleTransformChange() {
    final bool isZoomed = _transformController.value.getMaxScaleOnAxis() > 1.01;
    if (isZoomed != _isZoomed) {
      setState(() => _isZoomed = isZoomed);
    }
  }

  void _handleDoubleTap(TapDownDetails details) {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final Matrix4 endMatrix;

    if (currentScale > 1.05) {
      endMatrix = Matrix4.identity();
    } else {
      const targetScale = 2.0;
      final tapPos = details.localPosition;
      final x = -tapPos.dx * (targetScale - 1);
      final y = -tapPos.dy * (targetScale - 1);
      endMatrix = Matrix4.identity()
        ..translateByDouble(x, y, 0.0, 1.0)
        ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
    }

    _zoomAnimation =
        Matrix4Tween(begin: _transformController.value, end: endMatrix).animate(
          CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
        );

    _animController.forward(from: 0.0);
  }

  void _handlePageChanged(int index) {
    final pageNumber = index + _firstPage;
    if (pageNumber < _firstPage || pageNumber > _lastPage) {
      _pageController.animateToPage(
        _activePage - _firstPage,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    setState(() => _activePage = pageNumber);
    _mushafCubit.loadPage(
      pageNumber,
      recitationId: widget.recitationId,
      language: context.read<LocaleCubit>().state.code,
    );
    widget.onPageChanged?.call(pageNumber);
  }

  /// Mengikuti halaman ayat yang sedang diputar saat audio melintasi batas
  /// halaman (ayat aktif berada di halaman lain).
  void _followActiveVerse(Verse? verse) {
    if (verse == null || verse.pageNumber == _activePage) return;
    if (verse.pageNumber < _firstPage || verse.pageNumber > _lastPage) return;
    _pageController.animateToPage(
      verse.pageNumber - _firstPage,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  /// Menyambung halaman berikutnya ke playlist audio saat ayat aktif mendekati
  /// akhir playlist. Halaman baru otomatis diikuti lewat [_followActiveVerse]
  /// begitu ayatnya benar-benar mulai diputar.
  void _prefetchAudioNextPage() {
    if (_singleAyahAudio || _startingAudio) return;

    final audioState = _audioCubit.state;
    final playlist = audioState.playlist;
    final activeKey = audioState.activeVerse?.verseKey;
    if (playlist.isEmpty || activeKey == null) return;

    final index = playlist.indexWhere((v) => v.verseKey == activeKey);
    if (index < 0 || index < playlist.length - 2) return;

    final nextPage = playlist.last.pageNumber + 1;
    if (nextPage > _lastPage || !_audioLinkedPages.add(nextPage)) return;
    _appendPageToAudio(nextPage, _audioSession);
  }

  /// Memuat halaman [pageNumber] (cache dulu, lalu jaringan) dan menambahkan
  /// ayatnya ke playlist yang sedang diputar. Ayat yang sudah ada — misalnya
  /// ayat panjang yang terpotong dua halaman — dilewati oleh service.
  ///
  /// Hasil prefetch dari sesi audio yang sudah berhenti dibuang lewat
  /// [session], agar ayat halaman berikutnya tidak menyusup ke playlist baru.
  Future<void> _appendPageToAudio(int pageNumber, int session) async {
    final page =
        _mushafCubit.getCachedPage(pageNumber) ??
        await _mushafCubit.preloadPage(pageNumber);
    if (!mounted || session != _audioSession) return;
    if (page == null) {
      _audioLinkedPages.remove(pageNumber);
      return;
    }
    await _audioCubit.appendVerses(
      page.verses
          .map(
            (v) => v.toVerse(
              pageNumber: page.pageNumber,
              juzNumber: page.juzNumber,
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return mushafThemeById(widget.mushafTheme)
        .wrap(context, Builder(builder: _buildThemedShell));
  }

  Widget _buildThemedShell(BuildContext context) {
    final colors = context.colors;
    final isRamadan = RamadanThemeMarker.isActiveIn(context);
    final isClassicMushaf =
        mushafThemeById(widget.mushafTheme).id == mushafClassicTheme.id;

    return BlocProvider.value(
      value: _mushafCubit,
      child: BlocProvider.value(
        value: _audioCubit,
        child: BlocListener<QuranAudioCubit, QuranAudioState>(
          listenWhen: (previous, current) =>
              previous.errorMessage != current.errorMessage,
          listener: (context, state) {
            if (state.errorMessage != null) {
              QfMiniToast.show(
                context,
                context.l10n.quranAudioPlaybackFailed,
                icon: LucideIcons.alertCircle,
              );
            }
          },
          child: BlocListener<QuranAudioCubit, QuranAudioState>(
            listenWhen: (previous, current) =>
                previous.isPlaying != current.isPlaying,
            listener: (context, state) =>
                widget.onAudioPlayingChanged?.call(state.isPlaying),
            child: BlocListener<QuranAudioCubit, QuranAudioState>(
              listenWhen: (previous, current) =>
                  previous.activeVerse?.verseKey !=
                  current.activeVerse?.verseKey,
              listener: (context, state) {
                _followActiveVerse(state.activeVerse);
                _prefetchAudioNextPage();
              },
              child: PopScope(
                canPop: widget.onBack == null,
                onPopInvokedWithResult: (didPop, result) {
                  if (didPop || widget.onBack == null) return;
                  widget.onBack!();
                },
                child: Scaffold(
                  backgroundColor: isRamadan && isClassicMushaf
                      ? Colors.transparent
                      : colors.paper,
                  body: Stack(
                    fit: StackFit.expand,
                    children: [
                      SafeArea(
                        child: Column(
                          children: [
                            BlocBuilder<MushafPageCubit, MushafPageState>(
                              bloc: _mushafCubit,
                              builder: (context, state) {
                                final pageData = state is MushafPageLoaded
                                    ? state.page
                                    : null;
                                return BlocBuilder<
                                  QuranAudioCubit,
                                  QuranAudioState
                                >(
                                  bloc: _audioCubit,
                                  buildWhen: (previous, current) =>
                                      previous.isPlaying != current.isPlaying,
                                  builder: (context, audioState) {
                                    return widget.headerBuilder(
                                      context,
                                      MushafHeaderInfo(
                                        page: pageData,
                                        activePage: _activePage,
                                        isAudioPlaying: audioState.isPlaying,
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                            Expanded(
                              child:
                                  BlocBuilder<QuranAudioCubit, QuranAudioState>(
                                    // Rebuild saat kata/ayat aktif atau posisi audio
                                    // berubah. Posisi dipakai `QfFlowingWord` untuk
                                    // menyusul sapuan (sama seperti verse list),
                                    // supaya isian tidak tertinggal saat kata lewat.
                                    buildWhen: (previous, current) =>
                                        previous.activeVerse?.verseKey !=
                                            current.activeVerse?.verseKey ||
                                        previous.activeWordPosition !=
                                            current.activeWordPosition ||
                                        previous.position != current.position ||
                                        previous.isPlaying != current.isPlaying,
                                    builder: (context, audioState) {
                                      final timing = _activeWordTiming(
                                        audioState,
                                      );
                                      return _buildBody(
                                        activeVerseKey:
                                            audioState.activeVerse?.verseKey,
                                        activeWordPosition:
                                            audioState.activeWordPosition,
                                        activeWordDuration: timing.duration,
                                        activeWordStartProgress:
                                            timing.startProgress,
                                        isAudioPlaying: audioState.isPlaying,
                                      );
                                    },
                                  ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.overlay != null)
                        Positioned.fill(child: widget.overlay!),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Durasi dan progres awal segmen audio kata aktif. Progres awal mencegah
  /// sapuan tertinggal ketika kata baru terdeteksi beberapa milidetik setelah
  /// segmennya benar-benar mulai (posisi audio diambil dari state yang sama).
  ({Duration? duration, double startProgress}) _activeWordTiming(
    QuranAudioState state,
  ) {
    const empty = (duration: null, startProgress: 0.0);
    final segments = state.activeVerse?.audio?.segments;
    final position = state.activeWordPosition;
    if (segments == null || position == null) return empty;

    for (final segment in segments) {
      if (segment.wordPosition != position) continue;
      final total = segment.endMs - segment.startMs;
      if (total <= 0) return empty;
      final elapsed = state.position.inMilliseconds - segment.startMs;
      return (
        duration: Duration(milliseconds: total),
        startProgress: elapsed <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 0.95),
      );
    }
    return empty;
  }

  Widget _buildBody({
    String? activeVerseKey,
    int? activeWordPosition,
    Duration? activeWordDuration,
    double activeWordStartProgress = 0.0,
    bool isAudioPlaying = false,
  }) {
    final colors = context.colors;
    final maxAllowedPage = _lastPage;

    return PageView.builder(
      controller: _pageController,
      reverse: true,
      physics: _isZoomed
          ? const NeverScrollableScrollPhysics()
          : const ClampingScrollPhysics(),
      itemCount: maxAllowedPage - _firstPage + 1,
      onPageChanged: _handlePageChanged,
      itemBuilder: (context, index) {
        final pageNumber = index + _firstPage;
        if (pageNumber < _firstPage || pageNumber > _lastPage) {
          return const SizedBox.shrink();
        }

        return BlocBuilder<MushafPageCubit, MushafPageState>(
          bloc: _mushafCubit,
          builder: (context, state) {
            final cached = _mushafCubit.getCachedPage(pageNumber);
            if (cached != null) {
              return GestureDetector(
                onDoubleTapDown: _handleDoubleTap,
                child: InteractiveViewer(
                  transformationController: _transformController,
                  minScale: 1.0,
                  maxScale: 3.5,
                  clipBehavior: Clip.hardEdge,
                  onInteractionStart: (_) => widget.onUserInteraction?.call(),
                  child: MushafMadinahPage(
                    pageData: cached,
                    targetEndPosition: widget.targetEndPosition,
                    activeVerseKey: activeVerseKey,
                    activeWordPosition: activeWordPosition,
                    activeWordDuration: activeWordDuration,
                    activeWordStartProgress: activeWordStartProgress,
                    isAudioPlaying: isAudioPlaying,
                    onStopAudio: () => _audioCubit.stop(),
                    pulseVerseKey: _pulseVerseKey,
                    favoriteAyahsBySurah: widget.favoriteAyahsBySurah,
                    bookmarkedAyahsBySurah: widget.bookmarkedAyahsBySurah,
                    onAyahFavoriteToggle: widget.onAyahFavoriteToggle,
                    belowTargetAction: widget.belowTargetAction,
                    startVerseKey: widget.startVerseKey,
                    highlightStartVerse: widget.highlightStartVerse,
                    sessionStartPosition: widget.sessionStartPosition,
                    showTajweed: widget.showTajweed,
                    mushafTheme: mushafThemeById(widget.mushafTheme),
                    onAyahTap: (surahId, ayahNumber) => widget.onAyahTap?.call(
                      surahId,
                      ayahNumber,
                      cached.ayahText(surahId, ayahNumber),
                      cached.ayahTranslation(
                        surahId,
                        ayahNumber,
                        _activeLanguage(context),
                      ),
                      cached.juzNumber,
                    ),
                  ),
                ),
              );
            }

            return AnimatedSwitcher(
              duration: Duration(milliseconds: 500),
              child: state is MushafPageError && pageNumber == _activePage
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(QurafySpacing.space6),
                        child: Text(
                          context.l10n.coreMushafLoadFailed(
                            state.failure.message,
                          ),
                          textAlign: TextAlign.center,
                          style: context.typography.caption.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ),
                    )
                  : MushafPageSkeleton(
                      mushafTheme: mushafThemeById(widget.mushafTheme),
                    ),
            );
          },
        );
      },
    );
  }
}

/// Bahasa antarmuka aktif, dibaca dari locale yang sudah dipasang MaterialApp
/// (sumbernya LocaleCubit). Tidak menambah dependensi provider baru.
AppLanguage _activeLanguage(BuildContext context) =>
    AppLanguage.fromCode(Localizations.localeOf(context).languageCode);
