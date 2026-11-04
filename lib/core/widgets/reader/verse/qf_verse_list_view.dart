import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import '../../../../features/quran/domain/entities/verse.dart';
import '../../../../features/quran/domain/utils/surah_bismillah_helper.dart';
import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';
import '../../qf_skeleton.dart';
import '../../qf_verse_card.dart';
import 'qf_surah_bismillah_header.dart';

class QfVerseListView extends StatelessWidget {
  static const _loadingSkeletonCount = 3;
  final List<Verse> verses;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Map<String, GlobalKey> verseKeyMap;
  final List<Widget>? footerWidgets;
  final String? arabicFontFamily;
  final double? arabicFontSize;
  final bool showTranslation;
  final bool showTransliteration;
  final String? activeVerseKey;
  final int? activeWordPosition;
  final bool isAudioPlaying;
  final ValueChanged<Verse>? onPlayVerse;
  final ValueChanged<Verse>? onBookmarkVerse;
  final ValueChanged<Verse>? onFavoriteVerse;
  final Set<int> favoriteVerseNumbers;
  final Set<int> bookmarkedVerseNumbers;
  final bool isLoadingMore;
  final AutoScrollController? autoScrollController;

  /// Tampilkan nama surah + basmalah sebagai pemisah saat bacaan berpindah
  /// surah (mis. di mode khatam plan yang lintas surah). Default `false` agar
  /// layar lain tidak ikut berubah.
  final bool showSurahBismillahHeader;

  /// Saat [showSurahBismillahHeader] aktif, tampilkan juga header untuk surah
  /// paling awal di daftar. Default `false` karena header judul target sudah
  /// tampil di atas.
  final bool showHeaderForFirstSurah;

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
    this.showTranslation = true,
    this.showTransliteration = false,
    this.activeVerseKey,
    this.activeWordPosition,
    this.isAudioPlaying = false,
    this.onPlayVerse,
    this.onBookmarkVerse,
    this.onFavoriteVerse,
    this.favoriteVerseNumbers = const {},
    this.bookmarkedVerseNumbers = const {},
    this.isLoadingMore = false,
    this.autoScrollController,
    this.showSurahBismillahHeader = false,
    this.showHeaderForFirstSurah = false,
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
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (index == 0) return const SizedBox(height: QurafySpacing.space2);

            final verseIndex = index - 1;
            if (verseIndex < verses.length) {
              final verse = verses[verseIndex];
              final isThisVerseActive = activeVerseKey == verse.verseKey;
              final cardKey = verseKeyMap.putIfAbsent(
                verse.verseKey,
                () => GlobalKey(),
              );

              final verseCard = QfVerseCard(
                key: cardKey,
                verseNumber: '${verse.verseNumber}',
                arabicText: verse.textForFont(arabicFontFamily),
                translation: verse.translationIndo,
                latinTransliteration: verse.latinTransliteration,
                words: verse.words,
                audioSegments: verse.audio?.segments ?? const [],
                activeWordPosition: isThisVerseActive
                    ? activeWordPosition
                    : null,
                isPlaying: isThisVerseActive && isAudioPlaying,
                isActive: isThisVerseActive,
                isFavorite: favoriteVerseNumbers.contains(verse.verseNumber),
                isBookmarked: bookmarkedVerseNumbers.contains(
                  verse.verseNumber,
                ),
                showTranslation: showTranslation,
                showTransliteration: showTransliteration,
                arabicFontFamily: arabicFontFamily,
                arabicFontSize: arabicFontSize,
                onPlayPressed: onPlayVerse != null
                    ? () => onPlayVerse!(verse)
                    : null,
                onBookmarkPressed: onBookmarkVerse != null
                    ? () => onBookmarkVerse!(verse)
                    : null,
                onFavoritePressed: onFavoriteVerse != null
                    ? () => onFavoriteVerse!(verse)
                    : null,
              );

              final item = _maybeWithSurahHeader(
                context,
                verses: verses,
                verseIndex: verseIndex,
                verse: verse,
                child: verseCard,
              );

              if (autoScrollController != null) {
                return AutoScrollTag(
                  key: ValueKey('verse_${verse.verseKey}'),
                  controller: autoScrollController!,
                  index: verseIndex,
                  child: item,
                );
              }

              return item;
            }

            final loadingEndIndex = verses.length + _loadingSkeletonCount;
            if (isLoadingMore && verseIndex < loadingEndIndex) {
              return const QfShimmer(child: QfVerseCardSkeleton());
            }

            final footerIndex =
                verseIndex -
                verses.length -
                (isLoadingMore ? _loadingSkeletonCount : 0);
            return footerWidgets![footerIndex];
          },
          childCount:
              1 +
              verses.length +
              (isLoadingMore ? _loadingSkeletonCount : 0) +
              (footerWidgets?.length ?? 0),
        ),
      ),
    );
  }

  /// Bungkus [child] dengan header surah + basmalah bila ayat ini adalah ayat
  /// pembuka surah baru di tengah bacaan. Header diletakkan di dalam item yang
  /// sama agar index auto-scroll tidak bergeser.
  Widget _maybeWithSurahHeader(
    BuildContext context, {
    required List<Verse> verses,
    required int verseIndex,
    required Verse verse,
    required Widget child,
  }) {
    if (!showSurahBismillahHeader) return child;

    final isTransition = SurahBismillahHelper.isSurahTransition(
      verses,
      verseIndex,
    );
    final isFirst = verseIndex == 0 && showHeaderForFirstSurah;
    if (!isTransition && !isFirst) return child;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QfSurahBismillahHeader(
          surahName: verse.surahName ?? '',
          surahNameArabic: verse.surahNameArabic,
          showBismillah: SurahBismillahHelper.shouldShowBismillah(verse),
          arabicFontFamily: arabicFontFamily,
          arabicFontSize: arabicFontSize,
        ),
        child,
      ],
    );
  }
}
