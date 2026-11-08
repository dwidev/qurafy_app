import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/features/quran/domain/utils/tajweed_parser.dart';

/// Teks Al-Qur'an dengan pewarnaan aturan tajwid dari `textUthmaniTajweed`.
///
/// Span dirender sekali per kombinasi teks/gaya/warna, lalu dipakai ulang di
/// rebuild berikutnya (mis. tick posisi audio). Bila markup kosong atau rusak,
/// widget jatuh ke [fallbackText] tanpa menampilkan tag mentah.
class QfTajweedText extends StatefulWidget {
  final String tajweedText;
  final String fallbackText;
  final TextStyle baseStyle;
  final QurafyColors colors;
  final TajweedColors tajweedColors;
  final bool enabled;

  const QfTajweedText({
    super.key,
    required this.tajweedText,
    required this.fallbackText,
    required this.baseStyle,
    required this.colors,
    required this.tajweedColors,
    this.enabled = true,
  });

  @override
  State<QfTajweedText> createState() => _QfTajweedTextState();
}

class _QfTajweedTextState extends State<QfTajweedText> {
  List<InlineSpan> _spans = const [];

  @override
  void initState() {
    super.initState();
    _rebuildSpans();
  }

  @override
  void didUpdateWidget(covariant QfTajweedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.enabled != widget.enabled ||
        oldWidget.tajweedText != widget.tajweedText ||
        oldWidget.baseStyle != widget.baseStyle ||
        oldWidget.colors != widget.colors ||
        oldWidget.tajweedColors != widget.tajweedColors;
    if (changed) _rebuildSpans();
  }

  /// Mem-parse markup dan membangun span berwarna; markup rusak → span kosong
  /// sehingga [build] memakai teks fallback.
  void _rebuildSpans() {
    if (!widget.enabled || widget.tajweedText.isEmpty) {
      _spans = const [];
      return;
    }
    try {
      final tokens = TajweedParser.normalize(
        TajweedParser.parse(widget.tajweedText),
      );
      _spans = [
        for (final token in tokens)
          TextSpan(
            text: token.text,
            style: widget.baseStyle.copyWith(
              color: tajweedColorFor(
                token.rule,
                colors: widget.colors,
                tajweedColors: widget.tajweedColors,
              ),
            ),
          ),
      ];
    } on TajweedParseException {
      _spans = const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_spans.isEmpty) {
      return Text(
        widget.fallbackText,
        style: widget.baseStyle.copyWith(color: widget.colors.ink),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
      );
    }

    return Text.rich(
      TextSpan(children: _spans),
      style: widget.baseStyle,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
    );
  }
}

/// Warna tinta untuk satu aturan tajwid; `null` berarti teks biasa.
Color tajweedColorFor(
  TajweedRule? rule, {
  required QurafyColors colors,
  required TajweedColors tajweedColors,
}) {
  switch (rule) {
    case TajweedRule.silent:
      return tajweedColors.silent;
    case TajweedRule.idghamBilaghunnah:
      return tajweedColors.red;
    case TajweedRule.idghamBighunnah:
      return tajweedColors.pink;
    case TajweedRule.ghunnah:
      return tajweedColors.pink;
    case TajweedRule.maddLazim:
      return tajweedColors.pink;
    case TajweedRule.iqlab:
      return tajweedColors.blue;
    case TajweedRule.maddWajib:
      return tajweedColors.blue;
    case TajweedRule.ikhfa:
      return tajweedColors.green;
    case TajweedRule.madd:
      return tajweedColors.green;
    case TajweedRule.qalqalah:
      return tajweedColors.purple;
    case null:
      return colors.ink;
  }
}
