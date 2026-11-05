import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:math' as math;
import 'dart:ui';

import '../../../extensions/context_extension.dart';

import '../../../../features/quran/domain/entities/mushaf_page.dart';
import '../../../../features/quran/domain/entities/position.dart';

import 'mushaf_ornaments.dart';
import '../qf_animated_saved_icon.dart';
import '../qf_flowing_word.dart';

/// Menentukan apakah kata tertentu berada setelah posisi target bacaan hari ini.
bool isWordAfterTarget(MushafWord word, Position? endPosition) {
  if (endPosition == null) return false;
  if (word.pageNumber < endPosition.page) return false;
  if (word.pageNumber > endPosition.page) return true;
  if (word.surahId > endPosition.surah) return true;
  if (word.surahId < endPosition.surah) return false;
  final ayah =
      word.ayahNumber ??
      int.tryParse(word.verseKey.split(':').lastOrNull ?? '');
  if (ayah == null) return false;
  return ayah > endPosition.verse;
}

/// Satu baris mushaf Madinah dengan justified rata kanan-kiri penuh tanpa nomor baris.
///
/// Bila lebar teks baris melebihi batas horizontal kontainer, baris diskalakan
/// proporsional via [FittedBox] agar tidak terjadi overflow tanpa mengubah susunan
/// dan urutan kata antarbaris mushaf.
class MushafJustifiedLineRow extends StatefulWidget {
  final MushafLine line;
  final Position? targetEndPosition;

  /// Dipanggil saat badge nomor ayat diketuk. `surahId` dan `ayahNumber`
  /// diambil dari kata penanda akhir ayat itu sendiri.
  final void Function(int surahId, int ayahNumber)? onAyahTap;

  /// Ketuk dua kali nomor ayat = tandai/lepas favorit.
  final void Function(int surahId, int ayahNumber)? onAyahFavoriteToggle;

  /// `verseKey` ayat yang sedang diputar (murottal), untuk highlight kata.
  final String? activeVerseKey;

  /// Posisi kata aktif (1..n) di dalam ayat yang sedang diputar.
  final int? activeWordPosition;

  /// Durasi audio kata aktif, dipakai menyetel kecepatan sapuan flowing word.
  final Duration? activeWordDuration;

  /// Apakah audio murottal sedang diputar.
  final bool isAudioPlaying;

  /// Berhenti memutar audio (dipanggil dari nomor ayat yang sedang aktif).
  final VoidCallback? onStopAudio;

  /// Sinyal pulse badge nomor ayat; badge dengan `verseKey` yang cocok akan
  /// memainkan animasi mengecil-membesar.
  final ValueNotifier<String?>? pulseVerseKey;

  /// Status favorit/bookmark per surah. Halaman mushaf bisa memuat lebih dari
  /// satu surah, jadi tiap badge mencari set milik surahnya sendiri.
  final Map<int, Set<int>> favoriteAyahsBySurah;
  final Map<int, Set<int>> bookmarkedAyahsBySurah;

  const MushafJustifiedLineRow({
    super.key,
    required this.line,
    this.targetEndPosition,
    this.onAyahTap,
    this.onAyahFavoriteToggle,
    this.activeVerseKey,
    this.activeWordPosition,
    this.activeWordDuration,
    this.isAudioPlaying = false,
    this.onStopAudio,
    this.pulseVerseKey,
    this.favoriteAyahsBySurah = const {},
    this.bookmarkedAyahsBySurah = const {},
  });

  @override
  State<MushafJustifiedLineRow> createState() => _MushafJustifiedLineRowState();
}

