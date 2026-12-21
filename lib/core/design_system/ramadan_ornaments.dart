import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'colors.dart';
import 'ramadan_brand.dart';
import 'ramadan_theme.dart';

/// Varian ornamen vektor atas per halaman saat Mode Ramadan aktif.
enum RamadanTopOrnamentVariant {
  home,
  settings,
  planner,
  milestone,
  reader,
  generic,
}

/// Ornamen vektor atas ringkas per halaman pada Mode Ramadan yang menampilkan
/// komposisi berbeda untuk tiap [RamadanTopOrnamentVariant].
///
/// Selalu statis tanpa animasi, glow, aset gambar, maupun emoji, serta
/// dibungkus [IgnorePointer], [ExcludeSemantics], dan [RepaintBoundary] agar
/// tidak menghalangi interaksi maupun pembaca layar.
class RamadanTopOrnament extends StatelessWidget {
  final RamadanTopOrnamentVariant variant;
  final double width;
  final double height;
  final double opacity;
  final bool? onDarkBackdrop;
  final Key? ornamentKey;

  const RamadanTopOrnament({
    super.key,
    required this.variant,
    this.width = RamadanTheme.topOrnamentWidth,
    this.height = RamadanTheme.topOrnamentHeight,
    this.opacity = 0.95,
    this.onDarkBackdrop,
    this.ornamentKey = RamadanRouteSurface.topOrnamentKey,
  });

  /// Mengembalikan [Key] unik untuk tiap varian ornamen atas guna verifikasi
  /// identitas visual antarhalaman.
  static Key keyForVariant(RamadanTopOrnamentVariant variant) {
    return ValueKey('ramadan_top_ornament_${variant.name}');
  }

