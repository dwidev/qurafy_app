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

  /// Merapikan token supaya harakat ikut huruf dasarnya dan huruf dasar ikut
  /// tanda madd-nya, sehingga tiap huruf (termasuk harakat) satu warna utuh.
  static List<TajweedToken> _normalizeTokens(List<TajweedToken> tokens) {
    final list = List<TajweedToken>.of(tokens);
    // Satukan harakat pembuka token berikutnya ke token ini (harakat milik
    // huruf dasar yang mendahuluinya, mis. fatha setelah tag ghunnah `نّ`).
    // Token yang isinya cuma tanda (madd) dilewati — diurus _attachCarriers.
    for (var i = 0; i < list.length - 1; i++) {
      if (_marksOnly.hasMatch(list[i].text)) continue;
      final lead = _leadingMarks(list[i + 1].text);
      if (lead.isEmpty) continue;
      list[i] = TajweedToken(list[i].text + lead, list[i].rule);
      list[i + 1] = TajweedToken(
        list[i + 1].text.substring(lead.length),
        list[i + 1].rule,
      );
    }
    final attached = _attachCarriers(list);
    return [
      for (final t in attached)
        if (t.text.isNotEmpty) t,
    ];
  }

  /// Awalan [text] yang berupa harakat (tanda kombinasi, bukan huruf dasar).
  /// Mengembalikan kosong bila seluruh [text] hanyalah tanda, supaya tanda
  /// milik token madd tidak dicuri ke token sebelumnya.
  static String _leadingMarks(String text) {
    var i = 0;
    while (i < text.length && _isMark(text.codeUnitAt(i))) {
      i++;
    }
    if (i == text.length) return '';
    return text.substring(0, i);
  }

  /// Menempelkan huruf dasar ke token berwarna yang isinya cuma tanda.
  ///
  /// Markup madd sering hanya menandai tanda (mis. `ـٰ`), sehingga huruf
  /// dasarnya tetap tinta biasa dan warnanya terlihat "tidak penuh". Di sini
  /// huruf dasar di ujung token sebelumnya diserap ke token madd agar satu
  /// huruf diwarnai utuh.
  static List<TajweedToken> _attachCarriers(List<TajweedToken> tokens) {
    final out = <TajweedToken>[];
    for (final token in tokens) {
      final canAbsorb =
          token.rule != null &&
          _marksOnly.hasMatch(token.text) &&
          out.isNotEmpty &&
          out.last.rule == null;
      if (!canAbsorb) {
        out.add(token);
        continue;
      }
      final previous = out.removeLast();
      final split = _splitLastCluster(previous.text);
      if (split == null) {
        out.add(previous);
        out.add(token);
        continue;
      }
      if (split.prefix.isNotEmpty) {
        out.add(TajweedToken(split.prefix, null));
      }
      out.add(TajweedToken(split.base + token.text, token.rule));
    }
    return out;
  }

  /// Memisah klaster terakhir [text] jadi (prefix, base) untuk diserap.
  /// Mengembalikan `null` bila klaster terakhir bukan huruf dasar (mis. spasi).
  static ({String prefix, String base})? _splitLastCluster(String text) {
    if (text.isEmpty) return null;
    var i = text.length;
    while (i > 0 && _isMark(text.codeUnitAt(i - 1))) {
      i--;
    }
    if (i == 0) return null;
    final base = text.codeUnitAt(i - 1);
    if (base == 0x20 || base == 0x09 || base == 0x0A) return null;
    return (prefix: text.substring(0, i - 1), base: text.substring(i - 1));
  }

  static bool _isMark(int code) {
    return (code >= 0x0610 && code <= 0x061A) ||
        (code >= 0x064B && code <= 0x065F) ||
        code == 0x0670 ||
        (code >= 0x06D6 && code <= 0x06ED) ||
        (code >= 0x08D3 && code <= 0x08FF);
  }

  /// Tanda Arab + tatweel, tanpa huruf dasar.
  static final RegExp _marksOnly = RegExp(
    r'^[\u0610-\u061A\u0640\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF]+$',
  );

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