class _MushafJustifiedLineRowState extends State<MushafJustifiedLineRow> {
  MushafLine? _layoutLine;
  TextStyle? _style;
  List<_MushafWordSpec> _specs = const [];
  double _wordsTotalWidth = 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _computeLayout();
  }

  @override
  void didUpdateWidget(covariant MushafJustifiedLineRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.line != widget.line) {
      _layoutLine = null;
      _computeLayout();
    }
  }

  /// Menghitung ulang lebar tiap kata hanya saat [MushafJustifiedLineRow.line]
  /// berganti, bukan setiap perubahan posisi audio. TextPainter per kata adalah
  /// bagian termahal dari render baris, jadi di-cache lintas tick highlight.
  void _computeLayout() {
    if (_layoutLine == widget.line) return;

    final colors = context.colors;
    final style = TextStyle(
      fontSize: 21.0,
      fontFamily: 'Scheherazade New',
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
      height: 1.0,
      color: colors.ink,
    );

    final specs = <_MushafWordSpec>[];
    double totalWidth = 0.0;
    for (final word in widget.line.words) {
      if (word.isAyahEnd) {
        specs.add(_MushafWordSpec(word, '', true));
        totalWidth += 29.0;
        continue;
      }
      final cleanText = word.text.replaceAllMapped(
        RegExp(r'\s+([\u06D6-\u06ED])'),
        (m) => m.group(1)!,
      );
      final tp = TextPainter(
        text: TextSpan(text: cleanText, style: style),
        textDirection: TextDirection.rtl,
      )..layout();
      specs.add(_MushafWordSpec(word, cleanText, false));
      totalWidth += tp.width;
    }

    _layoutLine = widget.line;
    _style = style;
    _specs = specs;
    _wordsTotalWidth = totalWidth;
  }

  /// Satu tap dalam ayat membuka lembar ayat, memberi haptic, dan memicu badge
  /// nomor ayat untuk mengecil-membesar. Kata setelah target hari ini
  /// (`targetEndPosition`) dikecualikan karena tampil ter-blur.
  void _handleAyahTap(int surahId, int ayahNumber, String verseKey) {
    final onAyahTap = widget.onAyahTap;
    if (onAyahTap == null) return;

    HapticFeedback.selectionClick();

    final pulse = widget.pulseVerseKey;
    if (pulse != null) {
      pulse.value = null;
      pulse.value = verseKey;
    }

    onAyahTap(surahId, ayahNumber);
  }

  @override
  Widget build(BuildContext context) {
    _computeLayout();
    if (_specs.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;
    final style = _style!;
    final activeKey = widget.activeVerseKey;
    final activePos = widget.activeWordPosition;

    final wordWidgets = <Widget>[];
    for (final spec in _specs) {
      final word = spec.word;
      final isActivePlaying =
          spec.isAyahEnd &&
          widget.isAudioPlaying &&
          activeKey != null &&
          activeKey == word.verseKey;
      Widget wordWidget;

      if (spec.isAyahEnd) {
        final ayahNumber = word.ayahNumber ?? 0;
        final favoriteAyahs =
            widget.favoriteAyahsBySurah[word.surahId] ?? const <int>{};
        final bookmarkedAyahs =
            widget.bookmarkedAyahsBySurah[word.surahId] ?? const <int>{};
        wordWidget = ModernAyahBadge(
          ayahNumber: ayahNumber,
          verseKey: word.verseKey,
          pulseVerseKey: widget.pulseVerseKey,
          isPlaying: isActivePlaying,
          isFavorite: favoriteAyahs.contains(ayahNumber),
          isBookmarked: bookmarkedAyahs.contains(ayahNumber),
          onDoubleTapFavorite: widget.onAyahFavoriteToggle == null
              ? null
              : () => widget.onAyahFavoriteToggle!(word.surahId, ayahNumber),
        );
      } else {
        final isActiveVerse = activeKey != null && activeKey == word.verseKey;
        final wordPos = word.positionInVerse ?? 0;
        final isCurrent =
            isActiveVerse && activePos != null && wordPos == activePos;
        final isPast =
            isActiveVerse && activePos != null && wordPos < activePos;

        if (isCurrent) {
          // Sapuan disetel ke durasi audio kata aktif supaya isi warnanya
          // selesai tepat saat kata berganti (tidak berhenti di tengah).
          wordWidget = QfFlowingWord(
            text: spec.cleanText,
            isCurrent: true,
            isPast: false,
            duration: widget.activeWordDuration,
            baseStyle: style,
            colors: colors,
            trailingSpace: false,
          );
        } else {
          wordWidget = Text(
            spec.cleanText,
            textDirection: TextDirection.rtl,
            style: isPast ? style.copyWith(color: colors.accent) : style,
            maxLines: 1,
            softWrap: false,
          );
        }
      }

      final isAfterTarget = isWordAfterTarget(word, widget.targetEndPosition);

      if (isAfterTarget) {
        wordWidget = Opacity(
          opacity: 0.28,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
            child: wordWidget,
          ),
        );
      }

      if (!isAfterTarget) {
        if (isActivePlaying) {
          wordWidget = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onStopAudio,
            child: wordWidget,
          );
        } else if (widget.onAyahTap != null) {
          final tappedWord = wordWidget;
          final ayahNumber = word.ayahNumber ?? 0;
          wordWidget = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () =>
                _handleAyahTap(word.surahId, ayahNumber, word.verseKey),
            child: tappedWord,
          );
        }
      }

      wordWidgets.add(wordWidget);
    }

    const double minGap = 2.0;
    final int gapCount = math.max(0, _specs.length - 1);
    final double requiredWidth = _wordsTotalWidth + (gapCount * minGap);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;

        if (availableWidth > 0 && requiredWidth > availableWidth) {
          return SizedBox(
            width: availableWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: SizedBox(
                width: requiredWidth,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: wordWidgets,
                  ),
                ),
              ),
            ),
          );
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: wordWidgets,
          ),
        );
      },
    );
  }
}

