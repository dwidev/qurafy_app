import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/mushaf_page.dart';
import '../bloc/mushaf/mushaf_page_cubit.dart';
import '../bloc/mushaf/mushaf_page_state.dart';

/// Reader mushaf 15 baris per halaman standar Madinah (Naskh).
///
/// Setiap baris di-justify rata kanan-kiri penuh (full width justification)
/// menggunakan distribusi spasi antarkata via `MainAxisAlignment.spaceBetween`
/// pada baris teks RTL, dengan penanda akhir ayat berbentuk roset geometris
/// Islam (Rub el Hizb) modern dan kemampuan zoom interaktif dengan panduan gestur.
class QuranMushafPage extends StatefulWidget {
  final int initialPage;

  /// Apakah tampilan ini dalam mode target jadwal plan (memiliki timer & progress target).
  final bool isPlanSchedule;

  /// Judul target plan jika dalam mode jadwal (mis. "Target Khatam").
  final String? planTitle;

  /// Rincian target bacaan (mis. "Al-Baqarah 1 → 10" atau "Halaman 3–5").
  final String? targetTitle;

  /// ID jadwal plan jika terikat ke sesi khatam.
  final String? scheduleId;

  /// Posisi awal bacaan.
  final Position? startPosition;

  /// Posisi akhir bacaan.
  final Position? endPosition;

  const QuranMushafPage({
    super.key,
    this.initialPage = 3,
    this.isPlanSchedule = false,
    this.planTitle,
    this.targetTitle,
    this.scheduleId,
    this.startPosition,
    this.endPosition,
  });

  @override
  State<QuranMushafPage> createState() => _QuranMushafPageState();
}

