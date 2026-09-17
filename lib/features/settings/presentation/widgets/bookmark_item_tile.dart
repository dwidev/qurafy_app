import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

enum SavedItemType { favorite, bookmark }

class SavedVerseItem {
  final String id;
  final String surahName;
  final int surahNumber;
  final int verseNumber;
  final int pageNumber;
  final int juzNumber;
  final String arabicText;
  final String translationText;
  final String? note;
  final SavedItemType type;
  final DateTime createdAt;

  const SavedVerseItem({
    required this.id,
    required this.surahName,
    required this.surahNumber,
    required this.verseNumber,
    required this.pageNumber,
    required this.juzNumber,
    required this.arabicText,
    required this.translationText,
    this.note,
    this.type = SavedItemType.favorite,
    required this.createdAt,
  });
}

class BookmarkItemTile extends StatelessWidget {
  final SavedVerseItem item;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEditNote;

  const BookmarkItemTile({
    super.key,
    required this.item,
    this.onTap,
    this.onDelete,
    this.onEditNote,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
            // Header: Surah & Verse badge + Hal/Juz + Action buttons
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
                        item.type == SavedItemType.favorite
                            ? LucideIcons.heart
                            : LucideIcons.bookmarkCheck,
                        size: 13,
                        color: item.type == SavedItemType.favorite
                            ? const Color(0xFFFB7185)
                            : colors.ink,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'QS. ${item.surahName} : ${item.verseNumber}',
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
                  'Hal ${item.pageNumber} • Juz ${item.juzNumber}',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.5,
                  ),
                ),
                const Spacer(),
                if (onEditNote != null)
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
            const SizedBox(height: 12),

            // Arabic text snippet
            Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  item.arabicText,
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
            const SizedBox(height: 8),

            // Indonesian translation snippet
            Text(
              item.translationText,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 12.5,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            // Optional Tadabbur Note Box
            if (item.note != null && item.note!.isNotEmpty) ...[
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
                        item.note!,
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