  /// Memetakan nama/pola rute ([routeName]) menjadi [RamadanTopOrnamentVariant]
  /// yang sesuai dengan konteks halaman. Nilai `null` atau rute umum jatuh ke
  /// [RamadanTopOrnamentVariant.generic].
  static RamadanTopOrnamentVariant resolveVariant(String? routeName) {
    if (routeName == null) return RamadanTopOrnamentVariant.generic;
    final raw = routeName.trim().toLowerCase();
    if (raw.isEmpty) return RamadanTopOrnamentVariant.generic;
    final path = raw.split('?').first.split('#').first;

    if (path == '/' ||
        path == '/home/dashboard' ||
        path.startsWith('/home/dashboard/')) {
      return RamadanTopOrnamentVariant.home;
    }

    if (path == '/home/settings' ||
        path == '/settings' ||
        path.startsWith('/settings/') ||
        path == '/profile' ||
        path.startsWith('/profile/')) {
      return RamadanTopOrnamentVariant.settings;
    }

    if (path == '/milestones' ||
        path.startsWith('/milestones/') ||
        path.contains('milestone')) {
      return RamadanTopOrnamentVariant.milestone;
    }

    if (path == '/home/surah' ||
        path == '/quran' ||
        path.startsWith('/quran/') ||
        path.startsWith('/khatam/reader') ||
        path.startsWith('/khatam/mushaf') ||
        path.startsWith('/mushaf') ||
        path.startsWith('/read/') ||
        path.contains('reader')) {
      return RamadanTopOrnamentVariant.reader;
    }

    if (path == '/home/plan' ||
        path.startsWith('/home/plan/') ||
        path.startsWith('/khatam/create') ||
        path.startsWith('/khatam/archive') ||
        path.startsWith('/khatam/completed') ||
        path.startsWith('/khatam/pause') ||
        path.startsWith('/khatam/haid-pause') ||
        path.contains('planner')) {
      return RamadanTopOrnamentVariant.planner;
    }

    return RamadanTopOrnamentVariant.generic;
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        onDarkBackdrop ?? (Theme.of(context).brightness == Brightness.dark);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            key: ornamentKey,
            width: width,
            height: height,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: CustomPaint(
                key: keyForVariant(variant),
                painter: _RamadanTopOrnamentPainter(
                  variant: variant,
                  goldColor: palette.gold,
                  emeraldColor: palette.emerald,
                  windowFillColor: palette.emerald.withValues(
                    alpha: isDark ? 0.24 : 0.16,
                  ),
                  cordColor: palette.gold.withValues(
                    alpha: isDark ? 0.58 : 0.55,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Komposisi vektor statis tiga lentera gantung geometris, satu bulan sabit,
/// dan tiga bintang empat sudut untuk area dekoratif tajuk saat Mode Ramadan
/// aktif.
///
/// Selalu dibungkus [IgnorePointer] dan [ExcludeSemantics] tanpa animasi agar
/// tidak mengganggu interaksi, pembaca layar, maupun preferensi kurangi gerak.
class RamadanLanternCluster extends StatelessWidget {
  static const Key clusterKey = ValueKey('ramadan_lantern_cluster');

  final double width;
  final double height;
  final double opacity;
  final bool? onDarkBackdrop;
  final Key? ornamentKey;

  const RamadanLanternCluster({
    super.key,
    this.width = 112.0,
    this.height = 84.0,
    this.opacity = 0.90,
    this.onDarkBackdrop,
    this.ornamentKey = clusterKey,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        onDarkBackdrop ?? (Theme.of(context).brightness == Brightness.dark);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            key: ornamentKey,
            width: width,
            height: height,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: CustomPaint(
                painter: _RamadanLanternClusterPainter(
                  goldColor: palette.gold,
                  emeraldColor: palette.emerald,
                  windowFillColor: palette.emerald.withValues(
                    alpha: isDark ? 0.24 : 0.16,
                  ),
                  cordColor: palette.gold.withValues(
                    alpha: isDark ? 0.58 : 0.55,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aksen vektor ringkas (36–56px) berisi satu lentera gantung geometris,
/// bulan sabit, dan dua bintang kecil untuk tajuk banner konteks, ringkasan
/// rencana Ramadan, maupun baris pengaturan terkait.
///
/// Bersifat statis, dibungkus [IgnorePointer] dan [ExcludeSemantics] sehingga
/// aman bagi tata letak sempit, pembaca layar, dan preferensi kurangi gerak.
class RamadanLanternStarAccent extends StatelessWidget {
  static const Key accentKey = ValueKey('ramadan_lantern_star_accent');

  final double size;
  final double opacity;
  final bool? onDarkBackdrop;

  const RamadanLanternStarAccent({
    super.key,
    this.size = 40.0,
    this.opacity = 0.95,
    this.onDarkBackdrop,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        onDarkBackdrop ?? (Theme.of(context).brightness == Brightness.dark);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            key: accentKey,
            width: size,
            height: size,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: CustomPaint(
                painter: _RamadanLanternStarAccentPainter(
                  goldColor: palette.gold,
                  emeraldColor: palette.emerald,
                  windowFillColor: palette.emerald.withValues(
                    alpha: isDark ? 0.24 : 0.16,
                  ),
                  cordColor: palette.gold.withValues(
                    alpha: isDark ? 0.62 : 0.58,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Latar belakang bulan sabit dan bintang berkelap-kelip halus yang tersebar
/// di semua sisi layar (kiri, kanan, atas, bawah) saat Mode Ramadan aktif.
///
/// Digambar DI BELAKANG konten sehingga kartu buram tetap bersih. Animasi
/// hanya berlangsung singkat lalu berhenti sejenak (finite + jeda) agar aman
/// bagi `pumpAndSettle`, dan dinonaktifkan saat pengguna memilih kurangi gerak.
class RamadanTwinkleBackdrop extends StatefulWidget {
  static const Key backdropKey = RamadanRouteSurface.twinkleKey;

  final bool isDark;
  final Color goldColor;
  final Color emeraldColor;

  const RamadanTwinkleBackdrop({
    super.key,
    required this.isDark,
    required this.goldColor,
    required this.emeraldColor,
  });

  @override
  State<RamadanTwinkleBackdrop> createState() => _RamadanTwinkleBackdropState();
}

class _RamadanTwinkleBackdropState extends State<RamadanTwinkleBackdrop>
    with SingleTickerProviderStateMixin {
  static const Duration _twinkleDuration = Duration(milliseconds: 2400);
  static const Duration _restDuration = Duration(milliseconds: 1200);

  late final AnimationController _controller;
  Timer? _restTimer;
  bool _reduceMotion = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _twinkleDuration)
      ..addStatusListener(_onStatusChanged);
  }

  void _onStatusChanged(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _scheduleRestart();
  }

  void _scheduleRestart() {
    _restTimer?.cancel();
    if (!mounted || _reduceMotion) return;
    _restTimer = Timer(_restDuration, () {
      if (!mounted || _reduceMotion) return;
      // Nilai 1 dan 0 identik secara visual (kurva kosinus periodik).
      _controller.forward(from: 0.0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (reduce) {
      _reduceMotion = true;
      _restTimer?.cancel();
      _restTimer = null;
      _controller.stop();
      return;
    }
    if (_reduceMotion) {
      _reduceMotion = false;
    }
    if (!_started) {
      _started = true;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      key: RamadanTwinkleBackdrop.backdropKey,
      child: CustomPaint(
        painter: _RamadanTwinklePainter(
          isDark: widget.isDark,
          goldColor: widget.goldColor,
          emeraldColor: widget.emeraldColor,
          progress: _controller,
        ),
      ),
    );
  }
}

class _TwinkleItem {
  final double x;
  final double y;
  final double sizeFactor;
  final bool crescent;
  final bool emerald;
  final double phase;
  final double baseAlpha;

  const _TwinkleItem(
    this.x,
    this.y,
    this.sizeFactor, {
    required this.crescent,
    required this.emerald,
    required this.phase,
    required this.baseAlpha,
  });
}

class _RamadanTwinklePainter extends CustomPainter {
  static const List<_TwinkleItem> _items = [
    // Sisi kiri
    _TwinkleItem(0.07, 0.14, 1.0, crescent: true, emerald: false, phase: 0.00, baseAlpha: 0.78),
    _TwinkleItem(0.05, 0.42, 1.6, crescent: false, emerald: true, phase: 0.34, baseAlpha: 0.72),
    _TwinkleItem(0.09, 0.66, 1.2, crescent: false, emerald: false, phase: 0.61, baseAlpha: 0.74),
    _TwinkleItem(0.06, 0.88, 0.9, crescent: false, emerald: true, phase: 0.82, baseAlpha: 0.66),
    // Sisi kanan
    _TwinkleItem(0.93, 0.10, 1.2, crescent: false, emerald: false, phase: 0.18, baseAlpha: 0.76),
    _TwinkleItem(0.92, 0.34, 1.0, crescent: true, emerald: true, phase: 0.52, baseAlpha: 0.72),
    _TwinkleItem(0.95, 0.60, 1.5, crescent: false, emerald: false, phase: 0.73, baseAlpha: 0.74),
    _TwinkleItem(0.91, 0.84, 1.1, crescent: false, emerald: true, phase: 0.91, baseAlpha: 0.68),
    // Atas & bawah
    _TwinkleItem(0.30, 0.06, 1.0, crescent: false, emerald: false, phase: 0.27, baseAlpha: 0.70),
    _TwinkleItem(0.52, 0.09, 1.3, crescent: false, emerald: true, phase: 0.46, baseAlpha: 0.72),
    _TwinkleItem(0.74, 0.05, 0.9, crescent: false, emerald: false, phase: 0.64, baseAlpha: 0.68),
    _TwinkleItem(0.26, 0.94, 1.1, crescent: false, emerald: true, phase: 0.08, baseAlpha: 0.66),
    _TwinkleItem(0.54, 0.96, 0.9, crescent: false, emerald: false, phase: 0.39, baseAlpha: 0.66),
    _TwinkleItem(0.78, 0.93, 1.3, crescent: false, emerald: false, phase: 0.77, baseAlpha: 0.68),
  ];

  final bool isDark;
  final Color goldColor;
  final Color emeraldColor;
  final Animation<double> progress;

  _RamadanTwinklePainter({
    required this.isDark,
    required this.goldColor,
    required this.emeraldColor,
    required this.progress,
  }) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = progress.value;
    final unit = (size.shortestSide * 0.018).clamp(4.0, 8.0);

    for (final item in _items) {
      final wave = 0.5 - 0.5 * math.cos(2 * math.pi * (t + item.phase));
      final alpha = item.baseAlpha * (0.28 + 0.72 * wave);
      final baseColor = item.emerald ? emeraldColor : goldColor;
      final color = baseColor.withValues(alpha: isDark ? alpha.clamp(0, 0.9) : alpha * 0.86);
      final radius = unit * item.sizeFactor;
      final center = Offset(size.width * item.x, size.height * item.y);

      if (item.crescent) {
        _drawCrescent(canvas, center, radius * 1.15, color);
      } else {
        _drawSparkle(canvas, center, radius * 1.5, color);
      }
    }
  }

  void _drawCrescent(Canvas canvas, Offset center, double radius, Color color) {
    final outer = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final inner = Path()
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(radius * 0.42, -radius * 0.18),
          radius: radius * 0.82,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, inner);
    canvas.drawPath(crescent, Paint()..color = color);
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final cx = center.dx;
    final cy = center.dy;
    final k = radius * 0.14;
    final path = Path()
      ..moveTo(cx, cy - radius)
      ..quadraticBezierTo(cx + k, cy - k, cx + radius, cy)
      ..quadraticBezierTo(cx + k, cy + k, cx, cy + radius)
      ..quadraticBezierTo(cx - k, cy + k, cx - radius, cy)
      ..quadraticBezierTo(cx - k, cy - k, cx, cy - radius)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RamadanTwinklePainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.goldColor != goldColor ||
        oldDelegate.emeraldColor != emeraldColor;
  }
}

/// Permukaan buram per rute untuk Mode Ramadan yang membungkus satu halaman
/// utuh agar ikut bertransisi mulus saat push/pop tanpa ghosting antarhalaman.
///
/// Lapisan di dalam [Stack] disusun berurutan:
/// 1. [ColoredBox] warna dasar buram (`paper` tema aktif: `#FAFAFA` / `#0A0A0A`),
/// 2. Pola kisi geometris Islam statis DI BELAKANG [child] sehingga kartu buram
///    tetap bersih tanpa motif,
/// 3. [RamadanTwinkleBackdrop] DI BELAKANG [child] berisi bulan sabit dan
///    bintang berkelap-kelip halus di semua sisi layar; kartu buram tetap
///    menutupinya sehingga konten selalu bersih,
/// 4. [child] (isi halaman, dibungkus [KeyedSubtree] agar state dan posisi gulir
///    terjaga saat pratinjau Ramadan dinyalakan atau dimatikan).
///
/// Ketika [onlyWhenThemeActive] bernilai `true` dan tema Ramadan tidak aktif,
/// widget ini hanya merender [child] langsung tanpa tambahan lapisan apa pun.
class RamadanRouteSurface extends StatefulWidget {
  static const Key baseColorKey = ValueKey('ramadan_page_base_background');
  static const Key patternKey = ValueKey('ramadan_page_pattern_background');
  static const Key topOrnamentKey = ValueKey('ramadan_top_page_ornament');
  static const Key twinkleKey = ValueKey('ramadan_twinkle_backdrop');
  static const String shellHostRouteName = '__ramadan_shell_host__';
  static const double defaultTileSize = 64.0;
  static const double defaultStrokeWidth = 0.8;

  final Widget child;
  final String? routeName;
  final RamadanTopOrnamentVariant? variant;
  final Color? baseColor;
  final double tileSize;
  final double strokeWidth;
  final bool? onDarkBackdrop;
  final bool onlyWhenThemeActive;

  const RamadanRouteSurface({
    super.key,
    required this.child,
    this.routeName,
    this.variant,
    this.baseColor,
    this.tileSize = defaultTileSize,
    this.strokeWidth = defaultStrokeWidth,
    this.onDarkBackdrop,
    this.onlyWhenThemeActive = true,
  });

  @override
  State<RamadanRouteSurface> createState() => _RamadanRouteSurfaceState();
}

class _RamadanRouteSurfaceState extends State<RamadanRouteSurface> {
  final GlobalKey _childKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final childSubtree = KeyedSubtree(key: _childKey, child: widget.child);
    if (widget.onlyWhenThemeActive && !RamadanThemeMarker.isActiveIn(context)) {
      return childSubtree;
    }

    final isDark =
        widget.onDarkBackdrop ??
        (Theme.of(context).brightness == Brightness.dark);
    final resolvedBaseColor =
        widget.baseColor ??
        (isDark ? QurafyColors.dark.paper : QurafyColors.light.paper);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;

    final primaryColor = isDark
        ? palette.gold.withValues(alpha: 0.088)
        : palette.emerald.withValues(alpha: 0.064);
    final accentColor = isDark
        ? palette.emerald.withValues(alpha: 0.078)
        : palette.gold.withValues(alpha: 0.054);

    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ColoredBox(
            key: RamadanRouteSurface.baseColorKey,
            color: resolvedBaseColor,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: SizedBox.expand(
                  key: RamadanRouteSurface.patternKey,
                  child: CustomPaint(
                    painter: _RamadanGeometricLatticePainter(
                      primaryColor: primaryColor,
                      accentColor: accentColor,
                      tileSize: widget.tileSize,
                      strokeWidth: widget.strokeWidth,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: RamadanTwinkleBackdrop(
                  key: RamadanRouteSurface.twinkleKey,
                  isDark: isDark,
                  goldColor: palette.gold,
                  emeraldColor: palette.emerald,
                ),
              ),
            ),
          ),
        ),
        childSubtree,
      ],
    );
  }
}

/// Variasi suasana ilustrasi vektor kecil untuk banner konteks Ramadan.
enum RamadanBannerIllustrationMood {
  /// Nuansa tenang & informatif (mis. target khatam masih setelah Ramadan).
  gentle,

  /// Nuansa selebratif & ceria (mis. target khatam pas di bulan Ramadan).
  festive,
}

/// Ilustrasi vektor ringan bertema Ramadan berisi lentera gantung geometris,
/// bulan sabit, bintang empat sudut, dan ketupat anyaman kecil.
///
/// Selalu statis dan dibungkus [IgnorePointer], [ExcludeSemantics], dan
/// [RepaintBoundary] agar aman untuk tata letak sempit maupun reduce motion.
class RamadanBannerIllustration extends StatelessWidget {
  static const Key illustrationKey = ValueKey('ramadan_banner_illustration');

  final RamadanBannerIllustrationMood mood;
  final double size;
  final bool? onDarkBackdrop;

  const RamadanBannerIllustration({
    super.key,
    this.mood = RamadanBannerIllustrationMood.gentle,
    this.size = 62.0,
    this.onDarkBackdrop,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        onDarkBackdrop ?? (Theme.of(context).brightness == Brightness.dark);
    final palette = isDark
        ? RamadanOrnamentPalette.dark
        : RamadanOrnamentPalette.light;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            key: illustrationKey,
            width: size,
            height: size,
            child: CustomPaint(
              painter: _RamadanBannerIllustrationPainter(
                mood: mood,
                goldColor: palette.gold,
                emeraldColor: palette.emerald,
                windowFillColor: palette.emerald.withValues(
                  alpha: isDark ? 0.24 : 0.14,
                ),
                ketupatFillColor: palette.emerald.withValues(
                  alpha: isDark ? 0.22 : 0.14,
                ),
                ketupatWeaveColor: palette.gold.withValues(
                  alpha: isDark ? 0.78 : 0.72,
                ),
                cordColor: palette.gold.withValues(alpha: isDark ? 0.62 : 0.56),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pelukis ornamen vektor atas dengan enam komposisi berbeda sesuai
/// [RamadanTopOrnamentVariant], tetap bersih dan statis tanpa glow.
class _RamadanTopOrnamentPainter extends CustomPainter {
  final RamadanTopOrnamentVariant variant;
  final Color goldColor;
  final Color emeraldColor;
  final Color windowFillColor;
  final Color cordColor;

  const _RamadanTopOrnamentPainter({
    required this.variant,
    required this.goldColor,
    required this.emeraldColor,
    required this.windowFillColor,
    required this.cordColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    switch (variant) {
      case RamadanTopOrnamentVariant.home:
        _paintHome(canvas, size);
      case RamadanTopOrnamentVariant.settings:
        _paintSettings(canvas, size);
      case RamadanTopOrnamentVariant.planner:
        _paintPlanner(canvas, size);
      case RamadanTopOrnamentVariant.milestone:
        _paintMilestone(canvas, size);
      case RamadanTopOrnamentVariant.reader:
        _paintReader(canvas, size);
      case RamadanTopOrnamentVariant.generic:
        _paintGeneric(canvas, size);
    }
  }

  /// Varian Home: kluster dua lentera gantung bertingkat, bulan sabit, dan dua
  /// bintang empat sudut.
  void _paintHome(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.19, h * 0.36),
      radius: h * 0.175,
      color: goldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.31, h * 0.19),
      radius: h * 0.08,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.24, h * 0.68),
      radius: h * 0.065,
      color: goldColor.withValues(alpha: 0.88),
    );
    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.54,
      cordTopY: 0.0,
      lanternTopY: h * 0.24,
      lanternWidth: w * 0.21,
      lanternHeight: h * 0.50,
      strokeWidth: 1.15,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.84,
      cordTopY: 0.0,
      lanternTopY: h * 0.10,
      lanternWidth: w * 0.22,
      lanternHeight: h * 0.62,
      strokeWidth: 1.25,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
  }

  /// Varian Settings/Profile: bulan sabit elegan dan dua bintang kecil tanpa
  /// lentera.
  void _paintSettings(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.64, h * 0.44),
      radius: h * 0.24,
      color: goldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.86, h * 0.24),
      radius: h * 0.09,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.34, h * 0.62),
      radius: h * 0.075,
      color: goldColor.withValues(alpha: 0.90),
    );
  }

  /// Varian Planner: satu lentera gantung kompak disertai dua bintang.
  void _paintPlanner(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.33, h * 0.30),
      radius: h * 0.11,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.19, h * 0.58),
      radius: h * 0.075,
      color: goldColor.withValues(alpha: 0.90),
    );
    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.72,
      cordTopY: 0.0,
      lanternTopY: h * 0.12,
      lanternWidth: w * 0.28,
      lanternHeight: h * 0.72,
      strokeWidth: 1.25,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
  }

  /// Varian Milestone: bintang besar empat sudut berpusat emas, bulan sabit,
  /// dan satu bintang kecil.
  void _paintMilestone(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.22, h * 0.36),
      radius: h * 0.175,
      color: goldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.58, h * 0.48),
      radius: h * 0.29,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.58, h * 0.48),
      radius: h * 0.115,
      color: goldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.86, h * 0.24),
      radius: h * 0.095,
      color: goldColor.withValues(alpha: 0.92),
    );
  }

  /// Varian Reader/Quran: bulan sabit tipis dan tiga bintang kecil tersusun
  /// horizontal halus.
  void _paintReader(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _drawSlenderCrescent(
      canvas: canvas,
      center: Offset(w * 0.22, h * 0.46),
      radius: h * 0.18,
      color: goldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.47, h * 0.34),
      radius: h * 0.085,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.68, h * 0.48),
      radius: h * 0.10,
      color: goldColor.withValues(alpha: 0.92),
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.88, h * 0.32),
      radius: h * 0.075,
      color: emeraldColor.withValues(alpha: 0.90),
    );
  }

