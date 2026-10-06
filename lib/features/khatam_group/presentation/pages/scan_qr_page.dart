import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../../domain/entities/khatam_group.dart';

/// Layar pemindai QR grup (`docs` §5) — langit kamera gelap dengan bingkai
/// bidik elegan dan **pola titik yang berkelip** (muncul-hilang) sebagai tanda
/// sedang membaca kode.
///
/// **Sementara tanpa kamera asli.** Belum ada paket pemindai yang dipasang, jadi
/// layar ini hanya menyajikan pengalaman visualnya: setelah beberapa saat
/// "membidik", ia mengembalikan **`null`** (belum ada hasil) seperti QR yang
/// belum terbaca. Saat paket pemindai nyata masuk, ganti [_startMockCapture]
/// dengan callback dari stream kamera — sisa tata visual & alurnya tetap.
class ScanQrPage extends StatefulWidget {
  const ScanQrPage({super.key});

  /// Membuka layar pemindai dan mengembalikan grup yang terbaca, atau `null`
  /// bila dibatalkan / belum ada pemindaian. Pemanggil langsung memakai hasilnya
  /// untuk konfirmasi grup.
  static Future<KhatamGroup?> show(BuildContext context) {
    return Navigator.of(context).push<KhatamGroup>(
      MaterialPageRoute<KhatamGroup>(
        fullscreenDialog: true,
        builder: (_) => const ScanQrPage(),
      ),
    );
  }

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage>
    with SingleTickerProviderStateMixin {
  /// Pengendali gerak berkas pindai (naik-turun) di dalam bingkai bidik.
  late final AnimationController _scanController;

  /// Timer jeda "membidik" sebelum hasil mock dikembalikan. Disimpan agar bisa
  /// dibatalkan saat layar ditutup lebih dulu — kalau tidak, timer menggantung.
  Timer? _captureTimer;

  /// Kunci agar hasil mock hanya dikembalikan sekali.
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    // Berkas pindai bergerak naik-turun dengan mulus (bolak-balik), perlahan —
    // cepat membuat berkas terasa gugup, terlalu lambat terasa mati.
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _startMockCapture();
  }

  @override
  void dispose() {
    _captureTimer?.cancel();
    _scanController.dispose();
    super.dispose();
  }

