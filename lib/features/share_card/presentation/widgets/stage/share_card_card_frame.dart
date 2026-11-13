import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';

/// Bingkai tipis + bayangan lembut supaya kartu tetap terbaca sebagai kartu
/// walau gayanya tidak punya border sendiri (mis. `mushaf`, `sunyi`).
class ShareCardCardFrame extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final Widget child;

  const ShareCardCardFrame({
    super.key,
    required this.width,
    required this.height,
    required this.radius,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: colors.edge, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12.0,
            offset: const Offset(0.0, 3.0),
          ),
        ],
      ),
      child: child,
    );
  }
}
