import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../state/ramadan_preview_mode.dart';

/// Host tombol mengambang dalam aplikasi untuk pintu masuk Mode Ramadan di
/// Beranda.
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
/// ketukan vs geser, serta animasi mengambang halus yang aman bagi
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
  static const Duration _floatDuration = Duration(milliseconds: 1100);
  static const Duration _idleRestDuration = Duration(milliseconds: 800);
  static const Duration _pressDuration = Duration(milliseconds: 120);
  static const Offset _floatUpOffset = Offset(0.0, -0.07);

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

  /// Menjalankan aksi buka Mode Ramadan saat ketukan valid tanpa geser.
  void _handleTap() {
    final callback = widget.onTap;
    if (callback != null) {
      callback();
      return;
    }
    context.push(AppRouter.ramadanHomePath);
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
        ? 0.94
        : (_reduceMotion ? 1.0 : (_floatingUp ? 1.03 : 1.0));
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

/// Visual gelembung bulat 56dp bergaya zamrud-emas hangat dengan emblem vektor
/// bulan sabit, lentera mungil, dan bintang berkilau.
class _RamadanFloatingBubbleVisual extends StatelessWidget {
  const _RamadanFloatingBubbleVisual();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ornament = RamadanOrnamentPalette.of(context);
    final ramadanColors = isDark
        ? QurafyColors.ramadanDark
        : QurafyColors.ramadanLight;
    final borderColor = isDark
        ? ornament.gold.withValues(alpha: 0.72)
        : ornament.goldBorder;
    final gradientColors = isDark
        ? [
            const Color(0xFF155E44),
            ramadanColors.planSurfaceStart,
            ramadanColors.planSurfaceEnd,
          ]
        : [
            ramadanColors.accent,
            ramadanColors.planSurfaceStart,
            ramadanColors.planSurfaceEnd,
          ];

    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.16),
            blurRadius: 12.0,
            offset: const Offset(0.0, 4.0),
          ),
          BoxShadow(
            color: (isDark ? ornament.gold : ramadanColors.accentDeep)
                .withValues(alpha: isDark ? 0.18 : 0.14),
            blurRadius: 8.0,
            offset: const Offset(0.0, 2.0),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(7.0),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _RamadanFloatingEmblemPainter(
              crescentLight: const Color(0xFFFEF08A),
              crescentWarm: isDark
                  ? ornament.crescent
                  : const Color(0xFFE0A42B),
              lanternStroke: const Color(0xFFFDE68A),
              lanternGlow: const Color(0xFFFFFBEB),
              starColor: const Color(0xFFFEF3C7),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pelukis vektor ringan untuk emblem bulan sabit ramah, lentera gantung mini
/// bercahaya hangat, dan kilau bintang empat sudut di dalam gelembung 56dp.
class _RamadanFloatingEmblemPainter extends CustomPainter {
  final Color crescentLight;
  final Color crescentWarm;
  final Color lanternStroke;
  final Color lanternGlow;
  final Color starColor;

  const _RamadanFloatingEmblemPainter({
    required this.crescentLight,
    required this.crescentWarm,
    required this.lanternStroke,
    required this.lanternGlow,
    required this.starColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final haloPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              lanternGlow.withValues(alpha: 0.24),
              crescentLight.withValues(alpha: 0.08),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(
            Rect.fromCircle(
              center: Offset(w * 0.62, h * 0.52),
              radius: w * 0.36,
            ),
          );
    canvas.drawCircle(Offset(w * 0.62, h * 0.52), w * 0.36, haloPaint);

    final moonCenter = Offset(w * 0.42, h * 0.54);
    final moonRadius = w * 0.30;
    final outerMoon = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: moonRadius));
    final innerMoon = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(
            moonCenter.dx + moonRadius * 0.44,
            moonCenter.dy - moonRadius * 0.30,
          ),
          radius: moonRadius * 0.84,
        ),
      );
    final crescentPath = Path.combine(
      PathOperation.difference,
      outerMoon,
      innerMoon,
    );
    final crescentPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [crescentLight, crescentWarm],
      ).createShader(Offset.zero & size);
    canvas.drawPath(crescentPath, crescentPaint);

    final lanternX = w * 0.63;
    final cordTop = h * 0.21;
    final capTop = h * 0.32;
    final bodyTop = h * 0.41;
    final bodyBottom = h * 0.64;
    final bodyHalfW = w * 0.11;

    final cordPaint = Paint()
      ..color = lanternStroke.withValues(alpha: 0.85)
      ..strokeWidth = (w * 0.032).clamp(1.0, 1.6)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(lanternX, cordTop),
      Offset(lanternX, capTop),
      cordPaint,
    );

    final capPath = Path()
      ..moveTo(lanternX, capTop)
      ..lineTo(lanternX + bodyHalfW * 0.82, bodyTop)
      ..lineTo(lanternX - bodyHalfW * 0.82, bodyTop)
      ..close();
    final lanternOutline = Paint()
      ..color = lanternStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.034).clamp(1.0, 1.6)
      ..strokeJoin = StrokeJoin.round;
    final lanternFill = Paint()..color = crescentWarm.withValues(alpha: 0.34);
    canvas.drawPath(capPath, lanternFill);
    canvas.drawPath(capPath, lanternOutline);

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        lanternX - bodyHalfW,
        bodyTop,
        lanternX + bodyHalfW,
        bodyBottom,
      ),
      Radius.circular(bodyHalfW * 0.72),
    );
    canvas.drawRRect(bodyRect, lanternFill);
    canvas.drawRRect(bodyRect, lanternOutline);

    final flameCenter = Offset(lanternX, (bodyTop + bodyBottom) * 0.52);
    canvas.drawCircle(
      flameCenter,
      w * 0.068,
      Paint()..color = crescentLight.withValues(alpha: 0.45),
    );
    canvas.drawCircle(flameCenter, w * 0.044, Paint()..color = lanternGlow);

    canvas.drawLine(
      Offset(lanternX, bodyBottom),
      Offset(lanternX, h * 0.70),
      cordPaint,
    );
    canvas.drawCircle(
      Offset(lanternX, h * 0.715),
      w * 0.026,
      Paint()..color = lanternStroke,
    );

    _drawFourPointStar(
      canvas,
      Offset(w * 0.80, h * 0.27),
      w * 0.082,
      Paint()..color = starColor,
    );
    _drawFourPointStar(
      canvas,
      Offset(w * 0.82, h * 0.62),
      w * 0.048,
      Paint()..color = starColor.withValues(alpha: 0.86),
    );
    _drawFourPointStar(
      canvas,
      Offset(w * 0.24, h * 0.26),
      w * 0.044,
      Paint()..color = starColor.withValues(alpha: 0.82),
    );
  }

  /// Menggambar bintang berkilau empat sudut pada [center] berjari-jari [radius].
  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final inner = radius * 0.32;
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
    return oldDelegate.crescentLight != crescentLight ||
        oldDelegate.crescentWarm != crescentWarm ||
        oldDelegate.lanternStroke != lanternStroke ||
        oldDelegate.lanternGlow != lanternGlow ||
        oldDelegate.starColor != starColor;
  }
}
