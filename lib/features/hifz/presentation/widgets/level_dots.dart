import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../hifz_session_controller.dart';

/// Empat titik penanda tingkat penyembunyian (L1–L4).
///
/// Titik aktif penuh, titik yang sudah dilewati setengah aksen, sisanya redup.
class LevelDots extends StatelessWidget {
  final HideLevel level;

  const LevelDots({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < HideLevel.values.length; i++) ...[
          if (i > 0) const SizedBox(width: 6.0),
          Container(
            width: 7.0,
            height: 7.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < level.index
                  ? colors.accent.withValues(alpha: 0.4)
                  : i == level.index
                  ? colors.accent
                  : colors.edgeSoft,
            ),
          ),
        ],
      ],
    );
  }
}