class _QuranMushafPageState extends State<QuranMushafPage>
    with TickerProviderStateMixin {
  bool _showOverlay = false;
  bool _hasConfirmedTarget = false;

  late PageController _pageController;
  late MushafPageCubit _mushafCubit;
  final TransformationController _transformController =
      TransformationController();
  late AnimationController _animController;
  Animation<Matrix4>? _zoomAnimation;

  Timer? _sessionTimer;
  int _secondsElapsed = 0;
  bool _isTimerRunning = false;

  int _activePage = 1;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _activePage = widget.initialPage;
    _pageController = PageController(initialPage: _activePage - 1);
    _mushafCubit = getIt<MushafPageCubit>();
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
    _mushafCubit.loadPage(_activePage);
    _showOverlay = widget.isPlanSchedule;
    _isTimerRunning = false;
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
      if (_isTimerRunning) {
        _sessionTimer?.cancel();
        _isTimerRunning = false;
      } else {
        _startSessionTimer();
      }
    });
  }

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mStr = minutes.toString().padLeft(2, '0');
    final sStr = seconds.toString().padLeft(2, '0');
    return '$mStr:$sStr';
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _transformController.removeListener(_handleTransformChange);
    _pageController.dispose();
    _animController.dispose();
    _transformController.dispose();
    _mushafCubit.close();
    super.dispose();
  }

  /// Menandai status zoom agar geser halaman tidak aktif saat halaman
  /// sedang diperbesar, sehingga pan pada kanvas tidak memicu pindah halaman.
  void _handleTransformChange() {
    final bool isZoomed = _transformController.value.getMaxScaleOnAxis() > 1.01;
    if (isZoomed != _isZoomed) {
      setState(() => _isZoomed = isZoomed);
    }
  }

  void _dismissOverlay() {
    if (_showOverlay) {
      setState(() => _showOverlay = false);
      if (widget.isPlanSchedule && !_hasConfirmedTarget) {
        _showTargetConfirmationDialog();
      }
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

  void _handleDoubleTap(TapDownDetails details) {
    _dismissOverlay();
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return BlocProvider.value(
      value: _mushafCubit,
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
                      return _MushafHeader(
                        surahName:
                            pageData?.surahsOnPage.firstOrNull?.nameSimple ??
                            '',
                        surahNameArabic:
                            pageData?.surahsOnPage.firstOrNull?.nameArabic ??
                            '',
                        pageNumber: pageData?.pageNumber ?? _activePage,
                        juzNumber: pageData?.juzNumber ?? 1,
                        isPlanSchedule: widget.isPlanSchedule,
                        planTitle: widget.planTitle,
                        targetTitle: widget.targetTitle,
                        timerText: _formatTimer(_secondsElapsed),
                        isTimerRunning: _isTimerRunning,
                        onToggleTimer: _toggleTimer,
                        onBackPressed: () => context.pop(),
                      );
                    },
                  ),
                  Expanded(child: _buildBody()),
                ],
              ),
            ),
            BlocBuilder<MushafPageCubit, MushafPageState>(
              bloc: _mushafCubit,
              builder: (context, state) {
                if (_showOverlay && state is! MushafPageLoading) {
                  return Positioned.fill(
                    child: _MushafGestureHintOverlay(
                      onDismiss: _dismissOverlay,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final colors = context.colors;
    final targetPage = widget.endPosition?.page;
    final maxAllowedPage = (widget.isPlanSchedule && targetPage != null)
        ? math.min(604, math.max(widget.initialPage, targetPage))
        : 604;

    return PageView.builder(
      controller: _pageController,
      reverse: true,
      physics: _isZoomed
          ? const NeverScrollableScrollPhysics()
          : const ClampingScrollPhysics(),
      itemCount: maxAllowedPage,
      onPageChanged: (index) {
        _dismissOverlay();
        final pageNumber = index + 1;
        setState(() => _activePage = pageNumber);
        _mushafCubit.loadPage(pageNumber);
      },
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
                  onInteractionStart: (_) => _dismissOverlay(),
                  child: _MushafMadinahPage(
                    pageData: cached,
                    targetEndPosition: widget.isPlanSchedule
                        ? widget.endPosition
                        : null,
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

/// Header reader mushaf modern: mendukung mode baca langsung dan mode schedule plan dengan timer.
class _MushafHeader extends StatelessWidget {
  final String surahName;
  final String surahNameArabic;
  final int pageNumber;
  final int juzNumber;
  final bool isPlanSchedule;
  final String? planTitle;
  final String? targetTitle;
  final String timerText;
  final bool isTimerRunning;
  final VoidCallback onToggleTimer;
  final VoidCallback onBackPressed;

  const _MushafHeader({
    required this.surahName,
    required this.surahNameArabic,
    required this.pageNumber,
    required this.juzNumber,
    required this.isPlanSchedule,
    this.planTitle,
    this.targetTitle,
    required this.timerText,
    required this.isTimerRunning,
    required this.onToggleTimer,
    required this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 0.8)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space3,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    LucideIcons.chevronLeft,
                    color: colors.ink,
                    size: 22,
                  ),
                  onPressed: onBackPressed,
                  tooltip: 'Kembali',
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: QurafySpacing.space1),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            surahName,
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              fontSize: 14.5,
                            ),
                          ),
                          if (surahNameArabic.isNotEmpty) ...[
                            const SizedBox(width: QurafySpacing.space2),
                            Text(
                              surahNameArabic,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: 'Scheherazade New',
                                fontFamilyFallback: const [
                                  'Noto Naskh Arabic',
                                  'serif',
                                ],
                                fontSize: 15.0,
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Juz $juzNumber  •  Halaman $pageNumber',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isPlanSchedule)
                  InkWell(
                    onTap: onToggleTimer,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isTimerRunning
                              ? colors.accent.withValues(alpha: 0.35)
                              : colors.edgeSoft,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isTimerRunning
                                ? LucideIcons.timer
                                : LucideIcons.pause,
                            size: 13,
                            color: isTimerRunning
                                ? colors.accent
                                : colors.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timerText,
                            style: typography.caption.copyWith(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (isPlanSchedule)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: 6.0,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  top: BorderSide(color: colors.edgeSoft, width: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accentFaint,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'TARGET JADWAL',
                      style: typography.caption.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: colors.accentDeep,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Expanded(
                    child: Text(
                      targetTitle ??
                          planTitle ??
                          'Selesaikan target bacaan hari ini',
                      style: typography.caption.copyWith(
                        fontSize: 11.5,
                        color: colors.ink,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Overlay full-screen panduan gestur mushaf dengan animasi clean, modern, & elegant.
class _MushafGestureHintOverlay extends StatefulWidget {
  final VoidCallback onDismiss;

  const _MushafGestureHintOverlay({required this.onDismiss});

  @override
  State<_MushafGestureHintOverlay> createState() =>
      _MushafGestureHintOverlayState();
}

class _MushafGestureHintOverlayState extends State<_MushafGestureHintOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onDismiss,
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space6),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final t = _controller.value;
                    double pinchSpread = 0.0;
                    double doubleTapPulse = 0.0;
                    double tapOpacity = 0.0;
                    bool isPinchPhase = t < 0.52;

                    if (isPinchPhase) {
                      final p = t / 0.52;
                      pinchSpread = math.sin(p * math.pi);
                    } else {
                      final p = (t - 0.52) / 0.48;
                      if (p < 0.45) {
                        doubleTapPulse = p / 0.45;
                        tapOpacity = 1.0 - doubleTapPulse;
                      } else if (p > 0.52 && p < 0.97) {
                        doubleTapPulse = (p - 0.52) / 0.45;
                        tapOpacity = 1.0 - doubleTapPulse;
                      }
                    }

                    return SizedBox(
                      width: 180,
                      height: 140,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (!isPinchPhase && tapOpacity > 0.02)
                            Container(
                              width: 32 + (doubleTapPulse * 54),
                              height: 32 + (doubleTapPulse * 54),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.accent.withValues(
                                    alpha: tapOpacity * 0.85,
                                  ),
                                  width: 2.0,
                                ),
                              ),
                            ),
                          CustomPaint(
                            size: const Size(180, 140),
                            painter: _CleanGestureMotionPainter(
                              accentColor: colors.accent,
                              pinchSpread: pinchSpread,
                              isPinchPhase: isPinchPhase,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: QurafySpacing.space5),
                Text(
                  'Perbesar Halaman Mushaf',
                  textAlign: TextAlign.center,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 20.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                  ),
                  child: Text(
                    'Cubit 2 jari untuk memperbesar ayat,\natau ketuk 2× untuk fokus langsung ke baris.',
                    textAlign: TextAlign.center,
                    style: typography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 14.0,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space8),
                InkWell(
                  onTap: widget.onDismiss,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space8,
                      vertical: QurafySpacing.space3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.20),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      'Mulai Membaca',
                      style: typography.body.copyWith(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.0,
                      ),
                    ),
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

/// CustomPainter untuk animasi visual gesture motion yang bersih, modern, dan presisi.
class _CleanGestureMotionPainter extends CustomPainter {
  final Color accentColor;
  final double pinchSpread;
  final bool isPinchPhase;

  const _CleanGestureMotionPainter({
    required this.accentColor,
    required this.pinchSpread,
    required this.isPinchPhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    if (isPinchPhase) {
      final offsetDist = 22.0 + (pinchSpread * 32.0);
      final p1 = Offset(cx - offsetDist * 0.8, cy + offsetDist * 0.7);
      final p2 = Offset(cx + offsetDist * 0.8, cy - offsetDist * 0.7);

      final trackPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawLine(p1, p2, trackPaint);

      final arrowPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final p1Out = Offset(p1.dx - 12, p1.dy + 10);
      canvas.drawLine(p1, p1Out, arrowPaint);
      canvas.drawLine(Offset(p1Out.dx + 6, p1Out.dy), p1Out, arrowPaint);
      canvas.drawLine(Offset(p1Out.dx, p1Out.dy - 6), p1Out, arrowPaint);

      final p2Out = Offset(p2.dx + 12, p2.dy - 10);
      canvas.drawLine(p2, p2Out, arrowPaint);
      canvas.drawLine(Offset(p2Out.dx - 6, p2Out.dy), p2Out, arrowPaint);
      canvas.drawLine(Offset(p2Out.dx, p2Out.dy + 6), p2Out, arrowPaint);

      _drawTouchPoint(canvas, p1, accentColor);
      _drawTouchPoint(canvas, p2, accentColor);
    } else {
      _drawTouchPoint(canvas, Offset(cx, cy), accentColor);
    }
  }

  void _drawTouchPoint(Canvas canvas, Offset pos, Color color) {
    canvas.drawCircle(
      pos,
      14.0,
      Paint()
        ..color = color.withValues(alpha: 0.20)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      pos,
      14.0,
      Paint()
        ..color = color.withValues(alpha: 0.60)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      pos,
      6.0,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _CleanGestureMotionPainter oldDelegate) {
    return oldDelegate.pinchSpread != pinchSpread ||
        oldDelegate.isPinchPhase != isPinchPhase ||
        oldDelegate.accentColor != accentColor;
  }
}

/// Menentukan apakah kata tertentu berada setelah posisi target bacaan hari ini.
bool _isWordAfterTarget(MushafWord word, Position? endPosition) {
  if (endPosition == null) return false;
  if (word.pageNumber < endPosition.page) return false;
  if (word.pageNumber > endPosition.page) return true;
  if (word.surahId > endPosition.surah) return true;
  if (word.surahId < endPosition.surah) return false;
  final ayah =
      word.ayahNumber ??
      int.tryParse(word.verseKey.split(':').lastOrNull ?? '');
  if (ayah == null) return false;
  return ayah > endPosition.verse;
}

/// Satu halaman mushaf Madinah: tepat 15 baris presisi.
class _MushafMadinahPage extends StatelessWidget {
  final MushafPage pageData;
  final Position? targetEndPosition;

  const _MushafMadinahPage({required this.pageData, this.targetEndPosition});

  bool get _hasBlurredContent {
    if (targetEndPosition == null) return false;
    if (pageData.pageNumber < targetEndPosition!.page) return false;
    for (final line in pageData.lines) {
      for (final word in line.words) {
        if (_isWordAfterTarget(word, targetEndPosition)) {
          return true;
        }
      }
    }
    for (final surah in pageData.surahsOnPage) {
      if (surah.id > targetEndPosition!.surah) {
        return true;
      }
    }
    return false;
  }

  Widget _buildSlotWidget(
    BuildContext context,
    MushafPageSlot slot,
    Position? targetEnd,
  ) {
    final isSlotAfterTarget =
        targetEnd != null &&
        slot.surahId != null &&
        slot.surahId! > targetEnd.surah;

    Widget child = switch (slot.type) {
      MushafSlotType.verse => _MushafJustifiedLineRow(
        line: slot.line!,
        targetEndPosition: targetEnd,
      ),
      MushafSlotType.surahHeader => _MushafSurahHeaderLine(
        surahId: slot.surahId ?? 1,
        pageData: pageData,
      ),
      MushafSlotType.bismillah => const _MushafBismillahLine(),
      MushafSlotType.blank => const SizedBox.shrink(),
    };

    if (isSlotAfterTarget && slot.type != MushafSlotType.verse) {
      child = Opacity(
        opacity: 0.28,
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
          child: child,
        ),
      );
    }

    return child;
  }

  @override
  Widget build(BuildContext context) {
    if (pageData.pageNumber == 1 || pageData.pageNumber == 2) {
      return _MushafOpeningSpreadPage(
        pageData: pageData,
        targetEndPosition: targetEndPosition,
      );
    }

    final colors = context.colors;
    final typography = context.typography;
    final slots = pageData.resolve15Slots();
    final hasBlur = _hasBlurredContent;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CustomPaint(
                foregroundPainter: _MushafPageFramePainter(
                  color: colors.accent.withValues(alpha: 0.50),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(color: colors.surface),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < slots.length; i++)
                        Expanded(
                          child: Container(
                            alignment: Alignment.center,
                            padding: EdgeInsets.symmetric(
                              horizontal: slots[i].type == MushafSlotType.verse
                                  ? 4.0
                                  : 0.0,
                            ),
                            decoration: i < slots.length - 1
                                ? BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: colors.accent.withValues(
                                          alpha: 0.12,
                                        ),
                                        width: 0.7,
                                      ),
                                    ),
                                  )
                                : null,
                            child: _buildSlotWidget(
                              context,
                              slots[i],
                              targetEndPosition,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            _PageNumberFooter(pageNumber: pageData.pageNumber),
          ],
        ),
        if (hasBlur)
          Positioned(
            left: QurafySpacing.space6,
            right: QurafySpacing.space6,
            bottom: 36.0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space3,
                  vertical: QurafySpacing.space2,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.lock, size: 14.0, color: colors.muted),
                    const SizedBox(width: QurafySpacing.space2),
                    Text(
                      'Bagian Besok',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Tampilan khusus modern terbingkai ornamen mushaf untuk Halaman 1 (Al-Fatihah)
/// dan Halaman 2 (Al-Baqarah 1-5).
class _MushafOpeningSpreadPage extends StatelessWidget {
  final MushafPage pageData;
  final Position? targetEndPosition;

  const _MushafOpeningSpreadPage({
    required this.pageData,
    this.targetEndPosition,
  });

  bool get _hasBlurredContent {
    if (targetEndPosition == null) return false;
    if (pageData.pageNumber < targetEndPosition!.page) return false;
    for (final line in pageData.lines) {
      for (final word in line.words) {
        if (_isWordAfterTarget(word, targetEndPosition)) {
          return true;
        }
      }
    }
    for (final surah in pageData.surahsOnPage) {
      if (surah.id > targetEndPosition!.surah) {
        return true;
      }
    }
    return false;
  }

  Widget _buildOpeningSlot(
    BuildContext context, {
    required List<MushafPageSlot> contentSlots,
    required int index,
    required int topBlankRows,
    required int surahId,
    required Color accent,
  }) {
    final int contentIndex = index - topBlankRows;

    if (contentIndex < 0 || contentIndex >= contentSlots.length) {
      return _MushafBlankOrnament(color: accent, alternate: index.isEven);
    }

    final slot = contentSlots[contentIndex];

    return switch (slot.type) {
      MushafSlotType.verse => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: _MushafJustifiedLineRow(
          line: slot.line!,
          targetEndPosition: targetEndPosition,
        ),
      ),
      MushafSlotType.surahHeader => _MushafSurahHeaderLine(
        surahId: slot.surahId ?? surahId,
        pageData: pageData,
      ),
      MushafSlotType.bismillah => const _MushafBismillahLine(),
      MushafSlotType.blank => _MushafBlankOrnament(
        color: accent,
        alternate: index.isEven,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hasBlur = _hasBlurredContent;

    final surahId = pageData.pageNumber == 1 ? 1 : 2;
    final slots = pageData.resolve15Slots();
    final contentSlots = slots
        .where((slot) => slot.type != MushafSlotType.blank)
        .toList();
    final int blankRows = (15 - contentSlots.length).clamp(0, 15);
    final int topBlankRows = blankRows ~/ 2;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CustomPaint(
                foregroundPainter: _MushafPageFramePainter(
                  color: colors.accent.withValues(alpha: 0.50),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(color: colors.surface),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < 15; i++)
                        Expanded(
                          child: Container(
                            alignment: Alignment.center,
                            decoration: i < 14
                                ? BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: colors.accent.withValues(
                                          alpha: 0.12,
                                        ),
                                        width: 0.7,
                                      ),
                                    ),
                                  )
                                : null,
                            child: _buildOpeningSlot(
                              context,
                              contentSlots: contentSlots,
                              index: i,
                              topBlankRows: topBlankRows,
                              surahId: surahId,
                              accent: colors.accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            _PageNumberFooter(pageNumber: pageData.pageNumber),
          ],
        ),
        if (hasBlur)
          Positioned(
            left: QurafySpacing.space6,
            right: QurafySpacing.space6,
            bottom: 36.0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space3,
                  vertical: QurafySpacing.space2,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.lock, size: 14.0, color: colors.muted),
                    const SizedBox(width: QurafySpacing.space2),
                    Text(
                      'Bagian Besok',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Banner dekoratif informasi surah untuk baris pemisah antarsurah pada mushaf.
class _MushafSurahHeaderLine extends StatelessWidget {
  final int surahId;
  final MushafPage pageData;

  const _MushafSurahHeaderLine({required this.surahId, required this.pageData});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final surahOnPage = pageData.surahsOnPage
        .where((s) => s.id == surahId)
        .firstOrNull;

    final surahMeta = quranSurahs.where((s) => s.number == surahId).firstOrNull;

    final arabicName = surahOnPage?.nameArabic ?? surahMeta?.arabicName ?? '';
    final totalVerses = surahMeta?.totalVerses ?? 0;
    final revelation = surahMeta?.revelation ?? '';

    return Container(
      width: double.infinity,
      color: colors.accentSoft,
      child: CustomPaint(
        painter: _SurahBandPainter(
          color: colors.accent.withValues(alpha: 0.30),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '$totalVerses Ayat',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: colors.muted,
                ),
              ),
              const SizedBox(width: 8.0),
              _MushafStarMark(
                size: 7.0,
                color: colors.accent.withValues(alpha: 0.45),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'سُورَةُ $arabicName',
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: 'Scheherazade New',
                      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: colors.ink,
                    ),
                  ),
                ),
              ),
              _MushafStarMark(
                size: 7.0,
                color: colors.accent.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 8.0),
              Text(
                revelation,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bingkai sulur geometris islami pada tepi atas dan bawah pita judul surah.
class _SurahBandPainter extends CustomPainter {
  final Color color;

  const _SurahBandPainter({required this.color});

  static const double _stripHeight = 4.0;
  static const double _cellWidth = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    final dot = Paint()..color = color;

    _paintLozenges(canvas, size: size, y: 3.0, stroke: stroke, dot: dot);
    _paintLozenges(
      canvas,
      size: size,
      y: size.height - _stripHeight - 3.0,
      stroke: stroke,
      dot: dot,
    );
  }

  void _paintLozenges(
    Canvas canvas, {
    required Size size,
    required double y,
    required Paint stroke,
    required Paint dot,
  }) {
    final double mid = y + _stripHeight / 2;

    for (double x = 0; x < size.width; x += _cellWidth) {
      final path = Path()
        ..moveTo(x, mid)
        ..lineTo(x + _cellWidth / 2, y)
        ..lineTo(x + _cellWidth, mid)
        ..lineTo(x + _cellWidth / 2, y + _stripHeight)
        ..close();
      canvas.drawPath(path, stroke);
      canvas.drawCircle(Offset(x + _cellWidth / 2, mid), 0.6, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _SurahBandPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Bintang delapan sudut (Khatim) sebagai pemisah ornamen islami.
class _MushafStarMark extends StatelessWidget {
  final double size;
  final Color color;

  const _MushafStarMark({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _EightPointStarPainter(color: color),
    );
  }
}

/// Pelukis bintang geometris delapan sudut bergaris tipis.
class _EightPointStarPainter extends CustomPainter {
  final Color color;

  const _EightPointStarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2;
    final inner = outer * 0.42;

    final path = Path();
    for (int i = 0; i < 16; i++) {
      final angle = i * math.pi / 8 - math.pi / 2;
      final radius = i.isEven ? outer : inner;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.drawCircle(center, inner * 0.34, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _EightPointStarPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Garis rambut berujung ornamen berlian, dipakai sebagai pengapit pita surah
/// dan kaligrafi Bismillah.
class _MushafOrnamentalRule extends StatelessWidget {
  final Color color;
  final bool ornamentAtEnd;

  const _MushafOrnamentalRule({
    required this.color,
    required this.ornamentAtEnd,
  });

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(height: 0.8, color: color.withValues(alpha: 0.55)),
    );
    final ornament = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7.0),
      child: _MushafOrnamentMark(color: color),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: ornamentAtEnd ? [line, ornament] : [ornament, line],
    );
  }
}

/// Ornamen berlian kecil pemisah pada pita judul surah mushaf.
class _MushafOrnamentMark extends StatelessWidget {
  final Color color;

  const _MushafOrnamentMark({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6.0),
      child: CustomPaint(
        size: const Size(9.0, 9.0),
        painter: _DiamondPainter(color: color),
      ),
    );
  }
}

/// Pelukis belah ketupat berongga dengan titik pusat, dipakai sebagai ornamen pita.
class _DiamondPainter extends CustomPainter {
  final Color color;

  const _DiamondPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    canvas.drawCircle(center, 1.1, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DiamondPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Bingkai halaman mushaf yang bersih: dua garis rambut tipis dengan roset
/// bintang delapan sudut di setiap penjuru dan belah ketupat kecil di tengah
/// setiap sisi.
class _MushafPageFramePainter extends CustomPainter {
  final Color color;

  const _MushafPageFramePainter({required this.color});

  static const double _inset = 1.0;
  static const double _gap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Rect.fromLTWH(
      _inset,
      _inset,
      size.width - _inset * 2,
      size.height - _inset * 2,
    );
    canvas.drawRect(
      outer,
      Paint()
        ..color = color.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    final innerInset = _inset + _gap;
    final inner = Rect.fromLTWH(
      innerInset,
      innerInset,
      size.width - innerInset * 2,
      size.height - innerInset * 2,
    );
    canvas.drawRect(
      inner,
      Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );

    final rosette = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (final Offset corner in <Offset>[
      Offset(innerInset, innerInset),
      Offset(size.width - innerInset, innerInset),
      Offset(innerInset, size.height - innerInset),
      Offset(size.width - innerInset, size.height - innerInset),
    ]) {
      canvas.drawPath(_starPath(corner, 4.6, 2.0), rosette);
    }

    final diamond = Paint()
      ..color = color.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (final Offset mid in <Offset>[
      Offset(size.width / 2, innerInset),
      Offset(size.width / 2, size.height - innerInset),
      Offset(innerInset, size.height / 2),
      Offset(size.width - innerInset, size.height / 2),
    ]) {
      canvas.drawPath(_diamondPath(mid, 2.4), diamond);
    }
  }

  Path _starPath(Offset center, double outerRadius, double innerRadius) {
    final path = Path();
    for (int i = 0; i < 16; i++) {
      final double angle = i * math.pi / 8 - math.pi / 2;
      final double r = i.isEven ? outerRadius : innerRadius;
      final Offset point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  Path _diamondPath(Offset center, double radius) {
    return Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _MushafPageFramePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Baris kosong berornamen pada halaman pembuka: sulur simetris dengan
/// medali bintang kecil, memberi isi pada ruang kosong tanpa mengganggu ayat.
class _MushafBlankOrnament extends StatelessWidget {
  final Color color;
  final bool alternate;

  const _MushafBlankOrnament({required this.color, required this.alternate});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BlankRowOrnamentPainter(
        color: color.withValues(alpha: 0.22),
        alternate: alternate,
      ),
      child: const SizedBox.expand(),
    );
  }
}

/// Pelukis ornamen baris kosong: sulur ganda simetris dengan medali bintang
/// di tengah, digambar sangat tipis sebagai hiasan latar.
class _BlankRowOrnamentPainter extends CustomPainter {
  final Color color;
  final bool alternate;

  const _BlankRowOrnamentPainter({
    required this.color,
    required this.alternate,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    const double medalRadius = 3.4;
    const double gap = 7.0;
    const double inset = 10.0;

    final double inner = medalRadius + gap;

    for (final int direction in <int>[-1, 1]) {
      final double startX = center.dx + direction * inner;
      final double endX = direction < 0 ? inset : size.width - inset;

      final path = Path()
        ..moveTo(startX, center.dy)
        ..cubicTo(
          startX + direction * 14.0,
          center.dy,
          startX + direction * 22.0,
          center.dy + (alternate ? 4.0 : -4.0),
          startX + direction * 38.0,
          center.dy + (alternate ? 4.0 : -4.0),
        )
        ..cubicTo(
          startX + direction * 54.0,
          center.dy + (alternate ? 4.0 : -4.0),
          startX + direction * 60.0,
          center.dy,
          endX,
          center.dy,
        );
      canvas.drawPath(path, stroke);
    }

    canvas.drawPath(_starPath(center, medalRadius), stroke);
  }

  Path _starPath(Offset center, double radius) {
    final path = Path();
    for (int i = 0; i < 16; i++) {
      final double angle = i * math.pi / 8 - math.pi / 2;
      final double r = i.isEven ? radius : radius * 0.45;
      final Offset point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _BlankRowOrnamentPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alternate != alternate;
}

/// Baris kaligrafi Bismillah pembuka surah mushaf.
class _MushafBismillahLine extends StatelessWidget {
  const _MushafBismillahLine();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ornamentColor = colors.accent.withValues(alpha: 0.45);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: _MushafOrnamentalRule(
              color: ornamentColor,
              ornamentAtEnd: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Scheherazade New',
                fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                fontSize: 20.0,
                height: 1.0,
                color: colors.ink,
              ),
            ),
          ),
          Expanded(
            child: _MushafOrnamentalRule(
              color: ornamentColor,
              ornamentAtEnd: false,
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris mushaf Madinah dengan justified rata kanan-kiri penuh tanpa nomor baris.
///
/// Bila lebar teks baris melebihi batas horizontal kontainer, baris diskalakan
/// proporsional via [FittedBox] agar tidak terjadi overflow tanpa mengubah susunan
/// dan urutan kata antarbaris mushaf.
class _MushafJustifiedLineRow extends StatelessWidget {
  final MushafLine line;
  final Position? targetEndPosition;

  const _MushafJustifiedLineRow({required this.line, this.targetEndPosition});

  @override
  Widget build(BuildContext context) {
    if (line.words.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;

    final arabicStyle = TextStyle(
      fontSize: 21.0,
      fontFamily: 'Scheherazade New',
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
      height: 1.0,
      color: colors.ink,
    );

    final wordWidgets = <Widget>[];
    double wordsTotalWidth = 0.0;

    for (final word in line.words) {
      final isBlurred = _isWordAfterTarget(word, targetEndPosition);
      Widget wordWidget;

      if (word.isAyahEnd) {
        wordWidget = _ModernAyahBadge(ayahNumber: word.ayahNumber ?? 0);
        wordsTotalWidth += 29.0;
      } else {
        final cleanText = word.text.replaceAllMapped(
          RegExp(r'\s+([\u06D6-\u06ED])'),
          (m) => m.group(1)!,
        );
        wordWidget = Text(
          cleanText,
          textDirection: TextDirection.rtl,
          style: arabicStyle,
          maxLines: 1,
          softWrap: false,
        );
        final tp = TextPainter(
          text: TextSpan(text: cleanText, style: arabicStyle),
          textDirection: TextDirection.rtl,
        )..layout();
        wordsTotalWidth += tp.width;
      }

      if (isBlurred) {
        wordWidget = Opacity(
          opacity: 0.28,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
            child: wordWidget,
          ),
        );
      }

      wordWidgets.add(wordWidget);
    }

    const double minGap = 2.0;
    final int gapCount = math.max(0, line.words.length - 1);
    final double requiredWidth = wordsTotalWidth + (gapCount * minGap);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;

        if (availableWidth > 0 && requiredWidth > availableWidth) {
          return SizedBox(
            width: availableWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: SizedBox(
                width: requiredWidth,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: wordWidgets,
                  ),
                ),
              ),
            ),
          );
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: wordWidgets,
          ),
        );
      },
    );
  }
}

/// Lencana penanda akhir ayat bergaya medali geometris Islam modern (Rub el Hizb 8 sudut).
class _ModernAyahBadge extends StatelessWidget {
  final int ayahNumber;

  const _ModernAyahBadge({required this.ayahNumber});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.0),
      child: CustomPaint(
        size: const Size(25.0, 25.0),
        painter: _AyahRosettePainter(
          fillColor: colors.accentFaint,
          borderColor: colors.accent.withValues(alpha: 0.50),
          innerRingColor: colors.accent.withValues(alpha: 0.30),
          dotColor: colors.accentDeep,
        ),
        child: SizedBox(
          width: 25.0,
          height: 25.0,
          child: Center(
            child: Text(
              _arabicDigits(ayahNumber),
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Scheherazade New',
                fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: colors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// CustomPainter roset 8 sudut geometris Islam (Rub el Hizb) bergaris presisi.
class _AyahRosettePainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final Color innerRingColor;
  final Color dotColor;

  const _AyahRosettePainter({
    required this.fillColor,
    required this.borderColor,
    required this.innerRingColor,
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rOuter = size.width * 0.48;
    final rInner = size.width * 0.38;

    final starPath = Path();
    for (int i = 0; i < 16; i++) {
      final angle = i * math.pi / 8 - math.pi / 2;
      final radius = (i % 2 == 0) ? rOuter : rInner;
      final x = cx + radius * math.cos(angle);
      final y = cy + radius * math.sin(angle);
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(starPath, fillPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawPath(starPath, borderPaint);

    final innerRingPaint = Paint()
      ..color = innerRingColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    canvas.drawCircle(Offset(cx, cy), size.width * 0.28, innerRingPaint);

    final dotPaint = Paint()
      ..color = dotColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    final dotDist = size.width * 0.33;
    canvas.drawCircle(Offset(cx, cy - dotDist), 0.7, dotPaint);
    canvas.drawCircle(Offset(cx, cy + dotDist), 0.7, dotPaint);
    canvas.drawCircle(Offset(cx - dotDist, cy), 0.7, dotPaint);
    canvas.drawCircle(Offset(cx + dotDist, cy), 0.7, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _AyahRosettePainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.innerRingColor != innerRingColor ||
        oldDelegate.dotColor != dotColor;
  }
}

/// Nomor halaman mushaf di footer — angka Arab-Indic, rata tengah.
class _PageNumberFooter extends StatelessWidget {
  final int pageNumber;

  const _PageNumberFooter({required this.pageNumber});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: QurafySpacing.space1),
      child: Center(
        child: Text(
          _arabicDigits(pageNumber),
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontSize: 14.0,
            fontFamily: 'Scheherazade New',
            fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
            color: context.colors.faint,
          ),
        ),
      ),
    );
  }
}

/// Mengubah angka latin menjadi digit Arab-Indic (٠١٢…).
String _arabicDigits(int value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value.toString().split('').map((c) => digits[int.parse(c)]).join();
}