  /// Varian Generic: bulan sabit ramping dan satu bintang tunggal yang hemat.
  void _paintGeneric(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _drawSlenderCrescent(
      canvas: canvas,
      center: Offset(w * 0.72, h * 0.46),
      radius: h * 0.22,
      color: goldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.42, h * 0.32),
      radius: h * 0.105,
      color: emeraldColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanTopOrnamentPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.goldColor != goldColor ||
        oldDelegate.emeraldColor != emeraldColor ||
        oldDelegate.windowFillColor != windowFillColor ||
        oldDelegate.cordColor != cordColor;
  }
}

/// Pelukis kisi geometris Islam statis (bintang delapan sudut / rub-el-hizb,
/// persegi sumbu aksen, garis sambungan antar-tile, dan belah ketupat sudut
/// oktagonal) yang dibatasi ke ukuran viewport aktif.
class _RamadanGeometricLatticePainter extends CustomPainter {
  static const int _maxTileColumns = 36;
  static const int _maxTileRows = 72;

  final Color primaryColor;
  final Color accentColor;
  final double tileSize;
  final double strokeWidth;

  const _RamadanGeometricLatticePainter({
    required this.primaryColor,
    required this.accentColor,
    required this.tileSize,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || tileSize <= 0) return;

    final cols = (size.width / tileSize).ceil().clamp(0, _maxTileColumns);
    final rows = (size.height / tileSize).ceil().clamp(0, _maxTileRows);
    if (cols == 0 || rows == 0) return;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final primaryPath = Path();
    final accentPath = Path();

    final half = tileSize * 0.5;
    final starRadius = tileSize * 0.27;
    final squareHalf = starRadius * 0.70710678;
    final cornerDiamond = tileSize * 0.125;

    for (var row = 0; row < rows; row++) {
      final top = row * tileSize;
      final cy = top + half;

      for (var col = 0; col < cols; col++) {
        final left = col * tileSize;
        final cx = left + half;

        primaryPath
          ..moveTo(cx, cy - starRadius)
          ..lineTo(cx + starRadius, cy)
          ..lineTo(cx, cy + starRadius)
          ..lineTo(cx - starRadius, cy)
          ..close();

        primaryPath
          ..moveTo(cx, top)
          ..lineTo(cx, cy - starRadius)
          ..moveTo(cx + starRadius, cy)
          ..lineTo(left + tileSize, cy)
          ..moveTo(cx, cy + starRadius)
          ..lineTo(cx, top + tileSize)
          ..moveTo(left, cy)
          ..lineTo(cx - starRadius, cy);

        accentPath.addRect(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: squareHalf * 2.0,
            height: squareHalf * 2.0,
          ),
        );

        primaryPath
          ..moveTo(left, top - cornerDiamond)
          ..lineTo(left + cornerDiamond, top)
          ..lineTo(left, top + cornerDiamond)
          ..lineTo(left - cornerDiamond, top)
          ..close();
      }
    }

