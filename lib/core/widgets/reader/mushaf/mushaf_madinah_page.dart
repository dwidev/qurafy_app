import 'package:flutter/material.dart';

import 'dart:math' as math;
import 'dart:ui';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../design_system/mushaf_theme.dart';
import '../../../extensions/context_extension.dart';
import '../../../design_system/spacing.dart';
import '../../../localization/app_language.dart';

import '../../../../features/quran/domain/entities/mushaf_page.dart';
import '../../../../features/quran/domain/entities/position.dart';

import 'mushaf_line_row.dart';
import 'mushaf_ornaments.dart';
import 'mushaf_surah_header_line.dart';

/// Rasio lebar terhadap tinggi halaman mushaf. Membatasi lebar halaman di
/// layar lebar (tablet) agar baris tidak direnggangkan selebar layar.
const double _pageWidthRatio = 0.60;

/// Lebar halaman acuan tempat ukuran teks dasar 21.0 terasa pas (ponsel).
const double _basePageWidth = 390.0;

/// Lebar halaman mushaf untuk [constraints]: penuh di ponsel, menyempit ke
/// dalam mengikuti rasio halaman pada layar yang lebih lebar.
double _pageWidthFor(BoxConstraints constraints) {
  if (!constraints.hasBoundedHeight) return constraints.maxWidth;
  return math.min(
    constraints.maxWidth,
    constraints.maxHeight * _pageWidthRatio,
  );
}

/// Satu halaman mushaf Madinah: tepat 15 baris presisi.
class MushafMadinahPage extends StatelessWidget {
  final MushafPage pageData;
  final Position? targetEndPosition;

  /// Dipanggil saat badge nomor ayat diketuk.
  final void Function(int surahId, int ayahNumber)? onAyahTap;

  /// `verseKey` ayat yang sedang diputar, untuk highlight kata.
  final String? activeVerseKey;

  /// Posisi kata aktif di dalam ayat yang sedang diputar.
  final int? activeWordPosition;

  /// Durasi audio kata aktif (untuk kecepatan sapuan flowing word).
  final Duration? activeWordDuration;

  /// Progres awal sapuan kata aktif (0..1) mengikuti posisi audio.
  final double activeWordStartProgress;

  /// Apakah audio murottal sedang diputar.
  final bool isAudioPlaying;

  /// Berhenti memutar audio (dipanggil dari nomor ayat yang sedang aktif).
  final VoidCallback? onStopAudio;

  /// Sinyal pulse badge nomor ayat (lihat `ModernAyahBadge`).
  final ValueNotifier<String?>? pulseVerseKey;

  /// Status favorit/bookmark per surah; halaman bisa memuat lebih dari satu
  /// surah, jadi penanda dicari berdasarkan `surahId` tiap kata.
  final Map<int, Set<int>> favoriteAyahsBySurah;
  final Map<int, Set<int>> bookmarkedAyahsBySurah;

  /// Ketuk dua kali nomor ayat = favorit (sama seperti tombol love).
  final void Function(int surahId, int ayahNumber)? onAyahFavoriteToggle;

  /// Aksi tambahan di bawah label "Bagian Besok" (mis. selesaikan jadwal).
  final Widget? belowTargetAction;

  /// `verseKey` ayat awal sesi; badge-nya diberi penanda "mulai".
  final String? startVerseKey;

  /// Sorotan mulai baru dijalankan setelah sesi dimulai.
  final bool highlightStartVerse;

  /// Kata pada/sebelum posisi ini tampil memudar (belum bisa disimpan).
  final Position? sessionStartPosition;

  /// Warnai teks mushaf dengan aturan tajwid (`textUthmaniTajweed`).
  final bool showTajweed;

  /// Mode hafalan: sembunyikan teks Arab dan tampilkan titik-titik, tetapi
  /// nomor ayat tetap tampil.
  final bool hideText;