/// Spesifikasi render satu kata yang lebar teksnya sudah dihitung dan di-cache
/// lintas rebuild highlight audio.
class _MushafWordSpec {
  final MushafWord word;
  final String cleanText;
  final bool isAyahEnd;

  const _MushafWordSpec(this.word, this.cleanText, this.isAyahEnd);
}

/// Lencana penanda akhir ayat bergaya medali geometris Islam modern (Rub el Hizb 8 sudut).
///
/// Lencana bersifat presentasional: tap ditangani baris induk
/// (`_handleAyahTap`). Saat ayat diketuk, badge dengan [verseKey] yang cocok
/// memainkan animasi mengecil lalu membesar kembali.
class ModernAyahBadge extends StatefulWidget {
  final int ayahNumber;

  /// `verseKey` ayat pemilik badge, untuk mencocokkan sinyal pulse.
  final String verseKey;

  /// Sinyal pulse dari baris induk.
  final ValueListenable<String?>? pulseVerseKey;

  /// Ayat ini sedang diputar → tampilkan ikon stop menggantikan nomor ayat.
  final bool isPlaying;

  /// Ayat ini difavoritkan → penanda hati pink.
  final bool isFavorite;

  /// Ayat ini di-bookmark → penanda bookmark aksen.
  final bool isBookmarked;

  /// Ketuk dua kali badge = tandai/lepas favorit.
  final VoidCallback? onDoubleTapFavorite;

  const ModernAyahBadge({
    super.key,
    required this.ayahNumber,
    required this.verseKey,
    this.pulseVerseKey,
    this.isPlaying = false,
    this.isFavorite = false,
    this.isBookmarked = false,
    this.onDoubleTapFavorite,
  });

  @override
  State<ModernAyahBadge> createState() => _ModernAyahBadgeState();
}