    final primaryPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    final accentPaint = Paint()
      ..color = accentColor
      ..strokeWidth = (strokeWidth - 0.05).clamp(0.65, 0.9)
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    canvas.drawPath(primaryPath, primaryPaint);
    canvas.drawPath(accentPath, accentPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RamadanGeometricLatticePainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.tileSize != tileSize ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Pelukis vektor ramah & rapi untuk [RamadanBannerIllustration]: lentera
/// gantung, bulan sabit, bintang empat sudut, dan ketupat anyaman kecil.
///
/// Pada suasana [RamadanBannerIllustrationMood.festive], komposisi memuat
/// bulan sabit di kiri atas, dua bintang ceria, lentera di kanan-tengah, serta
/// ketupat anyaman di kiri bawah; pada suasana gentle, komposisinya lebih
/// tenang dengan satu bintang halus.
class _RamadanBannerIllustrationPainter extends CustomPainter {
  final RamadanBannerIllustrationMood mood;
  final Color goldColor;
  final Color emeraldColor;
  final Color windowFillColor;
  final Color ketupatFillColor;
  final Color ketupatWeaveColor;
  final Color cordColor;

  const _RamadanBannerIllustrationPainter({
    required this.mood,
    required this.goldColor,
    required this.emeraldColor,
    required this.windowFillColor,
    required this.ketupatFillColor,
    required this.ketupatWeaveColor,
    required this.cordColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;

    if (mood == RamadanBannerIllustrationMood.festive) {
      _drawCrescent(
        canvas: canvas,
        center: Offset(w * 0.25, h * 0.24),
        radius: w * 0.13,
        color: goldColor,
      );
      _drawFourPointStar(
        canvas: canvas,
        center: Offset(w * 0.42, h * 0.14),
        radius: w * 0.068,
        color: emeraldColor,
      );
      _drawFourPointStar(
        canvas: canvas,
        center: Offset(w * 0.87, h * 0.22),
        radius: w * 0.056,
        color: goldColor.withValues(alpha: 0.90),
      );
      _drawHangingLantern(
        canvas: canvas,
        cx: w * 0.65,
        cordTopY: 0.0,
        lanternTopY: h * 0.12,
        lanternWidth: w * 0.28,
        lanternHeight: h * 0.50,
        strokeWidth: 1.2,
        goldColor: goldColor,
        emeraldColor: emeraldColor,
        windowFillColor: windowFillColor,
        cordColor: cordColor,
      );
      _drawMiniKetupat(
        canvas: canvas,
        center: Offset(w * 0.30, h * 0.68),
        radius: w * 0.19,
        strokeWidth: 1.15,
        emeraldColor: emeraldColor,
        fillColor: ketupatFillColor,
        weaveColor: ketupatWeaveColor,
      );
      return;
    }

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.24, h * 0.27),
      radius: w * 0.125,
      color: goldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.41, h * 0.16),
      radius: w * 0.06,
      color: emeraldColor,
    );
    _drawMiniKetupat(
      canvas: canvas,
      center: Offset(w * 0.30, h * 0.70),
      radius: w * 0.17,
      strokeWidth: 1.1,
      emeraldColor: emeraldColor,
      fillColor: ketupatFillColor,
      weaveColor: ketupatWeaveColor,
    );
    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.72,
      cordTopY: 0.0,
      lanternTopY: h * 0.15,
      lanternWidth: w * 0.28,
      lanternHeight: h * 0.52,
      strokeWidth: 1.2,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanBannerIllustrationPainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.goldColor != goldColor ||
        oldDelegate.emeraldColor != emeraldColor ||
        oldDelegate.windowFillColor != windowFillColor ||
        oldDelegate.ketupatFillColor != ketupatFillColor ||
        oldDelegate.ketupatWeaveColor != ketupatWeaveColor ||
        oldDelegate.cordColor != cordColor;
  }
}

