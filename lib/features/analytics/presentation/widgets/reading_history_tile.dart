import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class ReadingHistoryItem {
  final String title;
  final String dateText;
  final int durationMinutes;
  final String pagesOrVerses;
  final bool isCompleted;

  const ReadingHistoryItem({
    required this.title,
    required this.dateText,
    required this.durationMinutes,
    required this.pagesOrVerses,
    required this.isCompleted,
  });
}

class ReadingHistoryTile extends StatelessWidget {
  final ReadingHistoryItem item;
  final VoidCallback? onTap;

  const ReadingHistoryTile({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
      child: Container(
        padding: const EdgeInsets.all(QurafySpacing.space3 + 2),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
          border: Border.all(color: colors.edgeSoft, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: item.isCompleted ? colors.accentSoft : colors.edgeSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                item.isCompleted
                    ? LucideIcons.checkCheck
                    : LucideIcons.bookOpen,
                size: 16,
                color: item.isCompleted ? colors.accent : colors.muted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 14.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.dateText} • ${item.pagesOrVerses}',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Text(
                '${item.durationMinutes} mnt',
                style: typography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 11.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
