import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../features/quran/domain/entities/mushaf_page.dart';
import '../../../features/quran/domain/entities/position.dart';
import '../../../features/quran/domain/entities/verse.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_cubit.dart';
import '../../../features/quran/presentation/bloc/audio/quran_audio_state.dart';
import '../../../features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import '../../../features/quran/presentation/bloc/mushaf/mushaf_page_state.dart';
import 'mushaf/mushaf_madinah_page.dart';
import '../../design_system/spacing.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';

/// Ringkasan data halaman aktif yang disuplai [QfMushafShell] ke [headerBuilder].
class MushafHeaderInfo {
  /// Data halaman aktif, atau `null` saat masih memuat / gagal.
  final MushafPage? page;

  /// Nomor halaman yang sedang aktif (1–604).
  final int activePage;

  const MushafHeaderInfo({required this.page, required this.activePage});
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
/// interaktif, double-tap, cache halaman via [MushafPageCubit], dan overlay
/// slot. Host (mis. `QuranMushafPage`, `KhatamMushafPage`) yang menentukan
/// header, batas halaman, posisi target, dan overlay-nya sendiri.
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

  /// Callback tombol back (header & tombol sistem).
  ///
  /// Bila `null`, shell langsung `context.pop()`. Host yang ingin menahan
  /// navigasi (mis. konfirmasi simpan sesi plan) mengisi ini dan bertanggung
  /// jawab penuh atas pop-nya.
  final Future<void> Function()? onBack;

  /// Dipanggil setiap status putar audio berubah. Host plan memakai ini untuk
  /// menjeda timer sesi selama audio berjalan.
  final ValueChanged<bool>? onAudioPlayingChanged;

  const QfMushafShell({
    super.key,
    required this.headerBuilder,
    this.initialPage = 1,
    this.maxPage = 604,
    this.targetEndPosition,
    this.recitationId = 7,
    this.favoriteAyahsBySurah = const {},
    this.bookmarkedAyahsBySurah = const {},
    this.overlay,
    this.onPageChanged,
    this.onUserInteraction,
    this.onAyahTap,
    this.onAyahFavoriteToggle,
    this.onBack,
    this.onAudioPlayingChanged,
  });

  @override
  State<QfMushafShell> createState() => QfMushafShellState();
}