/// Pelukis geometris modern untuk [RamadanLanternCluster]: tiga lentera
/// gantung bertingkat, bulan sabit, dan tiga bintang empat sudut tanpa glow.
class _RamadanLanternClusterPainter extends CustomPainter {
  final Color goldColor;
  final Color emeraldColor;
  final Color windowFillColor;
  final Color cordColor;

  const _RamadanLanternClusterPainter({
    required this.goldColor,
    required this.emeraldColor,
    required this.windowFillColor,
    required this.cordColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.17, h * 0.27),
      radius: h * 0.135,
      color: goldColor,
    );

    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.28, h * 0.17),
      radius: h * 0.056,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.21, h * 0.57),
      radius: h * 0.044,
      color: goldColor.withValues(alpha: 0.85),
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.80, h * 0.22),
      radius: h * 0.048,
      color: emeraldColor.withValues(alpha: 0.90),
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.43,
      cordTopY: 0.0,
      lanternTopY: h * 0.25,
      lanternWidth: w * 0.155,
      lanternHeight: h * 0.37,
      strokeWidth: 1.15,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.67,
      cordTopY: 0.0,
      lanternTopY: h * 0.36,
      lanternWidth: w * 0.20,
      lanternHeight: h * 0.47,
      strokeWidth: 1.3,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.90,
      cordTopY: 0.0,
      lanternTopY: h * 0.14,
      lanternWidth: w * 0.125,
      lanternHeight: h * 0.30,
      strokeWidth: 1.05,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanLanternClusterPainter oldDelegate) {
    return oldDelegate.goldColor != goldColor ||
        oldDelegate.emeraldColor != emeraldColor ||
        oldDelegate.windowFillColor != windowFillColor ||
        oldDelegate.cordColor != cordColor;
  }
}

