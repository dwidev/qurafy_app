import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../extensions/context_extension.dart';

class QfLoadingDialog extends StatefulWidget {
  const QfLoadingDialog({super.key});

  static bool _isShowing = false;

  static void show(BuildContext context) {
    if (_isShowing) return;
    _isShowing = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) => const QfLoadingDialog(),
    ).then((_) {
      _isShowing = false;
    });
  }

  static void hide(BuildContext context) {
    if (_isShowing && Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
      _isShowing = false;
    }
  }

  @override
  State<QfLoadingDialog> createState() => _QfLoadingDialogState();
}

class _QfLoadingDialogState extends State<QfLoadingDialog>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late Animation<double> _rotationAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _colorController;
  Timer? _letterTimer;

  // Rangkaian huruf Iqra: Alif - Qaf - Ra - Hamzah (اقرأ)
  static const List<String> _iqraLetters = ['ا', 'ق', 'ر', 'أ'];

  static const List<Color> _cycleColors = [
    Color(0xFF16A34A), // Brand Accent Green
    Color(0xFF059669), // Emerald
    Color(0xFF0D9488), // Teal
    Color(0xFF10B981), // Light Emerald
    Color(0xFF22C55E), // Vivid Green
    Color(0xFF16A34A), // Loop back
  ];

  int _currentLetterIndex = 0;

  @override
  void initState() {
    super.initState();

    // Rotasi titik bersambung (pelan -> kencang -> pelan)
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _rotationAnimation = CurvedAnimation(
      parent: _rotationController,
      curve: Curves.easeInOutCubic,
    );

    // Animasi perubahan warna lingkaran titik
    _colorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    // Denyut halus pada huruf
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Berganti huruf Iqra dengan tempo tenang dan rileks (1.2 detik per huruf)
    _letterTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
      if (mounted) {
        setState(() {
          _currentLetterIndex = (_currentLetterIndex + 1) % _iqraLetters.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _letterTimer?.cancel();
    _rotationController.dispose();
    _colorController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Color _getCurrentColor() {
    final t = _colorController.value * (_cycleColors.length - 1);
    final index = t.floor();
    final nextIndex = (index + 1) % _cycleColors.length;
    final progress = t - index;
    return Color.lerp(_cycleColors[index], _cycleColors[nextIndex], progress)!;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return PopScope(
      canPop: false,
      child: Material(
        type: MaterialType.transparency,
        child: Center(
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.edgeSoft, width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Dotted circular trail dengan warna dinamis yang berubah-ubah
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _rotationAnimation,
                        _colorController,
                      ]),
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _rotationAnimation.value * 2 * math.pi,
                          child: CustomPaint(
                            size: const Size(48, 48),
                            painter: _DottedCirclePainter(
                              dotColor: _getCurrentColor(),
                              dotCount: 10,
                            ),
                          ),
                        );
                      },
                    ),

                    // Huruf Iqra di tengah dengan transisi lembut
                    ScaleTransition(
                      scale: _pulseAnimation,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 450),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                        ),
                        child: Text(
                          _iqraLetters[_currentLetterIndex],
                          key: ValueKey<int>(_currentLetterIndex),
                          style: typography.fontVoice.copyWith(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DottedCirclePainter extends CustomPainter {
  final Color dotColor;
  final int dotCount;

  const _DottedCirclePainter({required this.dotColor, this.dotCount = 10});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3.5;

    for (int i = 0; i < dotCount; i++) {
      final angle = (i * 2 * math.pi / dotCount);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);

      final progress = (i + 1) / dotCount;
      final dotRadius = 1.2 + (progress * 1.5);
      final dotOpacity = 0.12 + (progress * 0.88);

      final paint = Paint()
        ..color = dotColor.withValues(alpha: dotOpacity)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(x, y), dotRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedCirclePainter oldDelegate) {
    return oldDelegate.dotColor != dotColor || oldDelegate.dotCount != dotCount;
  }
}
