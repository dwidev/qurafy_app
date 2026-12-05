import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../../domain/entities/group_invite_code.dart';
import '../../domain/entities/khatam_group.dart';
import '../bloc/my_group/my_group_bloc.dart';
import '../l10n/khatam_group_labels.dart';

/// Hasil dari [ScanQrPage].
sealed class ScanQrOutcome {
  const ScanQrOutcome();
}

/// QR terbaca dan pengguna berhasil bergabung ke [group].
class ScanQrJoined extends ScanQrOutcome {
  final KhatamGroup group;

  /// Pesan sekali-pakai dari hasil gabung (mis. porsi dihitung ulang).
  final String? message;

  const ScanQrJoined(this.group, {this.message});
}

/// Pengguna memilih jalur "Masukkan kode manual" — pemanggil yang membuka
/// dialog kode, karena di sanalah jalur itu didefinisikan (home page).
class ScanQrManualRequested extends ScanQrOutcome {
  const ScanQrManualRequested();
}

/// Layar pemindai QR grup (`docs` §5) — kamera **realtime tanpa tombol jepret**:
/// begitu QR masuk bingkai, kode langsung dibaca dan pengguna dibawa masuk.
///
/// Alur: kamera menyala → [MobileScanner] melaporkan tiap bingkai → QR pertama
/// yang sah diambil kodenya ([extractInviteCode]) → pemindaian dihentikan →
/// gabung lewat [MyGroupBloc] (`JoinGroupEvent`, sama seperti dialog kode
/// manual) → grup hasil dikembalikan ke pemanggil.
///
/// Kode undangan adalah 6 karakter base32 tanpa `I/O/0/1` (§3.20.7). QR bisa
/// berupa kode telanjang (`A2B3C4`) **atau** URL/deep-link yang memuatnya, jadi
/// kode diambil dari mana pun di dalam teks — bukan hanya cocok utuh.
class ScanQrPage extends StatefulWidget {
  const ScanQrPage({super.key});

  /// Membuka layar pemindai dan mengembalikan [ScanQrOutcome], atau `null` bila
  /// dibatalkan (tombol tutup / gesture kembali).
  static Future<ScanQrOutcome?> show(BuildContext context) {
    return Navigator.of(context).push<ScanQrOutcome>(
      MaterialPageRoute<ScanQrOutcome>(
        fullscreenDialog: true,
        builder: (_) => BlocProvider(
          create: (_) => GetIt.I<MyGroupBloc>(),
          child: const ScanQrPage(),
        ),
      ),
    );
  }

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage>
    with SingleTickerProviderStateMixin {
  /// Pengendali kamera — dipakai untuk menghentikan pemindaian setelah kode
  /// terbaca (hemat baterai & cegah pembacaan ganda).
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  /// Pengendali gerak berkas pindai (naik-turun) di dalam bingkai bidik.
  late final AnimationController _scanController;

  /// Kunci agar hanya QR pertama yang diproses.
  bool _handled = false;

  /// Aksi gabung sedang berjalan (memanggil API).
  bool _isJoining = false;

  /// Pesan galat (kode tak terbaca, server menolak, dll).
  String? _error;

  /// `true` bila [_error] berasal dari QR yang isinya bukan kode undangan —
  /// dipakai untuk mewarnai pesan merah (bukan galat server yang netral).
  bool _errorIsQrMismatch = false;

  /// Pesan saat kamera tak bisa dipakai (izin ditolak, perangkat tanpa kamera,
  /// gagal dibuka). Diisi dari `errorBuilder` [MobileScanner]; `null` = kamera
  /// berjalan normal. Selama terisi, bingkai bidik disembunyikan & jalur kode
  /// manual ditonjolkan.
  String? _cameraErrorMessage;

  /// `true` bila kamera tak bisa dipakai — apa pun sebabnya.
  bool get _cameraUnavailable => _cameraErrorMessage != null;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanController.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Dipanggil untuk tiap kode yang terdeteksi. Kode sah pertama memenangkan
  /// balapan; sisanya (dan bingkai-bingkai berikutnya) diabaikan.
  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handled || _isJoining) return;