/// Pelukis geometris ringkas untuk [RamadanLanternStarAccent]: satu lentera
/// gantung, bulan sabit ramping, dan dua bintang kecil.
class _RamadanLanternStarAccentPainter extends CustomPainter {
  final Color goldColor;
  final Color emeraldColor;
  final Color windowFillColor;
  final Color cordColor;

  const _RamadanLanternStarAccentPainter({
    required this.goldColor,
    required this.emeraldColor,
    required this.windowFillColor,
    required this.cordColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;

    _drawCrescent(
      canvas: canvas,
      center: Offset(w * 0.27, h * 0.35),
      radius: w * 0.175,
      color: goldColor,
    );

    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.39, h * 0.18),
      radius: w * 0.075,
      color: emeraldColor,
    );
    _drawFourPointStar(
      canvas: canvas,
      center: Offset(w * 0.24, h * 0.72),
      radius: w * 0.062,
      color: goldColor.withValues(alpha: 0.85),
    );

    _drawHangingLantern(
      canvas: canvas,
      cx: w * 0.67,
      cordTopY: 0.0,
      lanternTopY: h * 0.20,
      lanternWidth: w * 0.36,
      lanternHeight: h * 0.64,
      strokeWidth: 1.25,
      goldColor: goldColor,
      emeraldColor: emeraldColor,
      windowFillColor: windowFillColor,
      cordColor: cordColor,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanLanternStarAccentPainter oldDelegate) {
    return oldDelegate.goldColor != goldColor ||
        oldDelegate.emeraldColor != emeraldColor ||
        oldDelegate.windowFillColor != windowFillColor ||
        oldDelegate.cordColor != cordColor;
  }
}

