import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/reader/qf_tajweed_text.dart';

import '../../domain/entities/inspiration_category.dart';

/// Teks Arab ayat dengan jalur render yang sama seperti verse list reader:
/// bila server mengirim markup tajwid (`<rule class=…>`), teks diwarnai lewat
/// [QfTajweedText]; selain itu teks bersih ditampilkan biasa.
class InspirationArabicText extends StatelessWidget {
  final InspirationVerse verse;
  final TextStyle? style;
  final int? maxLines;
  final TextAlign textAlign;

  const InspirationArabicText({
    super.key,
    required this.verse,
    this.style,
    this.maxLines,
    this.textAlign = TextAlign.right,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final baseStyle =
        style ??
        context.typography.arabic.copyWith(color: colors.ink, height: 1.9);

    if (verse.textUthmani.contains('<rule')) {
      return QfTajweedText(
        tajweedText: verse.textUthmani,
        fallbackText: verse.displayText,
        baseStyle: baseStyle,
        colors: colors,
        tajweedColors: context.tajweedColors,
      );
    }

    return Text(
      verse.displayText,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: textAlign,
      textDirection: TextDirection.rtl,
      style: baseStyle,
    );
  }
}
