import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_navigator.dart';
import '../state/ramadan_preview_mode.dart';

/// Host tombol mengambang dalam aplikasi untuk membuka alur Rencana Khatam
/// dengan konteks Ramadan dari Beranda.
///
/// Hanya muncul saat [RamadanPreviewMode.isHomeEntryVisibleAt] bernilai `true`
/// (pratinjau aktif atau sedang berada dalam jendela musim Ramadan 1448 H).
/// Posisi geser diingat selama sesi berlangsung di memori dan otomatis dijaga
/// tetap berada di dalam batas aman layar.
class RamadanFloatingIcon extends StatelessWidget {
  static const double bubbleSize = 56.0;
  static const double dragThreshold = 6.0;
  static const double horizontalMargin = 12.0;
  static const double topSafeGap = 12.0;
  static const double bottomSafeGap = 16.0;

  static const Key overlayKey = ValueKey('ramadan_floating_icon_overlay');
  static const Key bubbleKey = ValueKey('ramadan_floating_icon_bubble');

  static Offset? _sessionPosition;

  /// Posisi tersimpan saat ini dalam sesi berjalan, atau `null` bila masih
  /// menggunakan posisi bawaan di sudut kanan bawah.
  static Offset? get sessionPosition => _sessionPosition;

  /// Menghapus posisi tersimpan dalam sesi agar kembali ke sudut bawaan,
  /// terutama dipakai untuk isolasi pengujian.
  static void reset() {
    _sessionPosition = null;
  }

  final VoidCallback? onTap;
  final DateTime Function()? nowProvider;

  const RamadanFloatingIcon({super.key, this.onTap, this.nowProvider});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: RamadanPreviewMode.instance,
      builder: (context, _, _) {
        final now = (nowProvider ?? DateTime.now)();
        if (!RamadanPreviewMode.instance.isHomeEntryVisibleAt(now)) {
          return const SizedBox.shrink();
        }
        return _RamadanFloatingBubbleLayer(onTap: onTap);
      },
    );
  }
}

/// Lapisan interaktif yang mengelola posisi drag, clamp batas aman, deteksi
/// ketukan vs geser, serta animasi mengambang sangat halus yang aman bagi
/// `pumpAndSettle` dan menghormati pengaturan kurangi gerak.
class _RamadanFloatingBubbleLayer extends StatefulWidget {
  final VoidCallback? onTap;

  const _RamadanFloatingBubbleLayer({this.onTap});

  @override
  State<_RamadanFloatingBubbleLayer> createState() =>
      _RamadanFloatingBubbleLayerState();
}