class QfMushafShellState extends State<QfMushafShell>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final MushafPageCubit _mushafCubit;
  late final QuranAudioCubit _audioCubit;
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

  @override
  void initState() {
    super.initState();
    _activePage = widget.initialPage;
    _pageController = PageController(initialPage: _activePage - 1);
    _mushafCubit = getIt<MushafPageCubit>();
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
    _mushafCubit.loadPage(_activePage, recitationId: widget.recitationId);
  }

  @override
  void dispose() {
    _transformController.removeListener(_handleTransformChange);
    _pageController.dispose();
    _animController.dispose();
    _transformController.dispose();
    _pulseVerseKey.dispose();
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
  void playAyah(String verseKey) {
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
    _audioCubit.playVerses(verses, initialIndex: index);
  }

  void stopAudio() {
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
    final pageNumber = index + 1;
    setState(() => _activePage = pageNumber);
    _mushafCubit.loadPage(pageNumber, recitationId: widget.recitationId);
    widget.onPageChanged?.call(pageNumber);
  }

  /// Mengikuti halaman ayat yang sedang diputar saat audio melintasi batas
  /// halaman (ayat aktif berada di halaman lain).
  void _followActiveVerse(Verse? verse) {
    if (verse == null || verse.pageNumber == _activePage) return;
    _pageController.animateToPage(
      verse.pageNumber - 1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return BlocProvider.value(
      value: _mushafCubit,
      child: BlocProvider.value(
        value: _audioCubit,
        child: BlocListener<QuranAudioCubit, QuranAudioState>(
          listenWhen: (previous, current) =>
              previous.isPlaying != current.isPlaying,
          listener: (context, state) =>
              widget.onAudioPlayingChanged?.call(state.isPlaying),
          child: BlocListener<QuranAudioCubit, QuranAudioState>(
            listenWhen: (previous, current) =>
                previous.activeVerse?.verseKey != current.activeVerse?.verseKey,
            listener: (context, state) => _followActiveVerse(state.activeVerse),
            child: PopScope(
              canPop: widget.onBack == null,
              onPopInvokedWithResult: (didPop, result) {
                if (didPop || widget.onBack == null) return;
                widget.onBack!();
              },
              child: Scaffold(
                backgroundColor: colors.paper,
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
                              return widget.headerBuilder(
                                context,
                                MushafHeaderInfo(
                                  page: pageData,
                                  activePage: _activePage,
                                ),
                              );
                            },
                          ),
                          Expanded(
                            child: BlocBuilder<QuranAudioCubit, QuranAudioState>(
                              // Rebuild hanya saat kata/ayat aktif berubah, bukan
                              // tiap tick posisi audio. Tanpa ini halaman ikut
                              // rebuild ~5x/detik dan highlight terlihat berkedip.
                              buildWhen: (previous, current) =>
                                  previous.activeVerse?.verseKey !=
                                      current.activeVerse?.verseKey ||
                                  previous.activeWordPosition !=
                                      current.activeWordPosition ||
                                  previous.isPlaying != current.isPlaying,
                              builder: (context, audioState) => _buildBody(
                                activeVerseKey:
                                    audioState.activeVerse?.verseKey,
                                activeWordPosition:
                                    audioState.activeWordPosition,
                                activeWordDuration: _activeWordDuration(
                                  audioState,
                                ),
                                isAudioPlaying: audioState.isPlaying,
                              ),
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
    );
  }

  /// Durasi audio kata aktif, dipakai `QfFlowingWord` supaya sapuan menyala
  /// pas dengan panjang kata di audio (bukan default 450ms).
  Duration? _activeWordDuration(QuranAudioState state) {
    final segments = state.activeVerse?.audio?.segments;
    final position = state.activeWordPosition;
    if (segments == null || position == null) return null;

    for (final segment in segments) {
      if (segment.wordPosition != position) continue;
      final ms = segment.endMs - segment.startMs;
      return ms > 0 ? Duration(milliseconds: ms) : null;
    }
    return null;
  }

  Widget _buildBody({
    String? activeVerseKey,
    int? activeWordPosition,
    Duration? activeWordDuration,
    bool isAudioPlaying = false,
  }) {
    final colors = context.colors;
    final maxAllowedPage = math.min(
      604,
      math.max(widget.initialPage, widget.maxPage),
    );

    return PageView.builder(
      controller: _pageController,
      reverse: true,
      physics: _isZoomed
          ? const NeverScrollableScrollPhysics()
          : const ClampingScrollPhysics(),
      itemCount: maxAllowedPage,
      onPageChanged: _handlePageChanged,
      itemBuilder: (context, index) {
        final pageNumber = index + 1;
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
                    isAudioPlaying: isAudioPlaying,
                    onStopAudio: () => _audioCubit.stop(),
                    pulseVerseKey: _pulseVerseKey,
                    favoriteAyahsBySurah: widget.favoriteAyahsBySurah,
                    bookmarkedAyahsBySurah: widget.bookmarkedAyahsBySurah,
                    onAyahFavoriteToggle: widget.onAyahFavoriteToggle,
                    onAyahTap: (surahId, ayahNumber) => widget.onAyahTap?.call(
                      surahId,
                      ayahNumber,
                      cached.ayahText(surahId, ayahNumber),
                      cached.ayahTranslation(surahId, ayahNumber),
                      cached.juzNumber,
                    ),
                  ),
                ),
              );
            }

            if (state is MushafPageError && pageNumber == _activePage) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(QurafySpacing.space6),
                  child: Text(
                    'Gagal memuat: ${state.failure.message}',
                    textAlign: TextAlign.center,
                    style: context.typography.caption.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
              );
            }

            return Center(
              child: CircularProgressIndicator(color: colors.accent),
            );
          },
        );
      },
    );
  }
}