/// Menggambar satu lentera gantung geometris bergaris bersih (tali gantung,
/// cincin kecil, kubah runcing, badan berjendela zamrud lembut, rusuk vertikal,
/// alas, dan ujung bandul bawah) pada koordinat [cx].
void _drawHangingLantern({
  required Canvas canvas,
  required double cx,
  required double cordTopY,
  required double lanternTopY,
  required double lanternWidth,
  required double lanternHeight,
  required double strokeWidth,
  required Color goldColor,
  required Color emeraldColor,
  required Color windowFillColor,
  required Color cordColor,
}) {
  final halfW = lanternWidth * 0.5;
  final ringRadius = lanternWidth * 0.13;
  final ringCenterY = lanternTopY + ringRadius;
  final domeTopY = ringCenterY + ringRadius;
  final shoulderY = lanternTopY + lanternHeight * 0.26;
  final waistY = lanternTopY + lanternHeight * 0.74;
  final baseY = lanternTopY + lanternHeight * 0.86;
  final finialBottomY = lanternTopY + lanternHeight;

  final cordPaint = Paint()
    ..color = cordColor
    ..strokeWidth = strokeWidth * 0.85
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  final goldStroke = Paint()
    ..color = goldColor
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final emeraldStroke = Paint()
    ..color = emeraldColor.withValues(alpha: 0.85)
    ..strokeWidth = strokeWidth * 0.85
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final windowFill = Paint()
    ..color = windowFillColor
    ..style = PaintingStyle.fill;

  final goldFill = Paint()
    ..color = goldColor
    ..style = PaintingStyle.fill;

  canvas.drawLine(
    Offset(cx, cordTopY),
    Offset(cx, ringCenterY - ringRadius),
    cordPaint,
  );
  canvas.drawCircle(Offset(cx, ringCenterY), ringRadius, goldStroke);

  final domePath = Path()
    ..moveTo(cx - halfW * 0.76, shoulderY)
    ..quadraticBezierTo(
      cx - halfW * 0.46,
      domeTopY + (shoulderY - domeTopY) * 0.22,
      cx,
      domeTopY,
    )
    ..quadraticBezierTo(
      cx + halfW * 0.46,
      domeTopY + (shoulderY - domeTopY) * 0.22,
      cx + halfW * 0.76,
      shoulderY,
    )
    ..close();
  canvas.drawPath(domePath, windowFill);
  canvas.drawPath(domePath, goldStroke);

  final bodyPath = Path()
    ..moveTo(cx - halfW, shoulderY)
    ..lineTo(cx + halfW, shoulderY)
    ..lineTo(cx + halfW * 0.76, waistY)
    ..lineTo(cx - halfW * 0.76, waistY)
    ..close();
  canvas.drawPath(bodyPath, windowFill);
  canvas.drawPath(bodyPath, goldStroke);

  final innerArchTop = shoulderY + (waistY - shoulderY) * 0.20;
  final innerArchBottom = waistY - (waistY - shoulderY) * 0.14;
  final archHalfW = halfW * 0.34;
  final archPath = Path()
    ..moveTo(cx - archHalfW, innerArchBottom)
    ..lineTo(cx - archHalfW, innerArchTop + archHalfW * 0.7)
    ..quadraticBezierTo(
      cx,
      innerArchTop - archHalfW * 0.2,
      cx + archHalfW,
      innerArchTop + archHalfW * 0.7,
    )
    ..lineTo(cx + archHalfW, innerArchBottom);
  canvas.drawPath(archPath, emeraldStroke);

  final basePath = Path()
    ..moveTo(cx - halfW * 0.62, waistY)
    ..lineTo(cx + halfW * 0.62, waistY)
    ..lineTo(cx + halfW * 0.34, baseY)
    ..lineTo(cx - halfW * 0.34, baseY)
    ..close();
  canvas.drawPath(basePath, goldStroke);

  canvas.drawLine(
    Offset(cx, baseY),
    Offset(cx, finialBottomY - ringRadius * 0.6),
    goldStroke,
  );
  canvas.drawCircle(
    Offset(cx, finialBottomY - ringRadius * 0.55),
    ringRadius * 0.62,
    goldFill,
  );
}

