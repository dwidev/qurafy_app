import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/onboarding_permission_state.dart';
import 'package:qurafy_app/features/onboarding/presentation/widgets/onboarding_permission_overlay.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';

import '../cubit/onboarding_intro_cubit.dart';

/// Perkenalan singkat untuk pemasangan pertama.
///
/// Selalu gelap (video + scrim gelap adalah identitas layar ini), video latar
/// penuh untuk ketiga slide, dan badge pencapaian yang berputar pelan pada
/// slide terakhir. Tidak ada form, izin, atau login di layar ini; setelah
/// selesai atau dilewati, flag disimpan di cubit dan layar tidak muncul lagi.
class OnboardingIntroPage extends StatelessWidget {
  static const String path = '/onboarding/intro';

  final VoidCallback? onDone;

  const OnboardingIntroPage({super.key, this.onDone});

  @override
  Widget build(BuildContext context) {
    // Cubit dipasang DI ATAS view, bukan di dalam build view, supaya state dan
    // tombol di dalamnya bisa membacanya. Store tetap hanya hidup di cubit.
    return Theme(
      data: QurafyTheme.dark,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<OnboardingIntroCubit>.value(
            value: getIt<OnboardingIntroCubit>(),
          ),
          BlocProvider<OnboardingPermissionCubit>(
            create: (_) => getIt<OnboardingPermissionCubit>(),
          ),
        ],
        child: _OnboardingIntroView(onDone: onDone),
      ),
    );
  }
}

class _OnboardingIntroView extends StatefulWidget {
  final VoidCallback? onDone;

  const _OnboardingIntroView({this.onDone});

  @override
  State<_OnboardingIntroView> createState() => _OnboardingIntroViewState();
}

