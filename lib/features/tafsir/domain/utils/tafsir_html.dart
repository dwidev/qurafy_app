/// Blok teks tafsir hasil perapian HTML sederhana.
///
/// Sumber QF mengirim HTML (`<h2>`, `<p>`, `<b>`, `<li>`), tiga sumber Indonesia
/// mengirim teks biasa. Parser ini hanya mengenal tag yang benar-benar dipakai
/// tafsir: blok paragraf/heading/daftar/kutipan dan tebal/miring inline. Tag
/// lain dibuang, atribut diabaikan — cukup untuk menampilkan isi dengan rapi
/// tanpa menambah dependency HTML penuh.
library;

enum TafsirBlockKind { paragraph, heading, listItem, quote }

/// Satu potongan teks dengan gaya inline.
class TafsirSpan {
  final String text;
  final bool isBold;
  final bool isItalic;

  const TafsirSpan({
    required this.text,
    this.isBold = false,
    this.isItalic = false,
  });

  @override
  bool operator ==(Object other) =>
      other is TafsirSpan &&
      other.text == text &&
      other.isBold == isBold &&
      other.isItalic == isItalic;

  @override
  int get hashCode => Object.hash(text, isBold, isItalic);

  @override
  String toString() => 'TafsirSpan("$text", bold: $isBold, italic: $isItalic)';
}

class TafsirBlock {
  final TafsirBlockKind kind;

  /// `1`–`6` untuk heading; `0` untuk blok lain.
  final int headingLevel;

  final List<TafsirSpan> spans;

  const TafsirBlock({
    required this.kind,
    required this.spans,
    this.headingLevel = 0,
  });

  @override
  bool operator ==(Object other) =>
      other is TafsirBlock &&
      other.kind == kind &&
      other.headingLevel == headingLevel &&
      _sameSpans(other.spans, spans);

  @override
  int get hashCode => Object.hash(kind, headingLevel, Object.hashAll(spans));

  @override
  String toString() => 'TafsirBlock($kind, $spans)';
}

bool _sameSpans(List<TafsirSpan> a, List<TafsirSpan> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

final RegExp _blockTag = RegExp(
  r'<\s*(/?)\s*(p|div|h[1-6]|li|ul|ol|blockquote)\b[^>]*>',
  caseSensitive: false,
);

final RegExp _brTag = RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false);

final RegExp _inlineTag = RegExp(
  r'<\s*(/?)\s*(b|strong|i|em)\b[^>]*>',
  caseSensitive: false,
);

final RegExp _anyTag = RegExp('<[^>]+>');

/// Merapikan [html] menjadi daftar blok siap dirender.
List<TafsirBlock> parseTafsirHtml(String html) {
  if (html.trim().isEmpty) return const [];

  final blocks = <TafsirBlock>[];
  var kind = TafsirBlockKind.paragraph;
  var headingLevel = 0;
  var buffer = StringBuffer();
  var cursor = 0;

  void flush() {
    final spans = _trimSpans(_parseInline(buffer.toString()));
    if (spans.isNotEmpty) {
      blocks.add(
        TafsirBlock(kind: kind, spans: spans, headingLevel: headingLevel),
      );
    }
    buffer = StringBuffer();
  }

  for (final match in _blockTag.allMatches(html)) {
    buffer.write(html.substring(cursor, match.start));
    cursor = match.end;

    final name = match.group(2)!.toLowerCase();
    final isClosing = match.group(1) == '/';

    if (isClosing) {
      if (name == 'li' ||
          name == 'blockquote' ||
          name == 'p' ||
          name == 'div' ||
          name.startsWith('h')) {
        flush();
        kind = TafsirBlockKind.paragraph;
        headingLevel = 0;
      }
      continue;
    }

    if (name == 'ul' || name == 'ol') continue;

    flush();
    if (name == 'li') {
      kind = TafsirBlockKind.listItem;
    } else if (name == 'blockquote') {
      kind = TafsirBlockKind.quote;
    } else if (name.startsWith('h')) {
      kind = TafsirBlockKind.heading;
      headingLevel = int.tryParse(name.substring(1)) ?? 2;
    } else {
      kind = TafsirBlockKind.paragraph;
    }
  }

  buffer.write(html.substring(cursor));
  flush();

  return blocks;
}

List<TafsirSpan> _parseInline(String raw) {
  final withBreaks = raw.replaceAll(_brTag, '\n');
  final spans = <TafsirSpan>[];

  var bold = false;
  var italic = false;
  var cursor = 0;

  void addText(String text) {
    final normalized = _normalizeText(_decodeEntities(text));
    if (normalized.isEmpty) return;

    final last = spans.isEmpty ? null : spans.last;
    if (last != null && last.isBold == bold && last.isItalic == italic) {
      spans[spans.length - 1] = TafsirSpan(
        text: '${last.text}$normalized',
        isBold: bold,
        isItalic: italic,
      );
    } else {
      spans.add(TafsirSpan(text: normalized, isBold: bold, isItalic: italic));
    }
  }

  for (final match in _inlineTag.allMatches(withBreaks)) {
    addText(withBreaks.substring(cursor, match.start));
    cursor = match.end;

    final name = match.group(2)!.toLowerCase();
    final isClosing = match.group(1) == '/';
    final isBoldTag = name == 'b' || name == 'strong';

    if (isBoldTag) {
      bold = !isClosing;
    } else {
      italic = !isClosing;
    }
  }

  addText(withBreaks.substring(cursor));

  return spans;
}

String _normalizeText(String text) {
  return text
      .replaceAll(_anyTag, '')
      .replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n')
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n');
}

/// Memangkas spasi di ujung blok tanpa membuang spasi pemisah antar-span
/// inline (mis. "dengan " + tebal "nama Allah").
List<TafsirSpan> _trimSpans(List<TafsirSpan> spans) {
  if (spans.isEmpty) return spans;

  final result = List<TafsirSpan>.from(spans);
  result[0] = TafsirSpan(
    text: result[0].text.trimLeft(),
    isBold: result[0].isBold,
    isItalic: result[0].isItalic,
  );
  final lastIndex = result.length - 1;
  result[lastIndex] = TafsirSpan(
    text: result[lastIndex].text.trimRight(),
    isBold: result[lastIndex].isBold,
    isItalic: result[lastIndex].isItalic,
  );

  return result.where((span) => span.text.isNotEmpty).toList();
}

String _decodeEntities(String text) {
  var result = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&#39;', "'")
      .replaceAll('&mdash;', '—')
      .replaceAll('&ndash;', '–')
      .replaceAll('&hellip;', '…');

  result = result.replaceAllMapped(RegExp(r'&#(\d+);'), (match) {
    final code = int.tryParse(match.group(1)!);
    return code == null ? match.group(0)! : String.fromCharCode(code);
  });

  return result.replaceAllMapped(RegExp(r'&#[xX]([0-9a-fA-F]+);'), (match) {
    final code = int.tryParse(match.group(1)!, radix: 16);
    return code == null ? match.group(0)! : String.fromCharCode(code);
  });
}
