import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/saved_verse.dart';

class SavedVerseCard extends StatelessWidget {
  final SavedVerse verse;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEditNote;

  const SavedVerseCard({
    super.key,
    required this.verse,
    this.onTap,
    this.onDelete,
    this.onEditNote,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final isFavorite = verse.type == SavedVerseType.favorite;
    final arabicSnippet = verse.textUthmani.isNotEmpty
        ? verse.textUthmani
        : (verse.textIndopak.isNotEmpty ? verse.textIndopak : verse.textImlaei);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Badge Surah & Ayat + Actions
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isFavorite
                            ? LucideIcons.heart
                            : LucideIcons.bookmarkCheck,
                        size: 13,
                        color: isFavorite
                            ? const Color(0xFFFB7185)
                            : colors.ink,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'QS. ${verse.surahName} : ${verse.verseNumber}',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Hal ${verse.pageNumber} • Juz ${verse.juzNumber}',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.5,
                  ),
                ),
                const Spacer(),
                if (!isFavorite && onEditNote != null)
                  IconButton(
                    icon: Icon(
                      LucideIcons.pencil,
                      size: 14,
                      color: colors.muted,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    constraints: const BoxConstraints(),
                    onPressed: onEditNote,
                  ),
                if (onDelete != null)
                  IconButton(
                    icon: Icon(
                      LucideIcons.trash2,
                      size: 14,
                      color: colors.faint,
                    ),
                    padding: const EdgeInsets.only(left: 6),
                    constraints: const BoxConstraints(),
                    onPressed: onDelete,
                  ),
              ],
            ),

            // Arabic text snippet (if available from enriched API response)
            if (arabicSnippet.isNotEmpty) ...[
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.rtl,
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    arabicSnippet,
                    style: typography.arabic.copyWith(
                      fontSize: 22.0,
                      color: colors.ink,
                      height: 1.8,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],

            // Translation snippet
            if (verse.translationId.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                verse.translationId,
                style: typography.caption.copyWith(
                  color: colors.body,
                  fontSize: 12.5,
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            // Tadabbur Note
            if (verse.note != null && verse.note!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.paper,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      LucideIcons.notebookPen,
                      size: 13,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        verse.note!,
                        style: typography.caption.copyWith(
                          color: colors.ink,
                          fontSize: 12.0,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