  /// Reveal progresif saat merekam: jumlah kata (global, urut baca) yang sudah
  /// tampil. `null` = semua titik (mode [hideText] biasa).
  final int? revealWordCount;

  /// Progres sapuan kata aktif (0..1), digerakkan suara.
  final double revealFraction;

  /// Palet kertas halaman ini.
  final MushafTheme mushafTheme;

  const MushafMadinahPage({
    super.key,
    required this.pageData,
    this.targetEndPosition,
    this.onAyahTap,
    this.activeVerseKey,
    this.activeWordPosition,
    this.activeWordDuration,
    this.activeWordStartProgress = 0.0,
    this.isAudioPlaying = false,
    this.onStopAudio,
    this.pulseVerseKey,
    this.favoriteAyahsBySurah = const {},
    this.bookmarkedAyahsBySurah = const {},
    this.onAyahFavoriteToggle,
    this.belowTargetAction,
    this.startVerseKey,
    this.highlightStartVerse = false,
    this.sessionStartPosition,
    this.showTajweed = false,
    this.hideText = false,
    this.revealWordCount,
    this.revealFraction = 0.0,
    this.mushafTheme = mushafClassicTheme,
  });

  bool get _hasBlurredContent {
    if (targetEndPosition == null) return false;
    if (pageData.pageNumber < targetEndPosition!.page) return false;
    for (final line in pageData.lines) {
      for (final word in line.words) {
        if (isWordAfterTarget(word, targetEndPosition)) {
          return true;
        }
      }
    }
    for (final surah in pageData.surahsOnPage) {
      if (surah.id > targetEndPosition!.surah) {
        return true;
      }
    }
    return false;
  }

  Widget _buildSlotWidget(
    BuildContext context,
    MushafPageSlot slot,
    Position? targetEnd, {
    required double fontScale,
    required Map<int, int> lineStart,
  }) {
    final isSlotAfterTarget =
        targetEnd != null &&
        slot.surahId != null &&
        slot.surahId! > targetEnd.surah;

    Widget child = switch (slot.type) {
      MushafSlotType.verse => MushafJustifiedLineRow(
        line: slot.line!,
        scale: fontScale,
        targetEndPosition: targetEnd,
        onAyahTap: onAyahTap,
        activeVerseKey: activeVerseKey,
        activeWordPosition: activeWordPosition,
        activeWordDuration: activeWordDuration,
        activeWordStartProgress: activeWordStartProgress,
        isAudioPlaying: isAudioPlaying,
        onStopAudio: onStopAudio,
        pulseVerseKey: pulseVerseKey,
        favoriteAyahsBySurah: favoriteAyahsBySurah,
        bookmarkedAyahsBySurah: bookmarkedAyahsBySurah,
        onAyahFavoriteToggle: onAyahFavoriteToggle,
        startVerseKey: startVerseKey,
        highlightStartVerse: highlightStartVerse,
        sessionStartPosition: sessionStartPosition,
        showTajweed: showTajweed,
        hideText: hideText,
        revealWordCount: revealWordCount,
        revealFraction: revealFraction,
        revealStartIndex: slot.line == null
            ? 0
            : (lineStart[slot.line!.lineNumber] ?? 0),
        mushafTheme: mushafTheme,
      ),
      MushafSlotType.surahHeader => MushafSurahHeaderLine(
        surahId: slot.surahId ?? 1,
        pageData: pageData,
      ),
      MushafSlotType.bismillah => const MushafBismillahLine(),
      MushafSlotType.blank => const SizedBox.shrink(),
    };

    if (isSlotAfterTarget && slot.type != MushafSlotType.verse) {
      child = Opacity(
        opacity: 0.28,
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
          child: child,
        ),
      );
    }

