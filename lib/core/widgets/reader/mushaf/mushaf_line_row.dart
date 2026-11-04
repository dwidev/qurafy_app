import 'package:flutter/material.dart';

import 'dart:math' as math;
import 'dart:ui';

import '../../../extensions/context_extension.dart';

import '../../../../features/quran/domain/entities/mushaf_page.dart';
import '../../../../features/quran/domain/entities/position.dart';

import 'mushaf_ornaments.dart';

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
class MushafJustifiedLineRow extends StatelessWidget {
  final MushafLine line;
  final Position? targetEndPosition;

  const MushafJustifiedLineRow({
    super.key,
    required this.line,
    this.targetEndPosition,
  });

  @override
  Widget build(BuildContext context) {
    if (line.words.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;

    final arabicStyle = TextStyle(
      fontSize: 21.0,
      fontFamily: 'Scheherazade New',
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
      height: 1.0,
      color: colors.ink,
    );

    final wordWidgets = <Widget>[];
    double wordsTotalWidth = 0.0;

    for (final word in line.words) {
      final isBlurred = isWordAfterTarget(word, targetEndPosition);
      Widget wordWidget;

      if (word.isAyahEnd) {
        wordWidget = ModernAyahBadge(ayahNumber: word.ayahNumber ?? 0);
        wordsTotalWidth += 29.0;
      } else {
        final cleanText = word.text.replaceAllMapped(
          RegExp(r'\s+([\u06D6-\u06ED])'),
          (m) => m.group(1)!,
        );
        wordWidget = Text(
          cleanText,
          textDirection: TextDirection.rtl,
          style: arabicStyle,
          maxLines: 1,
          softWrap: false,
        );
        final tp = TextPainter(
          text: TextSpan(text: cleanText, style: arabicStyle),
          textDirection: TextDirection.rtl,
        )..layout();
        wordsTotalWidth += tp.width;
      }

      if (isBlurred) {
        wordWidget = Opacity(
          opacity: 0.28,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
            child: wordWidget,
          ),
        );
      }

      wordWidgets.add(wordWidget);
    }

    const double minGap = 2.0;
    final int gapCount = math.max(0, line.words.length - 1);
    final double requiredWidth = wordsTotalWidth + (gapCount * minGap);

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

/// Lencana penanda akhir ayat bergaya medali geometris Islam modern (Rub el Hizb 8 sudut).
class ModernAyahBadge extends StatelessWidget {
  final int ayahNumber;

  const ModernAyahBadge({super.key, required this.ayahNumber});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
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
            child: Text(
              mushafArabicDigits(ayahNumber),
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Scheherazade New',
                fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: colors.ink,
              ),
            ),
          ),
        ),
      ),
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
