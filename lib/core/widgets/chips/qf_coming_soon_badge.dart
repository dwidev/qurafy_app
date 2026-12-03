import 'package:flutter/material.dart';

import '../../design_system/spacing.dart';
import '../../extensions/context_extension.dart';

/// Lencana kecil "Segera hadir" untuk opsi atau fitur yang belum dirilis.
///
/// Hijau pucat dengan teks hijau pekat: menandai sesuatu yang akan datang, bukan
/// peringatan, jadi tidak boleh senada dengan state "redup/tidak tersedia" di
/// sekitarnya.
class QfComingSoonBadge extends StatelessWidget {
  const QfComingSoonBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.5),
      decoration: BoxDecoration(
        color: colors.accentFaint,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Text(
        context.l10n.coreComingSoon,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: typography.caption.copyWith(
          color: colors.accentDeep,
          fontSize: 10.0,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
