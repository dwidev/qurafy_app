import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

import '../../domain/entities/khatam_group.dart';

/// Kartu pilihan mode di Sheet Buat grup (`docs` §4.2).
///
/// Dua pilihan dengan visual jelas: ikon + judul + deskripsi. Saat terpilih,
/// kartu beralih `accentSoft` + border `accent` dan ikon terisi penanda aktif.
class GroupModeOptionCard extends StatelessWidget {
  final KhatamGroupMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  const GroupModeOptionCard({
    super.key,
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final icon = mode == KhatamGroupMode.estafet
        ? LucideIcons.users
        : LucideIcons.usersRound;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        padding: QurafySpacing.all4,
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          border: Border.all(
            color: isSelected ? colors.accent : colors.edge,
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40.0,
              height: 40.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? colors.accent : colors.edgeSoft,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
              ),
              child: Icon(
                icon,
                size: 20.0,
                color: isSelected ? colors.onAccent : colors.muted,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          mode.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 15.0,
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 6.0),
                        Icon(
                          LucideIcons.check,
                          size: 16.0,
                          color: colors.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    mode.description,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.5,
                      height: 1.4,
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
}