class _RamadanFloatingBubbleLayerState
    extends State<_RamadanFloatingBubbleLayer> {
  static const Duration _floatDuration = Duration(milliseconds: 1400);
  static const Duration _idleRestDuration = Duration(milliseconds: 1000);
  static const Duration _pressDuration = Duration(milliseconds: 120);
  static const Offset _floatUpOffset = Offset(0.0, -0.03);

  Timer? _idleTimer;
  bool _floatingUp = false;
  bool _reduceMotion = false;
  bool _isPressed = false;
  bool _hasDragged = false;
  int? _activePointer;
  Offset? _pointerDownPosition;
  Offset? _dragStartOffset;
  Offset? _localPosition;

  @override
  void initState() {
    super.initState();
    _localPosition = RamadanFloatingIcon._sessionPosition;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = _shouldReduceMotion(context);
    if (reduce) {
      _reduceMotion = true;
      _cancelIdleTimer();
      _floatingUp = false;
      return;
    }
    _reduceMotion = false;
    if (_idleTimer == null && !_isPressed) {
      _scheduleNextIdleStep();
    }
  }

  @override
  void dispose() {
    _cancelIdleTimer();
    super.dispose();
  }

  /// Memeriksa preferensi kurangi animasi atau navigasi aksesibilitas sistem.
  bool _shouldReduceMotion(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
  }

  /// Membatalkan timer animasi idle aktif jika ada.
  void _cancelIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  /// Menjadwalkan langkah animasi finite berikutnya setelah jeda singkat agar
  /// tidak memblokir `pumpAndSettle` pada pengujian widget.
  void _scheduleNextIdleStep() {
    _cancelIdleTimer();
    if (!mounted || _reduceMotion || _isPressed) return;
    _idleTimer = Timer(_idleRestDuration, _onIdleTimerTick);
  }

  /// Membalik arah melayang satu siklus finite ketika timer jeda selesai.
  void _onIdleTimerTick() {
    _idleTimer = null;
    if (!mounted || _reduceMotion || _isPressed) return;
    setState(() => _floatingUp = !_floatingUp);
  }

  /// Menjadwalkan siklus berikutnya tepat setelah animasi finite selesai.
  void _onFloatAnimationEnd() {
    if (!mounted || _reduceMotion || _isPressed) return;
    _scheduleNextIdleStep();
  }

  /// Menghitung persegi batas koordinat kiri-atas gelembung yang aman dari tepi
  /// layar, app bar atas, dan area navigasi bawah.
  Rect _safeBounds(BoxConstraints constraints, EdgeInsets padding) {
    const size = RamadanFloatingIcon.bubbleSize;
    final rawMaxX =
        constraints.maxWidth -
        padding.right -
        RamadanFloatingIcon.horizontalMargin -
        size;
    final minX = math.min(
      padding.left + RamadanFloatingIcon.horizontalMargin,
      math.max(0.0, rawMaxX),
    );
    final maxX = math.max(minX, rawMaxX);

    final rawMinY =
        padding.top + kToolbarHeight + RamadanFloatingIcon.topSafeGap;
    final rawMaxY =
        constraints.maxHeight -
        padding.bottom -
        RamadanFloatingIcon.bottomSafeGap -
        size;
    final minY = math.min(rawMinY, math.max(0.0, rawMaxY));
    final maxY = math.max(minY, rawMaxY);

    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  /// Membatasi [position] agar selalu berada di dalam [bounds].
  Offset _clamp(Offset position, Rect bounds) {
    return Offset(
      position.dx.clamp(bounds.left, bounds.right).toDouble(),
      position.dy.clamp(bounds.top, bounds.bottom).toDouble(),
    );
  }

  /// Menyelesaikan posisi render aktif dari state sesi atau sudut bawaan.
  Offset _resolvedPosition(Rect bounds) {
    final saved = _localPosition ?? RamadanFloatingIcon._sessionPosition;
    if (saved == null) {
      return Offset(bounds.right, bounds.bottom);
    }
    return _clamp(saved, bounds);
  }

  /// Menjalankan aksi buka alur buat rencana Khatam Ramadan saat ketukan valid
  /// tanpa geser.
  void _handleTap() {
    final callback = widget.onTap;
    if (callback != null) {
      callback();
      return;
    }
    AppNavigator.openCreatePlan(context: context, ramadanFlow: true);
  }

  /// Mencatat titik awal sentuhan dan menjeda animasi idle selama interaksi.
  void _onPointerDown(PointerDownEvent event, Offset currentOffset) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _pointerDownPosition = event.position;
    _dragStartOffset = currentOffset;
    _hasDragged = false;
    _cancelIdleTimer();
    setState(() {
      _isPressed = true;
      _floatingUp = false;
    });
  }

  /// Memperbarui posisi gelembung secara langsung begitu perpindahan melebihi
  /// ambang batas geser sehingga gerakan kecil tidak dianggap ketukan.
  void _onPointerMove(PointerMoveEvent event, Rect bounds) {
    if (event.pointer != _activePointer) return;
    final downPos = _pointerDownPosition;
    final startOffset = _dragStartOffset;
    if (downPos == null || startOffset == null) return;

    final delta = event.position - downPos;
    if (!_hasDragged && delta.distance > RamadanFloatingIcon.dragThreshold) {
      _hasDragged = true;
    }
    if (!_hasDragged) return;

    final next = _clamp(startOffset + delta, bounds);
    RamadanFloatingIcon._sessionPosition = next;
    setState(() => _localPosition = next);
  }

  /// Menyelesaikan interaksi sentuhan dan hanya memicu navigasi jika bukan
  /// merupakan gestur geser.
  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointer) return;
    final downPos = _pointerDownPosition;
    final wasDragged =
        _hasDragged ||
        (downPos != null &&
            (event.position - downPos).distance >
                RamadanFloatingIcon.dragThreshold);

    _resetPointerState();
    setState(() => _isPressed = false);
    _scheduleNextIdleStep();

    if (!wasDragged) {
      _handleTap();
    }
  }

  /// Membatalkan pelacakan pointer tanpa memicu ketukan bila gestur terputus.
  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointer) return;
    _resetPointerState();
    setState(() => _isPressed = false);
    _scheduleNextIdleStep();
  }

  /// Mengosongkan state pointer aktif setelah interaksi selesai atau batal.
  void _resetPointerState() {
    _activePointer = null;
    _pointerDownPosition = null;
    _dragStartOffset = null;
    _hasDragged = false;
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final semanticLabel = context.l10n.ramadanFloatingIconSemantics;
    final slideOffset = _reduceMotion || _isPressed
        ? Offset.zero
        : (_floatingUp ? _floatUpOffset : Offset.zero);
    final scale = _isPressed
        ? 0.96
        : (_reduceMotion ? 1.0 : (_floatingUp ? 1.015 : 1.0));
    final motionDuration = _reduceMotion
        ? Duration.zero
        : (_isPressed ? _pressDuration : _floatDuration);

    return LayoutBuilder(
      key: RamadanFloatingIcon.overlayKey,
      builder: (context, constraints) {
        final bounds = _safeBounds(constraints, padding);
        final position = _resolvedPosition(bounds);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: position.dx,
              top: position.dy,
              width: RamadanFloatingIcon.bubbleSize,
              height: RamadanFloatingIcon.bubbleSize,
              child: Semantics(
                container: true,
                button: true,
                enabled: true,
                label: semanticLabel,
                onTap: _handleTap,
                excludeSemantics: true,
                child: Listener(
                  key: RamadanFloatingIcon.bubbleKey,
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) => _onPointerDown(event, position),
                  onPointerMove: (event) => _onPointerMove(event, bounds),
                  onPointerUp: _onPointerUp,
                  onPointerCancel: _onPointerCancel,
                  child: AnimatedSlide(
                    offset: slideOffset,
                    duration: motionDuration,
                    curve: Curves.easeInOutSine,
                    onEnd: _onFloatAnimationEnd,
                    child: AnimatedScale(
                      scale: scale,
                      duration: motionDuration,
                      curve: Curves.easeInOutSine,
                      child: const _RamadanFloatingBubbleVisual(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Visual gelembung bulat 56dp bersih: lingkaran datar zamrud pekat dengan
/// hairline emas antik redup, bayangan lembut tunggal, dan emblem minimal
/// lentera gantung, bulan sabit, serta bintang kecil berwarna gading & emas.
class _RamadanFloatingBubbleVisual extends StatelessWidget {
  const _RamadanFloatingBubbleVisual();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const emeraldSurface = Color(0xFF0F3D2E);
    const mutedGold = Color(0xFFC6A15B);
    const warmIvory = Color(0xFFF4EFE4);

    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: emeraldSurface,
        border: Border.all(
          color: mutedGold.withValues(alpha: isDark ? 0.62 : 0.68),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.12),
            blurRadius: 10.0,
            offset: const Offset(0.0, 3.0),
          ),
        ],
      ),
      child: const Center(
        child: RepaintBoundary(
          child: SizedBox(
            width: 28.0,
            height: 28.0,
            child: CustomPaint(
              painter: _RamadanFloatingEmblemPainter(
                lanternColor: mutedGold,
                crescentColor: warmIvory,
                starColor: mutedGold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pelukis vektor minimal untuk isi gelembung 56dp: satu lentera gantung
/// geometris kecil dipadukan bulan sabit dan bintang empat sudut tanpa glow.
class _RamadanFloatingEmblemPainter extends CustomPainter {
  final Color lanternColor;
  final Color crescentColor;
  final Color starColor;

  const _RamadanFloatingEmblemPainter({
    required this.lanternColor,
    required this.crescentColor,
    required this.starColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;

    final moonCenter = Offset(w * 0.28, h * 0.36);
    final moonRadius = w * 0.20;
    final outerMoon = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: moonRadius));
    final innerMoon = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(
            moonCenter.dx + moonRadius * 0.44,
            moonCenter.dy - moonRadius * 0.24,
          ),
          radius: moonRadius * 0.84,
        ),
      );
    final crescentPath = Path.combine(
      PathOperation.difference,
      outerMoon,
      innerMoon,
    );
    canvas.drawPath(crescentPath, Paint()..color = crescentColor);

    _drawFourPointStar(
      canvas,
      Offset(w * 0.36, h * 0.72),
      w * 0.085,
      Paint()..color = starColor,
    );

    _drawMiniLantern(canvas, w, h);
  }

  /// Menggambar satu lentera gantung geometris ringkas di sisi kanan emblem.
  void _drawMiniLantern(Canvas canvas, double w, double h) {
    final cx = w * 0.68;
    final halfW = w * 0.16;
    final cordTopY = h * 0.06;
    final ringY = h * 0.24;
    final shoulderY = h * 0.38;
    final waistY = h * 0.72;
    final baseY = h * 0.82;
    final finialY = h * 0.92;

    final stroke = Paint()
      ..color = lanternColor
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final windowFill = Paint()
      ..color = crescentColor.withValues(alpha: 0.20)
      ..style = PaintingStyle.fill;

    canvas.drawLine(Offset(cx, cordTopY), Offset(cx, ringY - 1.5), stroke);
    canvas.drawCircle(Offset(cx, ringY), 1.5, stroke);

    final dome = Path()
      ..moveTo(cx - halfW * 0.76, shoulderY)
      ..quadraticBezierTo(cx, ringY + 1.5, cx + halfW * 0.76, shoulderY)
      ..close();
    canvas.drawPath(dome, windowFill);
    canvas.drawPath(dome, stroke);

    final body = Path()
      ..moveTo(cx - halfW, shoulderY)
      ..lineTo(cx + halfW, shoulderY)
      ..lineTo(cx + halfW * 0.72, waistY)
      ..lineTo(cx - halfW * 0.72, waistY)
      ..close();
    canvas.drawPath(body, windowFill);
    canvas.drawPath(body, stroke);

    canvas.drawLine(
      Offset(cx, shoulderY + 1.5),
      Offset(cx, waistY - 1.5),
      Paint()
        ..color = crescentColor.withValues(alpha: 0.75)
        ..strokeWidth = 0.9
        ..strokeCap = StrokeCap.round,
    );

    final base = Path()
      ..moveTo(cx - halfW * 0.56, waistY)
      ..lineTo(cx + halfW * 0.56, waistY)
      ..lineTo(cx + halfW * 0.28, baseY)
      ..lineTo(cx - halfW * 0.28, baseY)
      ..close();
    canvas.drawPath(base, stroke);
    canvas.drawLine(Offset(cx, baseY), Offset(cx, finialY), stroke);
  }

  /// Menggambar satu bintang empat sudut proporsional pada [center].
  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final inner = radius * 0.30;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy - inner,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy + inner,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy + inner,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy - inner,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RamadanFloatingEmblemPainter oldDelegate) {
    return oldDelegate.lanternColor != lanternColor ||
        oldDelegate.crescentColor != crescentColor ||
        oldDelegate.starColor != starColor;
  }
}