class _OnboardingIntroViewState extends State<_OnboardingIntroView>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const int _slideCount = 3;

  static const String _logoAsset = 'assets/videos/onboarding_logo_intro.mp4';
  static const String _mainAsset = 'assets/videos/onboarding_intro.mp4';
  static const String _posterAsset = 'assets/videos/onboarding_poster.jpg';

  final PageController _controller = PageController();

  /// Logo tengah mengecil dan pindah ke pojok kiri atas saat video 2 mulai.
  late final AnimationController _logoMove = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  /// Judul, dot, Lewati, dan CTA muncul sekali saat video kedua mulai.
  late final AnimationController _uiReveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  /// Opasitas lapisan video logo di atas video utama: 1 = logo terlihat,
  /// 0 = hanya video utama. Fade turun ke 0 saat logo selesai.
  late final AnimationController _logoFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );

  int _index = 0;

  /// Hanya logo yang disiapkan saat layar dibuka: satu decoder saja yang
  /// bekerja selama video 1, jadi tidak ada dua decoder yang berebut GPU.
  /// Video utama baru dibuat saat dibutuhkan (logo selesai / pindah slide).
  VideoPlayerController? _logo;
  VideoPlayerController? _main;
  Future<bool>? _mainPrepare;
  bool _logoReady = false;
  bool _mainReady = false;
  bool _showMain = false;
  bool _videosInitStarted = false;
  bool _switching = false;
  bool _uiRevealed = false;
  bool _overlayOpen = false;
  bool _completed = false;

  bool _appActive = true;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      // Reduce motion: poster saja, tidak ada decode dan tidak ada animasi UI.
      _disposeVideos();
      _uiRevealed = true;
      _uiReveal.value = 1;
      _logoMove.value = 1;
    } else if (!_videosInitStarted) {
      unawaited(_initVideos());
    }
    _syncPlayback();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncPlayback();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeVideos();
    _logoMove.dispose();
    _uiReveal.dispose();
    _logoFade.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _slideCount - 1;

  Future<bool> _prepare(
    VideoPlayerController controller, {
    required bool loop,
  }) async {
    try {
      await controller.initialize();
      // Logo sekali putar; video utama loop sendiri supaya tidak pernah
      // berhenti di frame terakhir.
      await controller.setLooping(loop);
      await controller.setVolume(0);
      // Tegaskan laju normal: kalau platform mewarisi rate lain, video akan
      // terlihat lebih cepat dari aslinya.
      await controller.setPlaybackSpeed(1.0);
      return true;
    } catch (_) {
      // File rusak / decoder tidak tersedia: diamkan, jangan crash.
      await controller.dispose();
      return false;
    }
  }

  Future<void> _initVideos() async {
    if (_videosInitStarted) return;
    _videosInitStarted = true;

    // Hanya logo: video utama sengaja belum disentuh sampai logo selesai,
    // supaya hanya ada satu decoder yang bekerja selama video 1.
    final logo = VideoPlayerController.asset(_logoAsset);
    _logo = logo;

    final logoReady = await _prepare(logo, loop: false);
    if (!mounted) return;

    setState(() {
      _logoReady = logoReady;
      if (!logoReady) _logo = null;
    });

    if (logoReady) {
      logo.addListener(_onLogoProgress);
      await logo.seekTo(Duration.zero);
      unawaited(logo.play());
      return;
    }

    // Logo gagal: pakai video utama sebagai latar, poster tetap di bawahnya.
    final mainReady = await _ensureMainPrepared();
    if (!mounted) return;
    if (!mainReady) {
      _revealUi();
      return;
    }
    _logoFade.value = 0;
    setState(() => _showMain = true);
    _revealUi();
    _playMainAfterFrame();
  }

  /// Menyiapkan video utama sekali saja. Pemanggil beruntun (logo selesai
  /// bersamaan dengan user pindah slide) memakai future yang sama, bukan
  /// membuat decoder kedua.
  Future<bool> _ensureMainPrepared() {
    if (_mainReady) return Future<bool>.value(true);
    return _mainPrepare ??= _prepareMain();
  }

  /// Initialize, volume 0, seek 0, paused. Belum diputar: logo masih
  /// menampilkan frame terakhirnya sampai frame pertama video utama siap.
  Future<bool> _prepareMain() async {
    final main = VideoPlayerController.asset(_mainAsset);
    _main = main;

    final ready = await _prepare(main, loop: true);
    if (!mounted || !identical(_main, main)) return false;
    if (!ready) {
      _main = null;
      _mainPrepare = null;
      return false;
    }

    await main.seekTo(Duration.zero);
    await main.pause();
    if (!mounted || !identical(_main, main)) return false;
    setState(() => _mainReady = true);
    return true;
  }

  void _disposeVideos() {
    final logo = _logo;
    final main = _main;
    _logo = null;
    _main = null;
    _mainPrepare = null;
    _logoReady = false;
    _mainReady = false;
    logo?.removeListener(_onLogoProgress);
    if (logo != null) unawaited(logo.dispose());
    if (main != null) unawaited(main.dispose());
  }

  void _onLogoProgress() {
    final logo = _logo;
    if (logo == null || _switching) return;
    if (logo.value.isCompleted) {
      _switching = true;
      unawaited(_switchLogoToMain());
    }
  }

  /// Logo selesai: logo berhenti di frame terakhirnya (tanpa seek ke 0) dan
  /// frame itu yang menutupi layar selama video utama disiapkan. Begitu video
  /// utama siap, lapisan bertumpuk dipasang, logo memudar, main diputar
  /// setelah frame pertama main benar-benar tergambar.
  Future<void> _switchLogoToMain() async {
    try {
      final logo = _logo;
      if (logo != null) {
        // Hentikan logo tanpa seek ke 0: frame terakhirnya tetap terlihat
        // selama video utama disiapkan, dan `isCompleted` tetap true sehingga
        // logo tidak pernah diputar lagi (termasuk oleh _syncPlayback).
        logo.removeListener(_onLogoProgress);
        await logo.pause();
      }

      final ready = await _ensureMainPrepared();
      if (!mounted) return;

      if (!ready) {
        // Video utama gagal: logo tetap di frame terakhirnya, UI tetap
        // muncul, video 1 tidak pernah diputar ulang.
        _revealUi();
        return;
      }

      _moveLogoToCorner();
      setState(() => _showMain = true);
      _fadeLogoOut();
      _revealUi();
      _playMainAfterFrame();
    } finally {
      _switching = false;
    }
  }

  /// Logo memudar di atas video utama. Nilainya tetap 1 sampai fade mulai,
  /// jadi tidak ada frame kosong di antara kedua video.
  void _fadeLogoOut() {
    if (_reduceMotion) {
      _logoFade.value = 0;
      return;
    }
    if (_logoFade.value > 0) {
      unawaited(
        _logoFade.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  /// Putar video utama setelah frame pertamanya benar-benar tampil, bukan
  /// sebelumnya: tidak ada frame kosong maupun frame logo di antara swap.
  void _playMainAfterFrame() {
    final main = _main;
    if (main == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _reduceMotion || !_appActive || !_showMain) return;
      if (!main.value.isPlaying) unawaited(main.play());
    });
    // Kalau tidak ada yang menjadwalkan frame, callback di atas tidak akan
    // pernah jalan dan video utama diam di frame pertama.
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Logo tengah mengecil + pindah ke pojok kiri atas, satu interpolasi.
  void _moveLogoToCorner() {
    if (_reduceMotion) {
      _logoMove.value = 1;
      return;
    }
    if (!_logoMove.isAnimating && _logoMove.value < 1) {
      _logoMove.forward(from: 0);
    }
  }

  void _revealUi() {
    if (_uiRevealed || !mounted) return;
    // setState supaya IgnorePointer kontrol langsung membaca keadaan baru.
    setState(() => _uiRevealed = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      _uiReveal.value = 1;
      return;
    }
    _uiReveal.forward(from: 0);
  }

  void _syncPlayback() {
    final active = _showMain ? _main : _logo;
    final other = _showMain ? _logo : _main;

    if (!_appActive || _reduceMotion) {
      for (final controller in [_logo, _main]) {
        if (controller != null && controller.value.isPlaying) {
          unawaited(controller.pause());
        }
      }
      return;
    }

    if (other != null && other.value.isPlaying) unawaited(other.pause());
    if (active == null || !active.value.isInitialized) return;
    // Video 1 hanya sekali: setelah selesai, rebuild / resume / didChange
    // Dependencies tidak boleh memutarnya lagi.
    if (active == _logo && active.value.isCompleted) return;
    if (!active.value.isPlaying) unawaited(active.play());
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    if (index == 0) {
      // Kembali ke slide 1: video utama lanjut dari posisinya, tidak di-reset.
      _syncPlayback();
      return;
    }
    unawaited(_ensureMainOnLaterSlides());
  }

  /// Slide 2/3 selalu memakai video utama. Kalau user pindah saat logo masih
  /// berjalan, logo menahan frame terakhirnya selama video utama disiapkan,
  /// lalu memudar dan video utama mulai setelah frame-nya tampil.
  Future<void> _ensureMainOnLaterSlides() async {
    _revealUi();
    _moveLogoToCorner();
    final logo = _logo;
    if (logo != null && !_mainReady) {
      // Pause saja: jangan seek ke 0, supaya logo tidak bisa mulai lagi dari
      // awal saat user kembali ke slide 1. Frame terakhirnya menutupi layar
      // selama video utama disiapkan.
      logo.removeListener(_onLogoProgress);
      await logo.pause();
    }

    final ready = await _ensureMainPrepared();
    if (!mounted) return;

    if (ready && !_showMain) {
      setState(() => _showMain = true);
    }
    _fadeLogoOut();
    if (ready) _playMainAfterFrame();
  }

  /// Memulai pemeriksaan izin sebelum menyelesaikan onboarding dan menuju login.
  void _finish() {
    unawaited(context.read<OnboardingPermissionCubit>().checkBeforeContinue());
  }

  /// Menampilkan overlay carousel bila izin belum lengkap, atau langsung
  /// menyimpan penanda selesai dan melanjutkan ke login saat semua izin siap.
  Future<void> _onPermissionStateChanged(
    BuildContext context,
    OnboardingPermissionState state,
  ) async {
    if (state is OnboardingPermissionReady) {
      if (_overlayOpen) return;
      _overlayOpen = true;
      final cubit = context.read<OnboardingPermissionCubit>();
      final finished = await OnboardingPermissionOverlay.show(
        context,
        cubit: cubit,
      );
      _overlayOpen = false;
      if (!mounted) return;
      if (finished == true) {
        await _completeIntroAndNavigate();
      }
      return;
    }

    if (state is OnboardingPermissionDone && !_overlayOpen) {
      await _completeIntroAndNavigate();
    }
  }

  /// Menandai perkenalan onboarding selesai lalu memanggil [onDone] sekali.
  Future<void> _completeIntroAndNavigate() async {
    if (_completed) return;
    _completed = true;
    final cubit = context.read<OnboardingIntroCubit>();
    await cubit.complete();
    if (!mounted) return;
    widget.onDone?.call();
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(_index + 1);
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  /// Lewati hanya melompat ke slide terakhir; onboarding baru selesai lewat
  /// CTA di sana.
  void _skipToLast() {
    if (_isLast) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(_slideCount - 1);
      return;
    }
    _controller.animateToPage(
      _slideCount - 1,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return BlocListener<OnboardingPermissionCubit, OnboardingPermissionState>(
      listener: _onPermissionStateChanged,
      child: Scaffold(
        backgroundColor: colors.paper,
        body: Stack(
          fit: StackFit.expand,
          children: [
            _Backdrop(
              posterAsset: _posterAsset,
              logo: _logo,
              main: _main,
              logoOpacity: _logoFade,
              logoReady: _logoReady,
              mainReady: _mainReady,
              playable: !reduceMotion,
            ),
            // Logo putih: tengah saat video 1, mengecil ke pojok kiri atas saat
            // video 2 mulai, dan tetap kecil di slide 2-3.
            Positioned.fill(
              child: IgnorePointer(
                child: _SlideLogo(
                  progress: _index == 0 && !_reduceMotion
                      ? CurvedAnimation(
                          parent: _logoMove,
                          curve: Curves.easeInOutCubic,
                        )
                      : const AlwaysStoppedAnimation<double>(1),
                ),
              ),
            ),
            const RepaintBoundary(child: _ReadabilityScrim()),
            SafeArea(
              // Hanya isi konten yang memudar; PageView tidak pernah dibungkus
              // IgnorePointer supaya swipe tetap bisa dipakai kapan saja.
              child: AnimatedBuilder(
                animation: _uiReveal,
                builder: (context, child) {
                  final t = Curves.easeOutCubic.transform(_uiReveal.value);
                  return Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * 12),
                      child: child,
                    ),
                  );
                },
                child: Column(
                  children: [
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _slideCount,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (context, index) => _SlideContent(
                          index: index,
                          controller: _controller,
                          reduceMotion: reduceMotion,
                          visual: _visualFor(index, reduceMotion),
                          title: _titleFor(context, index),
                          body: _bodyFor(context, index),
                        ),
                      ),
                    ),
                    // Hanya kontrol bawah yang dikunci sebelum UI muncul;
                    // begitu _uiRevealed true, kunci tidak pernah kembali.
                    IgnorePointer(
                      ignoring: !_uiRevealed,
                      child: Column(
                        children: [
                          const SizedBox(height: QurafySpacing.space4),
                          _PageDots(
                            count: _slideCount,
                            activeIndex: _index,
                            animate: !reduceMotion,
                          ),
                          const SizedBox(height: QurafySpacing.space5),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: QurafySpacing.space8,
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: _CtaButton(
                                isLast: _isLast,
                                animate: !reduceMotion,
                                onPressed: _next,
                                label: _isLast
                                    ? l10n.onboardingIntroStart
                                    : l10n.onboardingIntroNext,
                              ),
                            ),
                          ),
                          // Lewati di bawah tombol, hanya sebelum slide terakhir.
                          SizedBox(
                            height: 44,
                            child: Center(
                              child: AnimatedOpacity(
                                opacity: _isLast ? 0 : 1,
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                child: IgnorePointer(
                                  ignoring: _isLast,
                                  child: TextButton(
                                    onPressed: _skipToLast,
                                    style: TextButton.styleFrom(
                                      foregroundColor: colors.ink,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: QurafySpacing.space4,
                                      ),
                                    ),
                                    child: Text(
                                      l10n.onboardingIntroSkip,
                                      style: context.typography.body.copyWith(
                                        color: colors.ink.withValues(
                                          alpha: 0.78,
                                        ),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Jarak bawah supaya tombol tidak menempel di tepi layar.
                          const SizedBox(height: QurafySpacing.space6),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _visualFor(int index, bool reduceMotion) {
    switch (index) {
      case 0:
        return const SizedBox.shrink();
      case 1:
        // Slide analitik: hanya teks, tanpa ikon.
        return const SizedBox.shrink();
      default:
        return _BadgeRail(active: _index == 2, reduceMotion: reduceMotion);
    }
  }

  String _titleFor(BuildContext context, int index) {
    final l10n = context.l10n;
    return switch (index) {
      0 => l10n.onboardingIntroTitleWelcome,
      1 => l10n.onboardingIntroTitleAnalytics,
      _ => l10n.onboardingIntroTitleJourney,
    };
  }

  String _bodyFor(BuildContext context, int index) {
    final l10n = context.l10n;
    return switch (index) {
      0 => l10n.onboardingIntroBodyWelcome,
      1 => l10n.onboardingIntroBodyAnalytics,
      _ => l10n.onboardingIntroBodyJourney,
    };
  }
}

/// Latar: poster dulu, lalu dua lapisan video.
///
/// Video utama baru dipasang setelah siap (selalu di bawah), dan video logo di
/// atasnya dengan opasitas sendiri. Selama video utama disiapkan, lapisan logo
/// tetap ter-mount di frame terakhirnya, jadi tidak pernah ada frame kosong.
/// Tiap lapisan punya `RepaintBoundary` sendiri supaya animasi halaman tidak
/// memaksa tekstur video ikut di-repaint.
class _Backdrop extends StatelessWidget {
  final String posterAsset;
  final VideoPlayerController? logo;
  final VideoPlayerController? main;
  final Animation<double> logoOpacity;
  final bool logoReady;
  final bool mainReady;
  final bool playable;

  const _Backdrop({
    required this.posterAsset,
    required this.logo,
    required this.main,
    required this.logoOpacity,
    required this.logoReady,
    required this.mainReady,
    required this.playable,
  });

  @override
  Widget build(BuildContext context) {
    final logoController = logo;
    final mainController = main;

    Widget layer(VideoPlayerController controller) {
      return RepaintBoundary(
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
      );
    }

    // Poster hanya tampil sampai ada video yang siap dan bisa diputar. Setelah
    // tekstur video siap, poster di bawahnya bisa "menembus" sesaat di sebagian
    // GPU Android saat tekstur di-upload ulang, terlihat sebagai kedipan. Video
    // menutup penuh layar, jadi poster tidak diperlukan lagi saat video hidup.
    final videoVisible = playable && (logoReady || mainReady);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!videoVisible) Image.asset(posterAsset, fit: BoxFit.cover),
          if (mainController != null && mainReady && playable)
            layer(mainController),
          if (logoController != null && logoReady && playable)
            FadeTransition(
              key: const ValueKey<String>('onboarding-logo-video'),
              opacity: logoOpacity,
              child: layer(logoController),
            ),
        ],
      ),
    );
  }
}

/// Scrim dari token `paper`, transparan di atas dan pekat di bawah.
class _ReadabilityScrim extends StatelessWidget {
  const _ReadabilityScrim();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // Kurva landai: puncak 0.88 di bawah (bukan 1.0) dan tidak ada
            // lompatan dari 0.03 langsung ke 0.70.
            colors: [
              colors.paper.withValues(alpha: 0.0),
              colors.paper.withValues(alpha: 0.03),
              colors.paper.withValues(alpha: 0.14),
              colors.paper.withValues(alpha: 0.44),
              colors.paper.withValues(alpha: 0.66),
              colors.paper.withValues(alpha: 0.80),
              colors.paper.withValues(alpha: 0.88),
            ],
            stops: const [0.0, 0.28, 0.48, 0.62, 0.75, 0.88, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Satu slide: area visual di atas, judul + satu kalimat di bawah.
///
/// Teks tidak punya animasi masuk sendiri; hanya halaman yang memudar tipis
/// mengikuti posisi swipe.
class _SlideContent extends StatelessWidget {
  final int index;
  final PageController controller;
  final bool reduceMotion;
  final Widget visual;
  final String title;
  final String body;

  const _SlideContent({
    required this.index,
    required this.controller,
    required this.reduceMotion,
    required this.visual,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final page = controller.hasClients
            ? (controller.page ?? index.toDouble())
            : index.toDouble();
        final pageDelta = (page - index).clamp(-1.0, 1.0);
        final pageOpacity = reduceMotion
            ? 1.0
            : (1.0 - pageDelta.abs() * 0.30).clamp(0.0, 1.0);

        return Opacity(
          opacity: pageOpacity,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Visual duduk tepat di atas judul, bukan mengambang di tengah
                // area video.
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: visual,
                  ),
                ),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 25.0,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: typography.body.copyWith(
                    // Bukan muted: di atas video, muted berhenti memenuhi
                    // 4.5:1 begitu scrim belum sepenuhnya pekat.
                    color: colors.ink.withValues(alpha: 0.78),
                    fontSize: 14.5,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Satu pilihan badge pada deretan slide terakhir.
class _RailSpec {
  final Widget Function(double size) build;

  const _RailSpec({required this.build});
}

/// Slide terakhir: tujuh badge keluar dari tengah lalu berbaris horizontal.
///
/// Badge aktif selalu tepat di tengah layar dan paling besar; badge lain
/// meredup dan mengecil. Mengetuk badge lain memindahkan posisi tengah ke
/// badge itu, dan deretan bergeser mengikutinya.
class _BadgeRail extends StatefulWidget {
  final bool active;
  final bool reduceMotion;

  const _BadgeRail({required this.active, required this.reduceMotion});

  @override
  State<_BadgeRail> createState() => _BadgeRailState();
}

class _BadgeRailState extends State<_BadgeRail> with TickerProviderStateMixin {
  static const double _passiveSize = 44.0;
  static const double _activeSize = 116.0;

  /// Negatif: badge samping saling bersentuhan (tanpa jarak) dan menempel ke
  /// badge tengah, bukan berjauhan.
  static const double _gap = -6.0;

  /// Jarak pusat badge tetangga dari badge aktif.
  static const double _neighborDistance =
      _activeSize / 2 + _gap + _passiveSize / 2;
  static const double _step = _passiveSize + _gap;

  /// Tiga badge di kiri, Qurafy Pro di tengah, tiga badge di kanan. Semua
  /// memakai lencana yang sudah ada di fitur milestone (bukan badge baru);
  /// mahkota memakai tier emas, bukan zamrud, supaya tidak ada tepi hijau.
  static final List<_RailSpec> _specs = [
    _RailSpec(build: (size) => _trophyByCode('streak_10', size)),
    _RailSpec(build: (size) => _trophyByCode('streak_30', size)),
    _RailSpec(build: (size) => _trophyByCode('streak_50', size)),
    _RailSpec(build: (size) => _trophyByCode('first_pro_member', size)),
    _RailSpec(
      build: (size) => TrophyBadge(
        target: 1,
        tier: TrophyTier.legendary,
        achieved: true,
        size: size,
        shape: TrophyShape.crown,
      ),
    ),
    _RailSpec(
      build: (size) => TrophyBadge(
        target: 3,
        tier: TrophyTier.legendary,
        achieved: true,
        size: size,
        shape: TrophyShape.crown,
      ),
    ),
    _RailSpec(build: (size) => _trophyByCode('dawn_guard', size)),
  ];

  static Widget _trophyByCode(String code, double size) {
    final trophy = milestoneTrophyByCode(code);
    if (trophy == null) return const SizedBox.shrink();

    return TrophyBadge(
      target: trophy.target,
      tier: trophy.tier,
      achieved: true,
      size: size,
      shape: trophy.shape,
      icon: trophy.icon,
      imageAsset: trophy.imageAsset,
      customLabel: trophy.customLabel ?? trophy.label,
      crownCount: trophy.crownCount,
      juzLevel: trophy.juzLevel,
      activityLevel: trophy.activityLevel,
      streakLevel: trophy.streakLevel,
    );
  }

  /// Qurafy Pro (indeks tengah) jadi yang aktif pertama.
  int _selected = 3;

  /// Urutan masuk: 3 kiri dari kiri, 3 kanan dari kanan, lalu badge tengah
  /// membesar dan berputar. Semua pelan dan berurutan.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  )..addListener(_tick);

  /// Animasi badge tengah (membesar, berputar, berkilau). Diputar ulang tiap
  /// kali badge diketuk.
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  )..addListener(_tick);

  Duration get _duration =>
      widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 480);

  void _tick() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _enter.addStatusListener(_onEnterStatus);
    if (widget.active && !widget.reduceMotion) _enter.forward(from: 0);
  }

  void _onEnterStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        widget.active &&
        !widget.reduceMotion) {
      _reveal.forward(from: 0);
    }
  }

  void _select(int index) {
    setState(() => _selected = index);
    if (!widget.reduceMotion) _reveal.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _BadgeRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _enter.value = 1;
      _reveal.value = 1;
      return;
    }
    if (widget.active && !oldWidget.active) _enter.forward(from: 0);
  }

  @override
  void dispose() {
    _enter.removeStatusListener(_onEnterStatus);
    _enter.dispose();
    _reveal.dispose();
    super.dispose();
  }

  double get _value => widget.reduceMotion ? 1.0 : _enter.value;

  /// 0..1 untuk satu badge samping; badge dekat tengah masuk lebih dulu.
  double _sideEntrance(int index) {
    if (widget.reduceMotion) return 1;
    final distance = (index - _selected).abs();
    final start = (distance - 1).clamp(0, 3) * 0.055;
    return Curves.easeOutCubic.transform(
      ((_value - start) / 0.50).clamp(0.0, 1.0),
    );
  }

  double _centerGrow(int index) {
    if (widget.reduceMotion) return 1;
    if (index != _selected) return 1;
    return Curves.easeOutCubic.transform(
      ((_value - 0.50) / 0.22).clamp(0.0, 1.0),
    );
  }

  double _offsetFor(int index) {
    if (index == _selected) return 0;
    if (index < _selected) {
      return -(_neighborDistance + (_selected - 1 - index) * _step);
    }
    return _neighborDistance + (index - _selected - 1) * _step;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _activeSize * 1.3,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final centerX = constraints.maxWidth / 2;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < _specs.length; i++)
                AnimatedPositioned(
                  duration: _duration,
                  curve: Curves.easeInOutCubic,
                  left:
                      centerX +
                      _offsetFor(i) -
                      (i == _selected ? _activeSize : _passiveSize) / 2,
                  top:
                      (_activeSize * 1.3 -
                          (i == _selected ? _activeSize : _passiveSize)) /
                      2,
                  // Slot badge aktif ikut membesar; kalau tidak, badge tengah
                  // dipaksa muat selebar slot badge kecil dan terlihat mengecil.
                  width: i == _selected ? _activeSize : _passiveSize,
                  height: i == _selected ? _activeSize : _passiveSize,
                  child: _railItem(i),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _railItem(int index) {
    final isCenter = index == _selected;
    final side = _sideEntrance(index);
    final grow = _centerGrow(index);
    final fromLeft = index < _selected;
    final entryShift = isCenter ? 0.0 : 180.0 * (1 - side);

    // Badge tengah memakai animasi yang sama dengan dialog pencapaian:
    // membesar, berputar 360 derajat, lalu berkilau. Progress-nya menyambung
    // setelah sisi kiri dan kanan masuk.
    final revealProgress = widget.reduceMotion ? 1.0 : _reveal.value;

    final Widget centered = isCenter
        ? TrophyRevealBadge(
            achieved: true,
            progress: revealProgress,
            ambientRotation: 0,
            radiantOpacity: 0,
            size: _activeSize,
            child: _specs[index].build(_activeSize),
          )
        : AnimatedOpacity(
            duration: _duration,
            curve: Curves.easeInOutCubic,
            opacity: 0.45,
            child: _specs[index].build(_passiveSize),
          );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _select(index),
      child: Transform.translate(
        offset: Offset(fromLeft ? -entryShift : entryShift, 0),
        child: Opacity(opacity: isCenter ? grow : side, child: centered),
      ),
    );
  }
}

/// Indikator halaman: titik kecil, titik aktif melebar setipis mungkin.
class _PageDots extends StatelessWidget {
  final int count;
  final int activeIndex;
  final bool animate;

  const _PageDots({
    required this.count,
    required this.activeIndex,
    required this.animate,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: animate
                ? const Duration(milliseconds: 220)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == activeIndex ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              // Indikator putih: aktif penuh, sisanya transparan.
              color: colors.ink.withValues(
                alpha: i == activeIndex ? 1.0 : 0.32,
              ),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

/// CTA: putih solid, dan di slide terakhir muncul dengan scale 0.96 -> 1.0.
class _CtaButton extends StatelessWidget {
  final bool isLast;
  final bool animate;
  final VoidCallback onPressed;
  final String label;

  const _CtaButton({
    required this.isLast,
    required this.animate,
    required this.onPressed,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(isLast),
      tween: Tween(begin: isLast && animate ? 0.96 : 1.0, end: 1.0),
      duration: animate ? const Duration(milliseconds: 240) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) => Opacity(
        opacity: isLast && animate ? scale : 1.0,
        child: Transform.scale(scale: scale, child: child),
      ),
      child: QfButton(
        onPressed: onPressed,
        variant: QfButtonVariant.light,
        size: QfButtonSize.lg,
        expand: true,
        label: label,
      ),
    );
  }
}

/// Logo Qurafy putih: di tengah saat video 1, mengecil dan pindah ke pojok
/// kiri atas saat video 2 mulai. Posisi dan ukuran memakai satu interpolasi
/// (bukan dua animasi terpisah).
class _SlideLogo extends StatelessWidget {
  static const String _asset = 'assets/logo.png';
  static const double _cornerSize = 28.0;
  static const double _cornerMargin = 22.0;

  final Animation<double> progress;

  const _SlideLogo({required this.progress});

  static final Widget _original = Image.asset(
    _asset,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.high,
  );

  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.paddingOf(context).top;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final centerSize = math.min(160.0, width * 0.34);

        return AnimatedBuilder(
          animation: progress,
          builder: (context, child) {
            final t = progress.value.clamp(0.0, 1.0);

            final size = centerSize + (_cornerSize - centerSize) * t;
            final centerX =
                width / 2 + ((_cornerMargin + _cornerSize / 2) - width / 2) * t;
            final centerY =
                height / 2 +
                ((safeTop + _cornerMargin + _cornerSize / 2) - height / 2) * t;

            return Stack(
              children: [
                Positioned(
                  left: centerX - size / 2,
                  top: centerY - size / 2,
                  width: size,
                  height: size,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Putih memudar bersamaan dengan perpindahan posisi;
                      // satu progress, bukan dua timeline.
                      Opacity(opacity: 1 - t, child: child!),
                      Opacity(opacity: t, child: _original),
                    ],
                  ),
                ),
              ],
            );
          },
          // Logo diwarnai putih saat runtime; tidak ada aset duplikat.
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            child: _original,
          ),
        );
      },
    );
  }
}