    return child;
  }

  @override
  Widget build(BuildContext context) {
    return mushafTheme.wrap(context, Builder(builder: _buildThemedPage));
  }

  Widget _buildThemedPage(BuildContext context) {
    if (pageData.pageNumber == 1 || pageData.pageNumber == 2) {
      return MushafOpeningSpreadPage(
        pageData: pageData,
        targetEndPosition: targetEndPosition,
        onAyahTap: onAyahTap,
        activeVerseKey: activeVerseKey,
        activeWordPosition: activeWordPosition,
        activeWordDuration: activeWordDuration,
        activeWordStartProgress: activeWordStartProgress,
        isAudioPlaying: isAudioPlaying,
        onStopAudio: onStopAudio,
        pulseVerseKey: pulseVerseKey,
        favoriteAyahsBySurah: favoriteAyahsBySurah,
        bookmarkedAyahsBySurah: bookmarkedAyahsBySurah,
        onAyahFavoriteToggle: onAyahFavoriteToggle,
        startVerseKey: startVerseKey,
        highlightStartVerse: highlightStartVerse,
        sessionStartPosition: sessionStartPosition,
        showTajweed: showTajweed,
        hideText: hideText,
        mushafTheme: mushafTheme,
      );
    }

    final colors = context.colors;
    final slots = pageData.resolve15Slots();
    final hasBlur = _hasBlurredContent;

    // Indeks kata global per baris (urut baca) untuk reveal progresif.
    final lineStart = <int, int>{};
    var runningWords = 0;
    final orderedLines = [...pageData.lines]
      ..sort((a, b) => a.lineNumber.compareTo(b.lineNumber));
    for (final line in orderedLines) {
      lineStart[line.lineNumber] = runningWords;
      runningWords += line.words.where((word) => !word.isAyahEnd).length;
    }

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final pageWidth = _pageWidthFor(constraints);
                  final fontScale = pageWidth / _basePageWidth;
                  return Center(
                    child: SizedBox(
                      width: pageWidth,
                      child: CustomPaint(
                        foregroundPainter: MushafPageFramePainter(
                          color: colors.accent.withValues(alpha: 0.50),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 10.0,
                          ),
                          decoration: BoxDecoration(color: colors.surface),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < slots.length; i++)
                                Expanded(
                                  child: Container(
                                    alignment: Alignment.center,
                                    padding: EdgeInsets.symmetric(
                                      horizontal:
                                          slots[i].type == MushafSlotType.verse
                                          ? 4.0
                                          : 0.0,
                                    ),
                                    decoration: i < slots.length - 1
                                        ? BoxDecoration(
                                            border: Border(
                                              bottom: BorderSide(
                                                color: colors.accent.withValues(
                                                  alpha: 0.12,
                                                ),
                                                width: 0.7,
                                              ),
                                            ),
                                          )
                                        : null,
                                    child: _buildSlotWidget(
                                      context,
                                      slots[i],
                                      targetEndPosition,
                                      fontScale: fontScale,
                                      lineStart: lineStart,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            PageNumberFooter(
              pageNumber: pageData.pageNumber,
              translationCredit: pageData.translationCredit(
                _activeLanguage(context),
              ),
            ),
          ],
        ),
        if (hasBlur)
          Positioned(
            left: QurafySpacing.space6,
            right: QurafySpacing.space6,
            bottom: 28.0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _TomorrowLockBadge(),
                  if (belowTargetAction != null) ...[
                    const SizedBox(height: 8.0),
                    belowTargetAction!,
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Tampilan khusus modern terbingkai ornamen mushaf untuk Halaman 1 (Al-Fatihah)
/// dan Halaman 2 (Al-Baqarah 1-5).
class MushafOpeningSpreadPage extends StatelessWidget {
  final MushafPage pageData;
  final Position? targetEndPosition;

  /// Dipanggil saat badge nomor ayat diketuk.
  final void Function(int surahId, int ayahNumber)? onAyahTap;

  /// `verseKey` ayat yang sedang diputar, untuk highlight kata.
  final String? activeVerseKey;

  /// Posisi kata aktif di dalam ayat yang sedang diputar.
  final int? activeWordPosition;

  /// Durasi audio kata aktif (untuk kecepatan sapuan flowing word).
  final Duration? activeWordDuration;

  /// Progres awal sapuan kata aktif (0..1) mengikuti posisi audio.
  final double activeWordStartProgress;

  /// Apakah audio murottal sedang diputar.
  final bool isAudioPlaying;

  /// Berhenti memutar audio (dipanggil dari nomor ayat yang sedang aktif).
  final VoidCallback? onStopAudio;

  /// Sinyal pulse badge nomor ayat (lihat `ModernAyahBadge`).
  final ValueNotifier<String?>? pulseVerseKey;

  /// Status favorit/bookmark per surah; halaman bisa memuat lebih dari satu
  /// surah, jadi penanda dicari berdasarkan `surahId` tiap kata.
  final Map<int, Set<int>> favoriteAyahsBySurah;
  final Map<int, Set<int>> bookmarkedAyahsBySurah;

  /// Ketuk dua kali nomor ayat = favorit (sama seperti tombol love).
  final void Function(int surahId, int ayahNumber)? onAyahFavoriteToggle;

  /// Aksi tambahan di bawah label "Bagian Besok" (mis. selesaikan jadwal).
  final Widget? belowTargetAction;

  /// `verseKey` ayat awal sesi; badge-nya diberi penanda "mulai".
  final String? startVerseKey;

  /// Sorotan mulai baru dijalankan setelah sesi dimulai.
  final bool highlightStartVerse;

  /// Kata pada/sebelum posisi ini tampil memudar (belum bisa disimpan).
  final Position? sessionStartPosition;

  /// Warnai teks mushaf dengan aturan tajwid (`textUthmaniTajweed`).
  final bool showTajweed;

  /// Mode hafalan: sembunyikan teks Arab dan tampilkan titik-titik, tetapi
  /// nomor ayat tetap tampil.
  final bool hideText;

  /// Palet halaman pembuka; sama dengan halaman mushaf biasa.
  final MushafTheme mushafTheme;

  const MushafOpeningSpreadPage({
    super.key,
    required this.pageData,
    this.targetEndPosition,
    this.onAyahTap,
    this.activeVerseKey,
    this.activeWordPosition,
    this.activeWordDuration,
    this.activeWordStartProgress = 0.0,
    this.isAudioPlaying = false,
    this.onStopAudio,
    this.pulseVerseKey,
    this.favoriteAyahsBySurah = const {},
    this.bookmarkedAyahsBySurah = const {},
    this.onAyahFavoriteToggle,
    this.belowTargetAction,
    this.startVerseKey,
    this.highlightStartVerse = false,
    this.sessionStartPosition,
    this.showTajweed = false,
    this.hideText = false,
    this.mushafTheme = mushafClassicTheme,
  });

  bool get _hasBlurredContent {
    if (targetEndPosition == null) return false;
    if (pageData.pageNumber < targetEndPosition!.page) return false;
    for (final line in pageData.lines) {
      for (final word in line.words) {
        if (isWordAfterTarget(word, targetEndPosition)) {
          return true;
        }
      }
    }
    for (final surah in pageData.surahsOnPage) {
      if (surah.id > targetEndPosition!.surah) {
        return true;
      }
    }
    return false;
  }

  Widget _buildOpeningSlot(
    BuildContext context, {
    required List<MushafPageSlot> contentSlots,
    required int index,
    required int topBlankRows,
    required int surahId,
    required Color accent,
    required double fontScale,
  }) {
    final int contentIndex = index - topBlankRows;

    if (contentIndex < 0 || contentIndex >= contentSlots.length) {
      return MushafBlankOrnament(color: accent, alternate: index.isEven);
    }

    final slot = contentSlots[contentIndex];

    return switch (slot.type) {
      MushafSlotType.verse => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: MushafJustifiedLineRow(
          line: slot.line!,
          scale: fontScale,
          targetEndPosition: targetEndPosition,
          onAyahTap: onAyahTap,
          activeVerseKey: activeVerseKey,
          activeWordPosition: activeWordPosition,
          activeWordDuration: activeWordDuration,
          activeWordStartProgress: activeWordStartProgress,
          isAudioPlaying: isAudioPlaying,
          onStopAudio: onStopAudio,
          pulseVerseKey: pulseVerseKey,
          favoriteAyahsBySurah: favoriteAyahsBySurah,
          bookmarkedAyahsBySurah: bookmarkedAyahsBySurah,
          onAyahFavoriteToggle: onAyahFavoriteToggle,
          startVerseKey: startVerseKey,
          highlightStartVerse: highlightStartVerse,
          sessionStartPosition: sessionStartPosition,
          showTajweed: showTajweed,
          hideText: hideText,
          mushafTheme: mushafTheme,
        ),
      ),
      MushafSlotType.surahHeader => MushafSurahHeaderLine(
        surahId: slot.surahId ?? surahId,
        pageData: pageData,
      ),
      MushafSlotType.bismillah => const MushafBismillahLine(),
      MushafSlotType.blank => MushafBlankOrnament(
        color: accent,
        alternate: index.isEven,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasBlur = _hasBlurredContent;

    final surahId = pageData.pageNumber == 1 ? 1 : 2;
    final slots = pageData.resolve15Slots();
    final contentSlots = slots
        .where((slot) => slot.type != MushafSlotType.blank)
        .toList();
    final int blankRows = (15 - contentSlots.length).clamp(0, 15);
    final int topBlankRows = blankRows ~/ 2;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final pageWidth = _pageWidthFor(constraints);
                  final fontScale = pageWidth / _basePageWidth;
                  return Center(
                    child: SizedBox(
                      width: pageWidth,
                      child: CustomPaint(
                        foregroundPainter: MushafPageFramePainter(
                          color: colors.accent.withValues(alpha: 0.50),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 10.0,
                          ),
                          decoration: BoxDecoration(color: colors.surface),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < 15; i++)
                                Expanded(
                                  child: Container(
                                    alignment: Alignment.center,
                                    decoration: i < 14
                                        ? BoxDecoration(
                                            border: Border(
                                              bottom: BorderSide(
                                                color: colors.accent.withValues(
                                                  alpha: 0.12,
                                                ),
                                                width: 0.7,
                                              ),
                                            ),
                                          )
                                        : null,
                                    child: _buildOpeningSlot(
                                      context,
                                      contentSlots: contentSlots,
                                      index: i,
                                      topBlankRows: topBlankRows,
                                      surahId: surahId,
                                      accent: colors.accent,
                                      fontScale: fontScale,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            PageNumberFooter(
              pageNumber: pageData.pageNumber,
              translationCredit: pageData.translationCredit(
                _activeLanguage(context),
              ),
            ),
          ],
        ),
        if (hasBlur)
          Positioned(
            left: QurafySpacing.space6,
            right: QurafySpacing.space6,
            bottom: 28.0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _TomorrowLockBadge(),
                  if (belowTargetAction != null) ...[
                    const SizedBox(height: 8.0),
                    belowTargetAction!,
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Label "Bagian Besok" untuk area yang di-blur setelah target hari ini.
class _TomorrowLockBadge extends StatelessWidget {
  const _TomorrowLockBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: QurafySpacing.space2,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.lock, size: 14.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space2),
          Text(
            context.l10n.coreMushafTomorrowPortion,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bahasa antarmuka aktif, dibaca dari locale yang sudah dipasang MaterialApp
/// (sumbernya LocaleCubit). Tidak menambah dependensi provider baru.
AppLanguage _activeLanguage(BuildContext context) =>
    AppLanguage.fromCode(Localizations.localeOf(context).languageCode);
