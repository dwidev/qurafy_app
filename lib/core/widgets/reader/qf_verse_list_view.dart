import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../features/quran/domain/entities/verse.dart';
import '../../design_system/spacing.dart';
import '../../extensions/context_extension.dart';
import '../qf_skeleton.dart';
import '../qf_verse_card.dart';

class QfVerseListView extends StatelessWidget {
  final List<Verse> verses;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Map<String, GlobalKey> verseKeyMap;
  final List<Widget>? footerWidgets;
  final String? arabicFontFamily;
  final double? arabicFontSize;

  const QfVerseListView({
    super.key,
    required this.verses,
    required this.verseKeyMap,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.footerWidgets,
    this.arabicFontFamily,
    this.arabicFontSize,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (isLoading) {
      return SliverPadding(
        padding: QurafySpacing.horizontal4,
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => const QfShimmer(child: QfVerseCardSkeleton()),
            childCount: 5,
          ),
        ),
      );
    }

    if (errorMessage != null && errorMessage!.isNotEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.alertCircle, size: 40, color: colors.muted),
                const SizedBox(height: 12),
                Text(
                  errorMessage!,
                  style: typography.body.copyWith(color: colors.muted),
                  textAlign: TextAlign.center,
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: Icon(
                      LucideIcons.refreshCw,
                      size: 16,
                      color: colors.accent,
                    ),
                    label: Text(
                      'Coba Lagi',
                      style: typography.caption.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: QurafySpacing.horizontal4,
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          const SizedBox(height: QurafySpacing.space2),
          ...verses.map(
            (v) => QfVerseCard(
              key: verseKeyMap.putIfAbsent(v.verseKey, () => GlobalKey()),
              verseNumber: '${v.verseNumber}',
              arabicText: v.textUthmani,
              translation: v.translation,
              arabicFontFamily: arabicFontFamily,
              arabicFontSize: arabicFontSize,
            ),
          ),
          if (footerWidgets != null && footerWidgets!.isNotEmpty)
            ...footerWidgets!,
        ]),
      ),
    );
  }
}
