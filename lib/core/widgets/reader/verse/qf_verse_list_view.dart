import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import '../../../../features/quran/domain/entities/verse.dart';
import '../../../../core/localization/app_language.dart';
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
  final bool showTajweed;
  final String? activeVerseKey;
  final int? activeWordPosition;
  final bool isAudioPlaying;

  /// Posisi audio saat ini, diteruskan ke kartu untuk menyelaraskan sapuan
  /// flowing word dengan bacaan.
  final Duration audioPosition;
  final ValueChanged<Verse>? onPlayVerse;
  final ValueChanged<Verse>? onTafsirVerse;
  final ValueChanged<Verse>? onShareVerse;
  final ValueChanged<Verse>? onBookmarkVerse;
  final ValueChanged<Verse>? onFavoriteVerse;

  /// Dipanggil saat tombol audio kata pada tooltip ditekan.
  final void Function(Verse verse, int wordPosition)? onPlayWord;

  /// Dipanggil saat sebuah kata dalam ayat diketuk pengguna (opsional penanganan kustom).
  final void Function(Verse verse, WordItem word, Rect targetRect)? onWordTap;

  final Set<int> favoriteVerseNumbers;
  final Set<int> bookmarkedVerseNumbers;
  final bool isLoadingMore;
  final AutoScrollController? autoScrollController;

  /// Laporan posisi kata yang sedang diputar, supaya reader bisa menggulir
  /// mengikuti kata tersebut di dalam ayat yang lebih panjang dari layar.
  final ValueChanged<Rect>? onActiveWordRect;

  /// Laporan posisi kartu ayat aktif, dipakai reader untuk menempatkan awal
  /// ayat di tengah layar (atau paling atas bila ayat lebih panjang).
  final ValueChanged<Rect>? onActiveVerseRect;

  /// Pasang [GlobalKey] pada tiap kartu ayat. Hanya dibutuhkan oleh sesi baca
  /// khatam (pelacak posisi scroll); reader bebas memakai scroll-ke-index.
  final bool attachVerseKeys;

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
    this.showTajweed = false,
    this.activeVerseKey,
    this.activeWordPosition,
    this.isAudioPlaying = false,
    this.audioPosition = Duration.zero,
    this.onPlayVerse,
    this.onTafsirVerse,
    this.onShareVerse,
    this.onBookmarkVerse,
    this.onFavoriteVerse,
    this.onPlayWord,
    this.onWordTap,
    this.favoriteVerseNumbers = const {},
    this.bookmarkedVerseNumbers = const {},
    this.isLoadingMore = false,
    this.autoScrollController,
    this.onActiveWordRect,
    this.onActiveVerseRect,
    this.attachVerseKeys = true,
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
                      context.l10n.commonRetry,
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
              final language = AppLanguage.fromCode(
                Localizations.localeOf(context).languageCode,
              );
              // Atribusi sama untuk semua ayat dari resource yang sama, jadi
              // cukup tampil sekali per section: hanya saat berbeda dari ayat
              // sebelumnya.
              final credit = verse.translationCredit(language);
              final showCredit =
                  credit.isNotEmpty &&
                  (verseIndex == 0 ||
                      verses[verseIndex - 1].translationCredit(language) !=
                          credit);
              final cardKey = attachVerseKeys
                  ? verseKeyMap.putIfAbsent(verse.verseKey, () => GlobalKey())
                  : null;

              final verseCard = QfVerseCard(
                key: cardKey,
                verseKey: verse.verseKey,
                verseNumber: '${verse.verseNumber}',
                arabicText: verse.textForFont(arabicFontFamily),
                tajweedText: verse.textUthmaniTajweed,
                showTajweed: showTajweed,
                translation: verse.translationIndo(language),
                translationCredit: showCredit ? credit : '',
                latinTransliteration: verse.latinTransliteration,
                words: verse.words,
                audioSegments: verse.audio?.segments ?? const [],
                activeWordPosition: isThisVerseActive
                    ? activeWordPosition
                    : null,
                isPlaying: isThisVerseActive && isAudioPlaying,
                audioPosition: isThisVerseActive
                    ? audioPosition
                    : Duration.zero,
                isActive: isThisVerseActive,
                onActiveWordRect: onActiveWordRect,
                onActiveVerseRect: onActiveVerseRect,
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
                onTafsirPressed: onTafsirVerse != null
                    ? () => onTafsirVerse!(verse)
                    : null,
                onSharePressed: onShareVerse != null
                    ? () => onShareVerse!(verse)
                    : null,
                onBookmarkPressed: onBookmarkVerse != null
                    ? () => onBookmarkVerse!(verse)
                    : null,
                onFavoritePressed: onFavoriteVerse != null
                    ? () => onFavoriteVerse!(verse)
                    : null,
                onPlayWordPressed: onPlayWord != null
                    ? (wordPos) => onPlayWord!(verse, wordPos)
                    : null,
                onWordTap: onWordTap != null
                    ? (word, rect) => onWordTap!(verse, word, rect)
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
