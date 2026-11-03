import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import 'mushaf_page_data.dart';

/// Reader mushaf 15 baris per halaman standar Madinah (Naskh).
///
/// Setiap baris di-justify rata kanan-kiri penuh (full width justification)
/// menggunakan distribusi spasi antarkata via `MainAxisAlignment.spaceBetween`
/// pada baris teks RTL, dengan penanda akhir ayat berbentuk roset geometris
/// Islam (Rub el Hizb) modern dan kemampuan zoom interaktif dengan panduan gestur.
class QfMushafView extends StatefulWidget {
  final int initialPage;

  /// Apakah tampilan ini dalam mode target jadwal plan (memiliki timer & progress target).
  final bool isPlanSchedule;

  /// Judul target bacaan jika dalam mode jadwal plan (mis. "Target Hari Ini: Hlm 3 - 5").
  final String? planTitle;

  const QfMushafView({
    super.key,
    this.initialPage = 3,
    this.isPlanSchedule = false,
    this.planTitle,
  });

  @override
  State<QfMushafView> createState() => _QfMushafViewState();
}

class _QfMushafViewState extends State<QfMushafView>
    with TickerProviderStateMixin {
  MushafPageData? _pageData;
  bool _isLoading = true;
  String? _error;
  bool _showOverlay = true;

  late PageController _pageController;
  final TransformationController _transformController =
      TransformationController();
  late AnimationController _animController;
  Animation<Matrix4>? _zoomAnimation;

  // State timer & sesi baca
  Timer? _sessionTimer;
  int _secondsElapsed = 0;
  bool _isTimerRunning = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 250),
        )..addListener(() {
          if (_zoomAnimation != null) {
            _transformController.value = _zoomAnimation!.value;
          }
        });
    _loadPage();
    _startSessionTimer();
  }

  void _startSessionTimer() {
    _isTimerRunning = true;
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
    _pageController.dispose();
    _animController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _dismissOverlay() {
    if (_showOverlay) {
      setState(() => _showOverlay = false);
    }
  }

  void _handleDoubleTap(TapDownDetails details) {
    _dismissOverlay();
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final Matrix4 endMatrix;

    if (currentScale > 1.05) {
      // Zoom out kembali ke 1.0 (reset)
      endMatrix = Matrix4.identity();
    } else {
      // Zoom in 2.0x fokus pada titik tap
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

  Future<void> _loadPage() async {
    try {
      final raw = await rootBundle.loadString('assets/quran/dummy-page-3.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final data = MushafPageData.fromJson(json);
      if (mounted) {
        setState(() {
          _pageData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: Column(
              children: [
                _MushafHeader(
                  surahName:
                      _pageData?.surahsOnPage.firstOrNull?.nameSimple ?? '',
                  surahNameArabic:
                      _pageData?.surahsOnPage.firstOrNull?.nameArabic ?? '',
                  pageNumber: _pageData?.pageNumber ?? widget.initialPage,
                  juzNumber: _pageData?.juzNumber ?? 1,
                  isPlanSchedule: widget.isPlanSchedule,
                  planTitle: widget.planTitle,
                  timerText: _formatTimer(_secondsElapsed),
                  isTimerRunning: _isTimerRunning,
                  onToggleTimer: _toggleTimer,
                  onBackPressed: () => context.pop(),
                ),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
          if (_showOverlay && !_isLoading && _error == null)
            Positioned.fill(
              child: _MushafGestureHintOverlay(onDismiss: _dismissOverlay),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final colors = context.colors;

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: colors.accent));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(QurafySpacing.space6),
          child: Text(
            'Gagal memuat: $_error',
            textAlign: TextAlign.center,
            style: context.typography.caption.copyWith(color: colors.muted),
          ),
        ),
      );
    }

    final data = _pageData;
    if (data == null) return const SizedBox.shrink();

    return PageView.builder(
      controller: _pageController,
      reverse: true,
      itemCount: 604,
      onPageChanged: (_) => _dismissOverlay(),
      itemBuilder: (context, index) {
        return GestureDetector(
          onDoubleTapDown: _handleDoubleTap,
          child: InteractiveViewer(
            transformationController: _transformController,
            minScale: 1.0,
            maxScale: 3.5,
            clipBehavior: Clip.hardEdge,
            onInteractionStart: (_) => _dismissOverlay(),
            child: _MushafMadinahPage(pageData: data),
          ),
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
          // Baris Utama Header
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
                // Pill Timer Sesi Baca (Modern & Elegan)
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
                          color: isTimerRunning ? colors.accent : colors.muted,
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
          // Sub-bar Target Plan (Khusus jika mode jadwal plan aktif)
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
                      planTitle ?? 'Selesaikan target bacaan hari ini',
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
                // Ilustrasi Animasi Gestur Bersih & Modern (Clean Touch Vector)
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final t = _controller.value;
                    double pinchSpread = 0.0;
                    double doubleTapPulse = 0.0;
                    double tapOpacity = 0.0;
                    bool isPinchPhase = t < 0.52;

                    if (isPinchPhase) {
                      // Fase 1: Pinch (dua titik sentuh bergerak merenggang & merapat)
                      final p = t / 0.52;
                      pinchSpread = math.sin(p * math.pi);
                    } else {
                      // Fase 2: Double tap (dua gelombang ripple berurutan)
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
                          // Ripple waves saat fase double tap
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
                          // Garis lintasan & dua titik sentuh (pinch indicator)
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
      // Dua titik sentuh bergerak merenggang diagonal (Pinch to Zoom)
      final offsetDist = 22.0 + (pinchSpread * 32.0);
      final p1 = Offset(cx - offsetDist * 0.8, cy + offsetDist * 0.7);
      final p2 = Offset(cx + offsetDist * 0.8, cy - offsetDist * 0.7);

      // Garis lintasan putus-putus halus antara 2 titik
      final trackPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawLine(p1, p2, trackPaint);

      // Panah indikator arah gerakan di luar kedua titik
      final arrowPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      // Panah luar p1
      final p1Out = Offset(p1.dx - 12, p1.dy + 10);
      canvas.drawLine(p1, p1Out, arrowPaint);
      canvas.drawLine(Offset(p1Out.dx + 6, p1Out.dy), p1Out, arrowPaint);
      canvas.drawLine(Offset(p1Out.dx, p1Out.dy - 6), p1Out, arrowPaint);

      // Panah luar p2
      final p2Out = Offset(p2.dx + 12, p2.dy - 10);
      canvas.drawLine(p2, p2Out, arrowPaint);
      canvas.drawLine(Offset(p2Out.dx - 6, p2Out.dy), p2Out, arrowPaint);
      canvas.drawLine(Offset(p2Out.dx, p2Out.dy + 6), p2Out, arrowPaint);

      // Titik sentuh 1
      _drawTouchPoint(canvas, p1, accentColor);
      // Titik sentuh 2
      _drawTouchPoint(canvas, p2, accentColor);
    } else {
      // Satu titik sentuh di tengah untuk fase Double Tap
      _drawTouchPoint(canvas, Offset(cx, cy), accentColor);
    }
  }

  void _drawTouchPoint(Canvas canvas, Offset pos, Color color) {
    // Ring luar transparan
    canvas.drawCircle(
      pos,
      14.0,
      Paint()
        ..color = color.withValues(alpha: 0.20)
        ..style = PaintingStyle.fill,
    );
    // Border lingkaran
    canvas.drawCircle(
      pos,
      14.0,
      Paint()
        ..color = color.withValues(alpha: 0.60)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Titik pusat putih pekat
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

/// Satu halaman mushaf Madinah: 15 baris presisi.
class _MushafMadinahPage extends StatelessWidget {
  final MushafPageData pageData;

  const _MushafMadinahPage({required this.pageData});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in pageData.lines)
                  Expanded(child: _MushafJustifiedLineRow(line: line)),
              ],
            ),
          ),
          _PageNumberFooter(pageNumber: pageData.pageNumber),
        ],
      ),
    );
  }
}

/// Satu baris mushaf Madinah dengan justified rata kanan-kiri penuh tanpa nomor baris.
class _MushafJustifiedLineRow extends StatelessWidget {
  final MushafLine line;

  const _MushafJustifiedLineRow({required this.line});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final arabicStyle = TextStyle(
      fontSize: 21.0,
      fontFamily: 'Scheherazade New',
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
      height: 1.0,
      color: colors.ink,
    );

    final wordWidgets = <Widget>[];

    for (final word in line.words) {
      if (word.isAyahEnd) {
        wordWidgets.add(_ModernAyahBadge(ayahNumber: word.ayahNumber ?? 0));
      } else {
        final cleanText = word.text.replaceAllMapped(
          RegExp(r'\s+([\u06D6-\u06ED])'),
          (m) => m.group(1)!,
        );
        wordWidgets.add(
          Text(cleanText, textDirection: TextDirection.rtl, style: arabicStyle),
        );
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: wordWidgets,
      ),
    );
  }
}

/// Lencana penanda akhir ayat bergaya medali geometris Islam modern (Rub el Hizb 8 sudut).
class _ModernAyahBadge extends StatelessWidget {
  final int ayahNumber;

  const _ModernAyahBadge({required this.ayahNumber});

  static String _toArabicNumber(int n) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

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
              _toArabicNumber(ayahNumber),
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
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    final label = pageNumber
        .toString()
        .split('')
        .map((c) => d[int.parse(c)])
        .join();

    return Padding(
      padding: const EdgeInsets.only(top: QurafySpacing.space1),
      child: Center(
        child: Text(
          label,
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
