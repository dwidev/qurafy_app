import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Membungkus satu kata dengan animasi mengecil lalu membesar saat diketuk.
///
/// Tap baru diteruskan setelah animasi selesai, jadi tooltip/aksi mengikuti
/// ritme "tekan" yang sama di reader ayat maupun mushaf.
class QfBouncyWordTap extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const QfBouncyWordTap({super.key, required this.child, required this.onTap});

  @override
  State<QfBouncyWordTap> createState() => _QfBouncyWordTapState();
}

class _QfBouncyWordTapState extends State<QfBouncyWordTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.88,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    HapticFeedback.lightImpact();
    await _controller.forward();
    if (mounted) {
      await _controller.reverse();
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(),
      onTapCancel: () => _controller.reverse(),
      onTap: _handleTap,
      child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
    );
  }
}
