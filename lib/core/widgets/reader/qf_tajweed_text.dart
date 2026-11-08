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
      final tokens = _normalizeTokens(TajweedParser.parse(widget.tajweedText));
      _spans = [
        for (final token in tokens)
          TextSpan(
            text: token.text,
            style: widget.baseStyle.copyWith(color: _colorFor(token.rule)),
          ),
      ];
    } on TajweedParseException {
      _spans = const [];
    }
  }

  /// Merapikan token menjadi satu span per grapheme (huruf dasar + seluruh
  /// tanda yang menempel), supaya tidak ada harakat/maddah/dammah yang berada
  /// di span berbeda dari hurufnya — penyebab tanda terlihat "kepotong".
  ///
  /// Warna tiap grapheme: tanda madd (alif kecil, maddah, tatweel, wau/ya
  /// kecil) yang berwarna menang; bila tidak ada, pakai warna huruf dasarnya.
  /// Ini membuat harakat biasa (dammah/fatha/kasra) ikut warna huruf dasarnya,
  /// sedangkan tanda madd mewarnai huruf pembawanya juga.
  static List<TajweedToken> _normalizeTokens(List<TajweedToken> tokens) {
    final runes = <int>[];
    final rules = <TajweedRule?>[];
    for (final token in tokens) {
      for (final rune in token.text.runes) {
        runes.add(rune);
        rules.add(token.rule);
      }
    }

    final out = <TajweedToken>[];
    void emit(String text, TajweedRule? rule) {
      if (text.isEmpty) return;
      if (out.isNotEmpty && out.last.rule == rule) {
        out[out.length - 1] = TajweedToken(out.last.text + text, rule);
      } else {
        out.add(TajweedToken(text, rule));
      }
    }

    var i = 0;
    while (i < runes.length) {
      final start = i;
      var end = i + 1;
      while (end < runes.length && _attaches(runes[end])) {
        end++;
      }
      TajweedRule? baseRule;
      if (!_attaches(runes[start])) baseRule = rules[start];
      TajweedRule? maddRule;
      for (var k = start; k < end; k++) {
        if (_isMaddSignificant(runes[k]) && rules[k] != null) {
          maddRule ??= rules[k];
        }
      }
      emit(
        String.fromCharCodes(runes.sublist(start, end)),
        maddRule ?? baseRule,
      );
      i = end;
    }
    return out;
  }

  /// Karakter yang menempel ke huruf dasar sebelumnya (tanda kombinasi atau
  /// tatweel penyambung).
  static bool _attaches(int code) => _isMark(code) || code == 0x0640;

  /// Tanda penanda bacaan panjang (madd).
  static bool _isMaddSignificant(int code) {
    return code == 0x0670 || // alif kecil / superscript alef
        code == 0x0653 || // maddah di atas
        code == 0x0640 || // tatweel (pemanjangan)
        code == 0x06E5 || // wau kecil
        code == 0x06E6; // ya kecil
  }

  static bool _isMark(int code) {
    return (code >= 0x0610 && code <= 0x061A) ||
        (code >= 0x064B && code <= 0x065F) ||
        code == 0x0670 ||
        (code >= 0x06D6 && code <= 0x06ED) ||
        (code >= 0x08D3 && code <= 0x08FF);
  }

  Color _colorFor(TajweedRule? rule) {
    switch (rule) {
      case TajweedRule.silent:
        return widget.tajweedColors.silent;
      case TajweedRule.idghamBilaghunnah:
        return widget.tajweedColors.red;
      case TajweedRule.idghamBighunnah:
        return widget.tajweedColors.pink;
      case TajweedRule.ghunnah:
        return widget.tajweedColors.pink;
      case TajweedRule.maddLazim:
        return widget.tajweedColors.pink;
      case TajweedRule.iqlab:
        return widget.tajweedColors.blue;
      case TajweedRule.maddWajib:
        return widget.tajweedColors.blue;
      case TajweedRule.ikhfa:
        return widget.tajweedColors.green;
      case TajweedRule.madd:
        return widget.tajweedColors.green;
      case TajweedRule.qalqalah:
        return widget.tajweedColors.purple;
      case null:
        return widget.colors.ink;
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
