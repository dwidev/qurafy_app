import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../../../extensions/context_extension.dart';
import '../../../design_system/spacing.dart';

/// Garis rambut berujung ornamen berlian, dipakai sebagai pengapit pita surah
/// dan kaligrafi Bismillah.
class MushafOrnamentalRule extends StatelessWidget {
  final Color color;
  final bool ornamentAtEnd;

  const MushafOrnamentalRule({
    super.key,
    required this.color,
    required this.ornamentAtEnd,
  });

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(height: 0.8, color: color.withValues(alpha: 0.55)),
    );
    final ornament = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7.0),
      child: MushafOrnamentMark(color: color),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: ornamentAtEnd ? [line, ornament] : [ornament, line],
    );
  }
}

/// Ornamen berlian kecil pemisah pada pita judul surah mushaf.
class MushafOrnamentMark extends StatelessWidget {
  final Color color;

  const MushafOrnamentMark({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6.0),
      child: CustomPaint(
        size: const Size(9.0, 9.0),
        painter: DiamondPainter(color: color),
      ),
    );
  }
}

/// Pelukis belah ketupat berongga dengan titik pusat, dipakai sebagai ornamen pita.
class DiamondPainter extends CustomPainter {
  final Color color;

  const DiamondPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    canvas.drawCircle(center, 1.1, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant DiamondPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Bingkai halaman mushaf yang bersih: dua garis rambut tipis dengan roset
/// bintang delapan sudut di setiap penjuru dan belah ketupat kecil di tengah
/// setiap sisi.
class MushafPageFramePainter extends CustomPainter {
  final Color color;

  const MushafPageFramePainter({required this.color});

  static const double _inset = 1.0;
  static const double _gap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Rect.fromLTWH(
      _inset,
      _inset,
      size.width - _inset * 2,
      size.height - _inset * 2,
    );
    canvas.drawRect(
      outer,
      Paint()
        ..color = color.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    final innerInset = _inset + _gap;
    final inner = Rect.fromLTWH(
      innerInset,
      innerInset,
      size.width - innerInset * 2,
      size.height - innerInset * 2,
    );
    canvas.drawRect(
      inner,
      Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );

    final rosette = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (final Offset corner in <Offset>[
      Offset(innerInset, innerInset),
      Offset(size.width - innerInset, innerInset),
      Offset(innerInset, size.height - innerInset),
      Offset(size.width - innerInset, size.height - innerInset),
    ]) {
      canvas.drawPath(_starPath(corner, 4.6, 2.0), rosette);
    }

    final diamond = Paint()
      ..color = color.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (final Offset mid in <Offset>[
      Offset(size.width / 2, innerInset),
      Offset(size.width / 2, size.height - innerInset),
      Offset(innerInset, size.height / 2),
      Offset(size.width - innerInset, size.height / 2),
    ]) {
      canvas.drawPath(_diamondPath(mid, 2.4), diamond);
    }
  }

  Path _starPath(Offset center, double outerRadius, double innerRadius) {
    final path = Path();
    for (int i = 0; i < 16; i++) {
      final double angle = i * math.pi / 8 - math.pi / 2;
      final double r = i.isEven ? outerRadius : innerRadius;
      final Offset point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  Path _diamondPath(Offset center, double radius) {
    return Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();
  }

  @override
  bool shouldRepaint(covariant MushafPageFramePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Baris kosong berornamen pada halaman pembuka: sulur simetris dengan
/// medali bintang kecil, memberi isi pada ruang kosong tanpa mengganggu ayat.
class MushafBlankOrnament extends StatelessWidget {
  final Color color;
  final bool alternate;

  const MushafBlankOrnament({
    super.key,
    required this.color,
    required this.alternate,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: BlankRowOrnamentPainter(
        color: color.withValues(alpha: 0.22),
        alternate: alternate,
      ),
      child: const SizedBox.expand(),
    );
  }
}

/// Pelukis ornamen baris kosong: sulur ganda simetris dengan medali bintang
/// di tengah, digambar sangat tipis sebagai hiasan latar.
class BlankRowOrnamentPainter extends CustomPainter {
  final Color color;
  final bool alternate;

  const BlankRowOrnamentPainter({required this.color, required this.alternate});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    const double medalRadius = 3.4;
    const double gap = 7.0;
    const double inset = 10.0;

    final double inner = medalRadius + gap;

    for (final int direction in <int>[-1, 1]) {
      final double startX = center.dx + direction * inner;
      final double endX = direction < 0 ? inset : size.width - inset;

      final path = Path()
        ..moveTo(startX, center.dy)
        ..cubicTo(
          startX + direction * 14.0,
          center.dy,
          startX + direction * 22.0,
          center.dy + (alternate ? 4.0 : -4.0),
          startX + direction * 38.0,
          center.dy + (alternate ? 4.0 : -4.0),
        )
        ..cubicTo(
          startX + direction * 54.0,
          center.dy + (alternate ? 4.0 : -4.0),
          startX + direction * 60.0,
          center.dy,
          endX,
          center.dy,
        );
      canvas.drawPath(path, stroke);
    }

    canvas.drawPath(_starPath(center, medalRadius), stroke);
  }

  Path _starPath(Offset center, double radius) {
    final path = Path();
    for (int i = 0; i < 16; i++) {
      final double angle = i * math.pi / 8 - math.pi / 2;
      final double r = i.isEven ? radius : radius * 0.45;
      final Offset point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant BlankRowOrnamentPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alternate != alternate;
}

/// Baris kaligrafi Bismillah pembuka surah mushaf.
class MushafBismillahLine extends StatelessWidget {
  const MushafBismillahLine({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ornamentColor = colors.accent.withValues(alpha: 0.45);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: MushafOrnamentalRule(
              color: ornamentColor,
              ornamentAtEnd: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Scheherazade New',
                fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                fontSize: 20.0,
                height: 1.0,
                color: colors.ink,
              ),
            ),
          ),
          Expanded(
            child: MushafOrnamentalRule(
              color: ornamentColor,
              ornamentAtEnd: false,
            ),
          ),
        ],
      ),
    );
  }
}

/// Nomor halaman mushaf di footer — angka Arab-Indic, rata tengah.
class PageNumberFooter extends StatelessWidget {
  final int pageNumber;

  /// Kredit terjemahan halaman ini. Kosong = baris tidak dirender sama sekali.
  final String translationCredit;

  const PageNumberFooter({
    super.key,
    required this.pageNumber,
    this.translationCredit = '',
  });

  @override
  Widget build(BuildContext context) {
    final credit = translationCredit.trim();

    return Padding(
      padding: const EdgeInsets.only(top: QurafySpacing.space1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            mushafArabicDigits(pageNumber),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontSize: 14.0,
              fontFamily: 'Scheherazade New',
              fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
              color: context.colors.faint,
            ),
          ),
          if (credit.isNotEmpty)
            Text(
              context.l10n.quranTranslationCredit(credit),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.typography.caption.copyWith(
                color: context.colors.faint,
                fontSize: 9.5,
                height: 1.3,
              ),
            ),
        ],
      ),
    );
  }
}

/// Mengubah angka latin menjadi digit Arab-Indic (٠١٢…).
String mushafArabicDigits(int value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value.toString().split('').map((c) => digits[int.parse(c)]).join();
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
