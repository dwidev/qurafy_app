import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/share_card/domain/entities/share_card_data.dart';

import '../../domain/entities/inspiration_category.dart';
import 'inspiration_arabic_text.dart';

/// Kartu ayat read-only: teks Arab, terjemahan, referensi, aksi share.
///
/// Bukan `QfVerseCard`: kartu itu membawa audio, tooltip kata, dan tab — berat
/// untuk daftar inspirasi. Teks Arabnya tetap dirender lewat jalur yang sama
/// ([InspirationArabicText]) supaya tampilannya identik dengan reader.
class InspirationVerseCard extends StatelessWidget {
  final InspirationVerse verse;
  final VoidCallback onTap;

  const InspirationVerseCard({
    super.key,
    required this.verse,
    required this.onTap,
  });

  ShareCardVerseData _shareData() {
    return ShareCardVerseData.fromVerse(
      surahName: verse.surahName,
      surahNameArabic: verse.surahNameArabic,
      surahNumber: '${verse.surahNumber}',
      verseLabel: '${verse.ayahNumber}',
      arabicText: verse.shareArabicText,
      arabicTextIndopak: verse.textIndopak,
      translation: verse.displayTranslation,
      positionLabel: verse.positionLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 18.0,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space2,
        QurafySpacing.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  verse.reference,
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontSize: 11.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.l10n.coreShareLabel,
                onPressed: () =>
                    context.push(AppRouter.shareCardPath, extra: _shareData()),
                icon: Icon(
                  LucideIcons.share2,
                  size: 18.0,
                  color: colors.accent,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: QurafySpacing.space2),
            child: InspirationArabicText(verse: verse),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Padding(
            padding: const EdgeInsets.only(right: QurafySpacing.space2),
            child: Text(
              verse.displayTranslation,
              style: typography.body.copyWith(
                color: colors.ink.withValues(alpha: 0.85),
                fontSize: 14.0,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