class _ModernAyahBadgeState extends State<ModernAyahBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.82,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.82,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 60,
      ),
    ]).animate(_controller);
    widget.pulseVerseKey?.addListener(_handlePulse);
  }

  @override
  void didUpdateWidget(covariant ModernAyahBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulseVerseKey != widget.pulseVerseKey) {
      oldWidget.pulseVerseKey?.removeListener(_handlePulse);
      widget.pulseVerseKey?.addListener(_handlePulse);
    }
  }

  void _handlePulse() {
    if (widget.pulseVerseKey?.value != widget.verseKey) return;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    widget.pulseVerseKey?.removeListener(_handlePulse);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final badge = ScaleTransition(
      scale: _scale,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: CustomPaint(
              size: const Size(25.0, 25.0),
              painter: AyahRosettePainter(
                fillColor: colors.accentFaint,
                borderColor: colors.accent.withValues(alpha: 0.50),
                innerRingColor: colors.accent.withValues(alpha: 0.30),
                dotColor: colors.accentDeep,
              ),
              child: SizedBox(
                width: 25.0,
                height: 25.0,
                child: Center(
                  child: widget.isPlaying
                      ? Icon(
                          Icons.pause_circle,
                          size: 14.0,
                          color: colors.accentDeep,
                        )
                      : Text(
                          mushafArabicDigits(widget.ayahNumber),
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'Scheherazade New',
                            fontFamilyFallback: const [
                              'Noto Naskh Arabic',
                              'serif',
                            ],
                            fontSize: 10.0,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: colors.ink,
                          ),
                        ),
                ),
              ),
            ),
          ),
          // Kedua penanda selalu ada di pohon agar animasi keluar (unfavorite/
          // unbookmark) tetap terlihat; saat tidak aktif ikonnya tidak digambar.
          Positioned(
            top: -3,
            left: 20,
            child: QfAnimatedSavedIcon(
              type: QfSavedIconType.favorite,
              isActive: widget.isFavorite,
              size: 10.0,
              activeColor: const Color(0xFFFB7185),
              inactiveColor: colors.muted,
              hideWhenInactive: true,
            ),
          ),
          Positioned(
            left: 0,
            bottom: -4,
            child: QfAnimatedSavedIcon(
              type: QfSavedIconType.bookmark,
              isActive: widget.isBookmarked,
              size: 10.0,
              activeColor: colors.accent,
              inactiveColor: colors.muted,
              hideWhenInactive: true,
            ),
          ),
        ],
      ),
    );

    if (widget.onDoubleTapFavorite == null) return badge;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () {
        HapticFeedback.mediumImpact();
        widget.onDoubleTapFavorite!();
      },
      child: badge,
    );
  }
}

/// CustomPainter roset 8 sudut geometris Islam (Rub el Hizb) bergaris presisi.
class AyahRosettePainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final Color innerRingColor;
  final Color dotColor;

  const AyahRosettePainter({
    required this.fillColor,
    required this.borderColor,
    required this.innerRingColor,
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rOuter = size.width * 0.48;
    final rInner = size.width * 0.38;

    final starPath = Path();
    for (int i = 0; i < 16; i++) {
      final angle = i * math.pi / 8 - math.pi / 2;
      final radius = (i % 2 == 0) ? rOuter : rInner;
      final x = cx + radius * math.cos(angle);
      final y = cy + radius * math.sin(angle);
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(starPath, fillPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawPath(starPath, borderPaint);

    final innerRingPaint = Paint()
      ..color = innerRingColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    canvas.drawCircle(Offset(cx, cy), size.width * 0.28, innerRingPaint);

    final dotPaint = Paint()
      ..color = dotColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    final dotDist = size.width * 0.33;
    canvas.drawCircle(Offset(cx, cy - dotDist), 0.7, dotPaint);
    canvas.drawCircle(Offset(cx, cy + dotDist), 0.7, dotPaint);
    canvas.drawCircle(Offset(cx - dotDist, cy), 0.7, dotPaint);
    canvas.drawCircle(Offset(cx + dotDist, cy), 0.7, dotPaint);
  }

  @override
  bool shouldRepaint(covariant AyahRosettePainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.innerRingColor != innerRingColor ||
        oldDelegate.dotColor != dotColor;
  }
}
