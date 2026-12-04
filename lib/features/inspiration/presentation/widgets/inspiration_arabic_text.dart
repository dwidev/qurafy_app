import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/reader/qf_flowing_word.dart';
import 'package:qurafy_app/core/widgets/reader/qf_tajweed_text.dart';
import 'package:qurafy_app/features/quran/domain/utils/tajweed_parser.dart';

import '../../domain/entities/inspiration_category.dart';

/// Teks Arab ayat Inspiration memakai jalur render `QfVerseCard` di verse list
/// reader: kata dipecah satu per satu lewat [QfFlowingWord], span tajwid
/// berwarna bila server mengirim markup, dan gaya huruf dari
/// [QurafyTypography.getArabicTextStyle].
class InspirationArabicText extends StatefulWidget {
  final InspirationVerse verse;
  final TextStyle? style;

  /// Diisi hanya untuk potongan ringkas (banner) yang tidak memakai Wrap kata.
  final int? maxLines;

  const InspirationArabicText({
    super.key,
    required this.verse,
    this.style,
    this.maxLines,
  });

  @override
  State<InspirationArabicText> createState() => _InspirationArabicTextState();
}

class _InspirationArabicTextState extends State<InspirationArabicText> {
  List<List<TajweedToken>> _tajweedWords = const [];

  @override
  void initState() {
    super.initState();
    _tajweedWords = _parseTajweedWords();
  }

  @override
  void didUpdateWidget(covariant InspirationArabicText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.verse.textUthmani != widget.verse.textUthmani) {
      _tajweedWords = _parseTajweedWords();
    }
  }

  List<List<TajweedToken>> _parseTajweedWords() {
    final text = widget.verse.textUthmani;
    if (!text.contains('<rule')) return const [];
    try {
      return TajweedParser.wordTokens(text);
    } on TajweedParseException {
      return const [];
    }
  }

  List<InlineSpan> _spans(List<TajweedToken> tokens, TextStyle baseStyle) {
    final colors = context.colors;
    final tajweedColors = context.tajweedColors;
    return [
      for (final token in tokens)
        TextSpan(
          text: token.text,
          style: baseStyle.copyWith(
            color: tajweedColorFor(
              token.rule,
              colors: colors,
              tajweedColors: tajweedColors,
            ),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final baseStyle =
        widget.style ?? QurafyTypography.getArabicTextStyle(color: colors.ink);
    final text = widget.verse.displayText;

    // Potongan pendek (banner) tetap satu paragraf: Wrap per kata tidak punya
    // ellipsis sehingga bisa meluber.
    if (widget.maxLines != null) {
      if (_tajweedWords.isEmpty) {
        return Text(
          text,
          maxLines: widget.maxLines,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          style: baseStyle,
        );
      }
      return QfTajweedText(
        tajweedText: widget.verse.textUthmani,
        fallbackText: text,
        baseStyle: baseStyle,
        colors: colors,
        tajweedColors: context.tajweedColors,
      );
    }

    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return const SizedBox.shrink();

    // Span tajwid hanya dipakai bila jumlah katanya sama dengan teks bersih.
    final useTajweed = _tajweedWords.length == words.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Wrap(
        alignment: WrapAlignment.start,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < words.length; i++)
            QfFlowingWord(
              text: words[i],
              spans: useTajweed ? _spans(_tajweedWords[i], baseStyle) : null,
              isCurrent: false,
              isPast: false,
              baseStyle: baseStyle,
              colors: colors,
            ),
        ],
      ),
    );
  }
}