  /// MENIRU pembacaan kamera: beri jeda singkat "membidik" seolah sedang
  /// memfokuskan QR.
  ///
  /// **Keterbatasan:** pemindaian QR belum didukung — tak ada paket kamera yang
  /// dipasang, dan tak ada use case "gabung dari QR". Karena itu layar ini
  /// mengembalikan `null` (tak ada hasil) alih-alih grup karangan; pengguna
  /// diarahkan ke tombol "Masukkan kode manual". Ganti isi method ini dengan
  /// hasil stream pemindai nyata (lalu panggil use case gabung) saat kamera
  /// tersedia.
  void _startMockCapture() {
    _captureTimer = Timer(const Duration(milliseconds: 1700), () {
      if (!mounted || _handled) return;
      _handled = true;
      _scanController.stop();
      Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Layar kamera selalu gelap, apa pun tema aplikasi — sehingga warna teks
    // dan bingkai ditulis eksplisit putih, bukan dari palet tema.
    final typography = context.typography;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Latar "pratinjau kamera": gradasi gelap ke pekat, meniru viewfinder
          // yang belum fokus — pengganti frame kamera sungguhan.
          const _CameraBackdrop(),

          SafeArea(
            child: Column(
              children: [
                _TopBar(onClose: () => Navigator.of(context).pop()),
                const Spacer(),
                _Viewfinder(sweep: _scanController),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    QurafySpacing.space8,
                    0,
                    QurafySpacing.space8,
                    QurafySpacing.space8,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Arahkan kamera ke QR grup',
                        textAlign: TextAlign.center,
                        style: typography.body.copyWith(
                          color: Colors.white,
                          fontSize: 15.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      Text(
                        'QR berisi kode undangan grup. Begitu terbaca, kamu '
                        'langsung diminta konfirmasi untuk bergabung.',
                        textAlign: TextAlign.center,
                        style: typography.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 12.5,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space5),
                      SizedBox(
                        width: double.infinity,
                        child: QfButton(
                          onPressed: () => Navigator.of(context).pop(),
                          variant: QfButtonVariant.secondary,
                          size: QfButtonSize.lg,
                          icon: LucideIcons.keyRound,
                          label: 'Masukkan kode manual',
                        ),
                      ),
                    ],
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

/// Latar gelap meniru pratinjau kamera yang belum fokus.
class _CameraBackdrop extends StatelessWidget {
  const _CameraBackdrop();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: 1.1,
          colors: [Color(0xFF1C1F22), Color(0xFF0A0A0A)],
        ),
      ),
    );
  }
}

/// Bar atas: tombol tutup bulat + judul & subjudul.
class _TopBar extends StatelessWidget {
  final VoidCallback onClose;

  const _TopBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space4,
        0,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 38.0,
              height: 38.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.x, size: 19.0, color: Colors.white),
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scan QR grup',
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1.0),
                Text(
                  'Pindai kode undangan untuk langsung bergabung.',
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.50),
                    fontSize: 12.0,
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

/// Bingkai bidik: sudut tebal, berkas pindai bercahaya, dan ladang titik yang
/// menyala saat berkas melewatinya.
class _Viewfinder extends StatelessWidget {
  final Animation<double> sweep;

  const _Viewfinder({required this.sweep});

  static const double _size = 248.0;
  static const double _corner = 30.0;
  static const double _stroke = 3.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Ladang titik + berkas pindai, satu lapisan agar titik menyala
          // mengikuti gerak berkas.
          Positioned.fill(
            child: AnimatedBuilder(
              animation: sweep,
              builder: (context, _) => CustomPaint(
                painter: _ScanPainter(t: sweep.value, corner: _corner),
              ),
            ),
          ),

          // Sudut bidik yang berdenyut tipis mengikuti irama berkas.
          AnimatedBuilder(
            animation: sweep,
            builder: (context, _) {
              final glow = 0.55 + 0.45 * math.sin(math.pi * sweep.value);
              return CustomPaint(
                size: const Size.square(_size),
                painter: _CornerPainter(
                  corner: _corner,
                  stroke: _stroke,
                  color: Colors.white.withValues(alpha: glow),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Melukis berkas pindai dan ladang titik yang menyala di sekitarnya.
///
/// Titik tersusun rapat; kecerahannya mengikuti jarak ke garis berkas yang
/// bergerak naik-turun. Jadi ketika berkas lewat, sebaris titik menyala lalu
/// meredup di belakangnya — memberi arah, kedalaman, dan pusat perhatian. Ini
/// jauh lebih hidup daripada titik yang berkedip acak.
class _ScanPainter extends CustomPainter {
  /// Fase 0..1 dari pengendali animasi.
  final double t;

  /// Tinggi area sudut, agar berkas tidak menyentuh kurung.
  final double corner;

  _ScanPainter({required this.t, required this.corner});

  static const double _spacing = 15.0;
  static const double _radius = 1.9;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final maxRadius = w / 2 - 8.0;

    // Posisi berkas: bergerak dari atas ke bawah di dalam area sudut.
    final beamY = corner + t * (h - 2 * corner);

    // Lebar "halo" berkas — titik di dalam rentang ini ikut menyala.
    final influence = h * 0.16;

    // --- 1. Ladang titik yang menyala mengikuti berkas ---
    final dot = Paint()..style = PaintingStyle.fill;
    for (double x = _spacing / 2; x < w; x += _spacing) {
      for (double y = _spacing / 2; y < h; y += _spacing) {
        final dx = x - cx;
        final dy = y - cy;
        if (dx * dx + dy * dy > maxRadius * maxRadius) continue;

        // Falloff halus terhadap jarak ke berkas (0 di luar, 1 tepat di garis).
        final d = (y - beamY).abs();
        final prox = (1 - d / influence).clamp(0.0, 1.0);
        final ease = prox * prox * (3 - 2 * prox); // smoothstep

        if (ease < 0.02) {
          // Titik jauh dari berkas: pangkal samar agar ladang tetap terasa.
          dot.color = Colors.white.withValues(alpha: 0.05);
          canvas.drawCircle(Offset(x, y), _radius * 0.5, dot);
          continue;
        }

        dot.color = Colors.white.withValues(alpha: 0.06 + ease * 0.85);
        canvas.drawCircle(Offset(x, y), _radius * (0.6 + ease * 0.9), dot);
      }
    }

    // --- 2. Berkas pindai bercahaya ---
    final beam = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.85),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(corner * 0.5, beamY - 1.0, w - corner, 2.0));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(corner * 0.5, beamY - 1.0, w - corner, 2.0),
        const Radius.circular(2.0),
      ),
      beam,
    );

    // Cahaya lembut di sekitar berkas.
    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.16),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: Offset(cx, beamY), radius: influence * 0.9),
          );
    canvas.drawCircle(Offset(cx, beamY), influence * 0.9, glow);
  }

  @override
  bool shouldRepaint(_ScanPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.corner != corner;
}

/// Empat sudut bidik bergaya kurung siku.
class _CornerPainter extends CustomPainter {
  final double corner;
  final double stroke;
  final Color color;

  _CornerPainter({
    required this.corner,
    required this.stroke,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;
    final inset = stroke / 2;

    // Kiri-atas
    canvas.drawPath(
      Path()
        ..moveTo(inset, corner)
        ..lineTo(inset, inset)
        ..lineTo(corner, inset),
      paint,
    );
    // Kanan-atas
    canvas.drawPath(
      Path()
        ..moveTo(w - corner, inset)
        ..lineTo(w - inset, inset)
        ..lineTo(w - inset, corner),
      paint,
    );
    // Kanan-bawah
    canvas.drawPath(
      Path()
        ..moveTo(w - inset, h - corner)
        ..lineTo(w - inset, h - inset)
        ..lineTo(w - corner, h - inset),
      paint,
    );
    // Kiri-bawah
    canvas.drawPath(
      Path()
        ..moveTo(corner, h - inset)
        ..lineTo(inset, h - inset)
        ..lineTo(inset, h - corner),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) =>
      oldDelegate.corner != corner ||
      oldDelegate.stroke != stroke ||
      oldDelegate.color != color;
}
