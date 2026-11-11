import 'package:flutter/material.dart';

/// Apakah [text] akan terpotong bila dibatasi [maxLines] baris pada lebar
/// [maxWidth].
///
/// Dipakai widget yang perlu memutuskan sendiri kapan tombol "Selengkapnya"
/// layak tampil — tanpa itu, tombol muncul pada teks yang sebenarnya muat.
bool textExceedsLines(
  String text,
  TextStyle style,
  double maxWidth, {
  required int maxLines,
  TextDirection direction = TextDirection.ltr,
}) {
  if (text.isEmpty || maxWidth <= 0) return false;

  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: maxLines,
    textDirection: direction,
  )..layout(maxWidth: maxWidth);

  return painter.didExceedMaxLines;
}
