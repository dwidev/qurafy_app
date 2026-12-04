import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_verse_card.dart';
import 'package:qurafy_app/features/share_card/domain/entities/share_card_data.dart';

import '../../domain/entities/inspiration_category.dart';

/// Kartu ayat Inspiration memakai [QfVerseCard] yang sama dengan verse list
/// reader, supaya teks Arab (termasuk penanda tajwid) dirender oleh jalur yang
/// sudah terbukti — bukan Text biasa yang bisa memunculkan simbol aneh.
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
      arabicText: verse.displayText,
      translation: verse.displayTranslation,
      positionLabel: verse.positionLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hasTajweed = verse.textUthmani.contains('<rule');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: QurafySpacing.space2,
              bottom: QurafySpacing.space1,
            ),
            child: Text(
              verse.reference,
              style: typography.caption.copyWith(
                color: colors.accent,
                fontSize: 11.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          QfVerseCard(
            verseKey: verse.verseKey,
            verseNumber: '${verse.ayahNumber}',
            arabicText: verse.displayText,
            tajweedText: hasTajweed ? verse.textUthmani : null,
            showTajweed: hasTajweed,
            translation: verse.displayTranslation,
            showTranslation: true,
            showTransliteration: false,
            showBottomBorder: false,
            isInteractive: true,
            onSharePressed: () =>
                context.push(AppRouter.shareCardPath, extra: _shareData()),
          ),
        ],
      ),
    );
  }
}
