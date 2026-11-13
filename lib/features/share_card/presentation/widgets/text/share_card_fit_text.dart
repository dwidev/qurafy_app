import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../share_card_scope.dart';

/// Teks isi kartu — dipakai untuk menentukan flag tampil/sembunyi.
enum ShareCardTextKind { arabic, translation }

/// Teks yang mengecil sampai seluruh isinya muat.
///
/// Ayat dan terjemahan panjang tidak dipotong elipsis: ukuran font diturunkan
/// lewat pencarian biner sampai paragraf muat di lebar dan tinggi yang
/// tersedia, jadi teks tetap mengalir selebar kartu (bukan menyusut jadi balok
/// kecil). Paragraf dirender lewat [RichText] dengan `style` yang sama persis
/// dengan yang diukur — [Text] mencampur `DefaultTextStyle` induk dan itu bisa
/// membuat tinggi asli sedikit berbeda dari hasil ukur.
class ShareCardFitText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final ShareCardTextKind kind;

  /// Porsi tinggi kanvas yang dipakai bila tinggi induk tak terbatas (mis. teks
  /// langsung di dalam `Column` tanpa `Flexible`).
  final double heightFraction;
  final TextDirection? textDirection;

  const ShareCardFitText({
    super.key,
    required this.text,
    required this.style,
    required this.kind,
    required this.heightFraction,
    this.textDirection,
  });

  @override
  Widget build(BuildContext context) {
    final visible = switch (kind) {
      ShareCardTextKind.arabic => ShareCardCanvasScope.showsArabic(context),
      ShareCardTextKind.translation => ShareCardCanvasScope.showsTranslation(
        context,
      ),
    };
    if (!visible) return const SizedBox.shrink();

    final canvasHeight = ShareCardCanvasScope.heightOf(context) ?? 425.0;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = textDirection ?? TextDirection.ltr;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth =
            constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 300.0;
        final available = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : canvasHeight * heightFraction;
        // Dua piksel cadangan: baris terakhir tidak boleh menempel di tepi klip.
        final budget = math.max(available - 2.0, 1.0);
        final overrideColor = ShareCardCanvasScope.maybeOf(context)
            ?.contentColor;
        final resolvedStyle = overrideColor == null
            ? style
            : style.copyWith(color: overrideColor);
        final baseSize =
            (resolvedStyle.fontSize ?? 14.0) *
            ShareCardCanvasScope.fontScaleOf(context);

        double heightAt(double size) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: style.copyWith(fontSize: size),
            ),
            textDirection: direction,
            textAlign: TextAlign.center,
            textScaler: scaler,
          )..layout(maxWidth: maxWidth);
          final height = painter.height;
          painter.dispose();
          return height;
        }

        var fitted = baseSize;
        if (heightAt(baseSize) > budget) {
          var low = 3.0;
          var high = baseSize;
          for (var i = 0; i < 18; i++) {
            final mid = (low + high) / 2;
            if (heightAt(mid) <= budget) {
              low = mid;
            } else {
              high = mid;
            }
          }
          fitted = low;
        }

        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(
            width: maxWidth,
            child: RichText(
              textScaler: scaler,
              textAlign: TextAlign.center,
              textDirection: direction,
              text: TextSpan(
                text: text,
                style: resolvedStyle.copyWith(fontSize: fitted),
              ),
            ),
          ),
        );
      },
    );
  }
}
