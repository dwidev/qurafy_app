import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../../../data/quran_data.dart';
import '../../../extensions/context_extension.dart';

import '../../../../features/quran/domain/entities/mushaf_page.dart';

/// Banner dekoratif informasi surah untuk baris pemisah antarsurah pada mushaf.
class MushafSurahHeaderLine extends StatelessWidget {
  final int surahId;
  final MushafPage pageData;

  const MushafSurahHeaderLine({
    super.key,
    required this.surahId,
    required this.pageData,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final surahOnPage = pageData.surahsOnPage
        .where((s) => s.id == surahId)
        .firstOrNull;

    final surahMeta = quranSurahs.where((s) => s.number == surahId).firstOrNull;

    final arabicName = surahOnPage?.nameArabic ?? surahMeta?.arabicName ?? '';
    final totalVerses = surahMeta?.totalVerses ?? 0;
    final revelation = surahMeta?.revelation ?? '';

    return Container(
      width: double.infinity,
      color: colors.accentSoft,
      child: CustomPaint(
        painter: SurahBandPainter(color: colors.accent.withValues(alpha: 0.30)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                context.l10n.coreVerseCountLabel(totalVerses),
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: colors.muted,
                ),
              ),
              const SizedBox(width: 8.0),
              MushafStarMark(
                size: 7.0,
                color: colors.accent.withValues(alpha: 0.45),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'سُورَةُ $arabicName',
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: 'Scheherazade New',
                      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: colors.ink,
                    ),
                  ),
                ),
              ),
              MushafStarMark(
                size: 7.0,
                color: colors.accent.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 8.0),
              Text(
                revelation,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bingkai sulur geometris islami pada tepi atas dan bawah pita judul surah.
class SurahBandPainter extends CustomPainter {
  final Color color;

  const SurahBandPainter({required this.color});

  static const double _stripHeight = 4.0;
  static const double _cellWidth = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    final dot = Paint()..color = color;

    _paintLozenges(canvas, size: size, y: 3.0, stroke: stroke, dot: dot);
    _paintLozenges(
      canvas,
      size: size,
      y: size.height - _stripHeight - 3.0,
      stroke: stroke,
      dot: dot,
    );
  }

  void _paintLozenges(
    Canvas canvas, {
    required Size size,
    required double y,
    required Paint stroke,
    required Paint dot,
  }) {
    final double mid = y + _stripHeight / 2;

    for (double x = 0; x < size.width; x += _cellWidth) {
      final path = Path()
        ..moveTo(x, mid)
        ..lineTo(x + _cellWidth / 2, y)
        ..lineTo(x + _cellWidth, mid)
        ..lineTo(x + _cellWidth / 2, y + _stripHeight)
        ..close();
      canvas.drawPath(path, stroke);
      canvas.drawCircle(Offset(x + _cellWidth / 2, mid), 0.6, dot);
    }
  }

  @override
  bool shouldRepaint(covariant SurahBandPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Bintang delapan sudut (Khatim) sebagai pemisah ornamen islami.
class MushafStarMark extends StatelessWidget {
  final double size;
  final Color color;

  const MushafStarMark({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: EightPointStarPainter(color: color),
    );
  }
}

/// Pelukis bintang geometris delapan sudut bergaris tipis.
class EightPointStarPainter extends CustomPainter {
  final Color color;

  const EightPointStarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2;
    final inner = outer * 0.42;

    final path = Path();
    for (int i = 0; i < 16; i++) {
      final angle = i * math.pi / 8 - math.pi / 2;
      final radius = i.isEven ? outer : inner;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.drawCircle(center, inner * 0.34, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant EightPointStarPainter oldDelegate) =>
      oldDelegate.color != color;
}