/// Menggambar bulan sabit solid pada [center] dengan radius [radius].
void _drawCrescent({
  required Canvas canvas,
  required Offset center,
  required double radius,
  required Color color,
}) {
  final outer = Path()
    ..addOval(Rect.fromCircle(center: center, radius: radius));
  final cutout = Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(center.dx + radius * 0.44, center.dy - radius * 0.24),
        radius: radius * 0.84,
      ),
    );
  final crescent = Path.combine(PathOperation.difference, outer, cutout);
  canvas.drawPath(crescent, Paint()..color = color);
}

/// Menggambar bulan sabit lebih tipis dan ramping pada [center] dengan radius
/// [radius] untuk varian bacaan dan halaman umum.
void _drawSlenderCrescent({
  required Canvas canvas,
  required Offset center,
  required double radius,
  required Color color,
}) {
  final outer = Path()
    ..addOval(Rect.fromCircle(center: center, radius: radius));
  final cutout = Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(center.dx + radius * 0.30, center.dy - radius * 0.16),
        radius: radius * 0.88,
      ),
    );
  final crescent = Path.combine(PathOperation.difference, outer, cutout);
  canvas.drawPath(crescent, Paint()..color = color);
}

/// Menggambar satu bintang geometris empat sudut proporsional pada [center].
void _drawFourPointStar({
  required Canvas canvas,
  required Offset center,
  required double radius,
  required Color color,
}) {
  final inner = radius * 0.28;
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
  canvas.drawPath(path, Paint()..color = color);
}

/// Menggambar satu ketupat anyaman mini berbingkai zamrud dengan simpul tali
/// atas, pita ekor bawah, dan garis anyaman silang diagonal 2x2 pada [center].
void _drawMiniKetupat({
  required Canvas canvas,
  required Offset center,
  required double radius,
  required double strokeWidth,
  required Color emeraldColor,
  required Color fillColor,
  required Color weaveColor,
}) {
  final top = Offset(center.dx, center.dy - radius);
  final right = Offset(center.dx + radius, center.dy);
  final bottom = Offset(center.dx, center.dy + radius);
  final left = Offset(center.dx - radius, center.dy);

  final diamondPath = Path()
    ..moveTo(top.dx, top.dy)
    ..lineTo(right.dx, right.dy)
    ..lineTo(bottom.dx, bottom.dy)
    ..lineTo(left.dx, left.dy)
    ..close();

  final fillPaint = Paint()
    ..color = fillColor
    ..style = PaintingStyle.fill;

  final borderPaint = Paint()
    ..color = emeraldColor
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final weavePaint = Paint()
    ..color = weaveColor
    ..strokeWidth = strokeWidth * 0.8
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  final loopRadius = radius * 0.20;
  canvas.drawArc(
    Rect.fromCircle(
      center: Offset(top.dx, top.dy - loopRadius * 0.75),
      radius: loopRadius,
    ),
    3.14159265,
    3.14159265,
    false,
    borderPaint,
  );

  final tailLen = radius * 0.42;
  final tailSpread = radius * 0.30;
  canvas.drawLine(
    bottom,
    Offset(bottom.dx - tailSpread, bottom.dy + tailLen),
    borderPaint,
  );
  canvas.drawLine(
    bottom,
    Offset(bottom.dx + tailSpread, bottom.dy + tailLen),
    borderPaint,
  );

  canvas.drawPath(diamondPath, fillPaint);

  final topLeftMid = Offset.lerp(top, left, 0.5)!;
  final topRightMid = Offset.lerp(top, right, 0.5)!;
  final bottomLeftMid = Offset.lerp(bottom, left, 0.5)!;
  final bottomRightMid = Offset.lerp(bottom, right, 0.5)!;

  canvas.drawLine(topLeftMid, bottomRightMid, weavePaint);
  canvas.drawLine(topRightMid, bottomLeftMid, weavePaint);

  canvas.drawPath(diamondPath, borderPaint);
}
