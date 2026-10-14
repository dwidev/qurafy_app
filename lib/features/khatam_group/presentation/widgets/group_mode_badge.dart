import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

import '../../domain/entities/khatam_group.dart';

/// Badge mode grup — `Estafet` atau `Khatam Bersama` (`docs` §3).
///
/// Netral (bukan aksen) supaya mode terbaca sebagai label, bukan status.
class GroupModeBadge extends StatelessWidget {
  final KhatamGroupMode mode;

  const GroupModeBadge({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Text(
        mode.label,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontWeight: FontWeight.w600,
          fontSize: 11.0,
        ),
      ),
    );
  }
}