    String? code;
    for (final barcode in capture.barcodes) {
      code = extractInviteCode(barcode.rawValue);
      if (code != null) break;
    }
    if (code == null) {
      if (!_errorIsQrMismatch) HapticFeedback.heavyImpact();
      if (mounted) {
        setState(() {
          _error = context.l10n.khatamGroupQrInvalid;
          _errorIsQrMismatch = true;
        });
      }
      return;
    }

    _handled = true;
    // Getar halus: isyarat "terbaca" tanpa harus menatap layar.
    HapticFeedback.mediumImpact();
    await _controller.stop();

    if (!mounted) return;
    setState(() {
      _isJoining = true;
      _error = null;
      _errorIsQrMismatch = false;
    });

    context.read<MyGroupBloc>().add(
      JoinGroupEvent(code: code, personalPlanAction: PersonalPlanAction.keep),
    );
  }

  /// Kamera tak bisa dipakai (izin ditolak / tanpa kamera) — alihkan ke jalur
  /// kode manual: tutup pemindai dengan sinyal agar pemanggil membuka dialognya.
  void _useManualCode() {
    Navigator.of(context).pop(const ScanQrManualRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MyGroupBloc, MyGroupState>(
      listener: (context, state) {
        if (!mounted) return;
        switch (state) {
          case MyGroupLoaded(:final group, :final message):
            Navigator.of(context).pop(ScanQrJoined(group, message: message));
          case MyGroupFailure(:final message, :final code):
            // Gagal gabung (kode kedaluwarsa, grup penuh, dst.): tampilkan dan
            // buka lagi pemindaian supaya user bisa mencoba QR lain.
            setState(() {
              _isJoining = false;
              _error = localizedKhatamGroupError(context.l10n, code, message);
              _errorIsQrMismatch = false;
            });
            _resumeScanning();
          default:
            break;
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Pratinjau kamera langsung. `errorBuilder` menangani izin ditolak
            // / perangkat tanpa kamera / gagal dibuka dengan latar gelap +
            // pesan pengganti; flag-nya dipakai untuk menyembunyikan bingkai
            // bidik supaya tak menyesatkan.
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) {
                _reportCameraError(error, context.l10n);
                return const _CameraBackdrop();
              },
              // Isi latar layar tanpa distorsi.
              fit: BoxFit.cover,
            ),

            const _Vignette(),

            SafeArea(
              child: Column(
                children: [
                  _TopBar(onClose: () => Navigator.of(context).pop()),
                  const Spacer(),
                  // Bingkai bidik hanya bermakna bila kamera benar-benar jalan;
                  // saat kamera tak tersedia, sembunyikan agar tak seolah siap
                  // memindai.
                  if (!_cameraUnavailable)
                    _Viewfinder(sweep: _scanController, paused: _isJoining),
                  const SizedBox(height: QurafySpacing.space5),
                  // Baris status: sedang join / galat / instruksi.
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space8,
                    ),
                    child: _cameraUnavailable
                        ? _CameraNotice(message: _cameraErrorMessage!)
                        : _StatusMessage(
                            isJoining: _isJoining,
                            error: _error,
                            isError: _errorIsQrMismatch,
                          ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      QurafySpacing.space8,
                      0,
                      QurafySpacing.space8,
                      QurafySpacing.space4,
                    ),
                    child: QfButton(
                      onPressed: _isJoining ? null : _useManualCode,
                      // Netral (tak hijau) — jalur alternatif, bukan aksi
                      // utama. Tetap sama baik kamera tersedia atau tidak.
                      variant: QfButtonVariant.secondary,
                      size: QfButtonSize.lg,
                      icon: LucideIcons.keyRound,
                      label: context.l10n.khatamGroupEnterCodeManual,
                      expand: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Nyalakan kembali pemindaian setelah galat (bukan setelah sukses).
  void _resumeScanning() {
    _handled = false;
    // Beri jeda sangat singkat agar state sempat tenang sebelum kamera lagi.
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (mounted && !_isJoining) _controller.start();
    });
  }

  String _cameraErrorLabel(
    MobileScannerException error,
    AppLocalizations l10n,
  ) {
    if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
      return l10n.khatamGroupCameraPermission;
    }
    // Perangkat tanpa kamera (atau kamera tak didukung) → mobile_scanner
    // memetakan `MOBILE_SCANNER_NO_CAMERA_ERROR` ke `unsupported`.
    if (error.errorCode == MobileScannerErrorCode.unsupported) {
      return l10n.khatamGroupNoCamera;
    }
    return l10n.khatamGroupCameraFailed;
  }

  /// Dipanggil dari `errorBuilder` (saat build) — jadi setter flag dilakukan di
  /// frame berikutnya, bukan `setState` langsung di dalam build.
  void _reportCameraError(MobileScannerException error, AppLocalizations l10n) {
    final label = _cameraErrorLabel(error, l10n);
    if (_cameraErrorMessage == label) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _cameraErrorMessage = label);
    });
  }
}

