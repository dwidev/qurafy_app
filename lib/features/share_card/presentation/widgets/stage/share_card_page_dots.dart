import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';

/// Indikator posisi gaya: pil aktif memanjang, sisanya titik.
class ShareCardPageDots extends StatelessWidget {
  final int count;
  final int currentIndex;

  const ShareCardPageDots({
    super.key,
    required this.count,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: i == currentIndex ? 16.0 : 5.0,
            height: 5.0,
            decoration: BoxDecoration(
              color: i == currentIndex ? colors.ink : colors.edgeSoft,
              borderRadius: BorderRadius.circular(3.0),
            ),
          ),
      ],
    );
  }
}
