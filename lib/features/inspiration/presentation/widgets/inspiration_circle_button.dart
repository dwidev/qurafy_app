import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Tombol ikon bulat berlatar paper transparan, supaya tetap terbaca saat
/// duduk di atas foto banner.
class InspirationCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  /// Warna ikon; `null` = warna tinta tema.
  final Color? color;

  const InspirationCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 18.0,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: size, color: color ?? colors.ink),
      style: IconButton.styleFrom(
        backgroundColor: colors.paper.withValues(alpha: 0.7),
        fixedSize: const Size.square(36.0),
        shape: const CircleBorder(),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