/// Pesan status di bawah bingkai: instruksi / sedang gabung / galat.
///
/// [isError] `true` (QR bukan kode undangan) → pesan & latar merah tegas,
/// menandakan "salah", bukan galat server yang netral.
class _StatusMessage extends StatelessWidget {
  final bool isJoining;
  final String? error;
  final bool isError;

  const _StatusMessage({
    required this.isJoining,
    required this.error,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final danger = colors.danger;

    if (isJoining) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 15.0,
            height: 15.0,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Text(
            context.l10n.khatamGroupConnecting,
            style: typography.body.copyWith(
              color: Colors.white,
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    if (error != null) {
      // Pesan "salah" (QR bukan undangan) → merah tegas; galat server → netral.
      final Color accent = isError ? danger : Colors.white;
      final Color bg = isError
          ? danger.withValues(alpha: 0.16)
          : Colors.white.withValues(alpha: 0.10);
      final Border? border = isError
          ? Border.all(color: danger.withValues(alpha: 0.6), width: 1.0)
          : null;

      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        decoration: BoxDecoration(
          color: bg,
          border: border,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? LucideIcons.alertCircle : LucideIcons.info,
              size: 15.0,
              color: accent,
            ),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                error!,
                style: typography.caption.copyWith(
                  color: accent,
                  fontSize: 12.5,
                  height: 1.4,
                  fontWeight: isError ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Text(
      context.l10n.khatamGroupScanHint,
      textAlign: TextAlign.center,
      style: typography.body.copyWith(
        color: Colors.white,
        fontSize: 15.0,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Pemberitahuan kamera tak tersedia (izin ditolak / tanpa kamera / gagal
/// dibuka) — lebih tegas daripada [_StatusMessage] karena ini memblokir
/// pemindaian.
class _CameraNotice extends StatelessWidget {
  final String message;

  const _CameraNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14.0),
      ),
      child: Column(
        children: [
          const Icon(LucideIcons.cameraOff, size: 30.0, color: Colors.white70),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            message,
            textAlign: TextAlign.center,
            style: typography.body.copyWith(
              color: Colors.white,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Latar gelap pengganti pratinjau kamera saat kamera tak tersedia.
///
/// Hanya latar — pesannya ditampilkan oleh [_CameraNotice] di depannya, supaya
/// tidak muncul dua kali.
class _CameraBackdrop extends StatelessWidget {
  const _CameraBackdrop();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: 1.1,
          colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
        ),
      ),
    );
  }
}

/// Selubung gelap tipis di tepi layar agar fokus ke bingkai bidik.
class _Vignette extends StatelessWidget {
  const _Vignette();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 0.9,
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
            stops: const [0.6, 1.0],
          ),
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
                color: Colors.black.withValues(alpha: 0.35),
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
                  context.l10n.khatamGroupScanTitle,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1.0),
                Text(
                  context.l10n.khatamGroupScanSubtitle,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.70),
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

  /// Saat true, pendaran ditenangkan (kode terbaca / sedang join).
  final bool paused;

  const _Viewfinder({required this.sweep, required this.paused});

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
              final glow = paused
                  ? 1.0
                  : 0.55 + 0.45 * math.sin(math.pi * sweep.value);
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
/// meredup di belakangnya — memberi arah, kedalaman, dan pusat perhatian.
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
