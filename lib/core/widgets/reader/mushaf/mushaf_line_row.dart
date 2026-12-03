import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:math' as math;
import 'dart:ui';

import '../../../design_system/mushaf_theme.dart';
import '../../../extensions/context_extension.dart';

import '../../../../features/quran/domain/entities/mushaf_page.dart';
import '../../../../features/quran/domain/entities/position.dart';
import '../../../../features/quran/domain/utils/tajweed_parser.dart';

import 'mushaf_ornaments.dart';
import '../qf_animated_saved_icon.dart';
import '../qf_bouncy_word_tap.dart';
import '../qf_flowing_word.dart';
import '../qf_tajweed_text.dart';
import '../qf_word_tooltip.dart';

/// Menentukan apakah kata tertentu berada setelah posisi target bacaan hari ini.
bool isWordAfterTarget(MushafWord word, Position? endPosition) {
  if (endPosition == null) return false;
  if (word.pageNumber < endPosition.page) return false;
  if (word.pageNumber > endPosition.page) return true;
  if (word.surahId > endPosition.surah) return true;
  if (word.surahId < endPosition.surah) return false;
  final ayah =
      word.ayahNumber ??
      int.tryParse(word.verseKey.split(':').lastOrNull ?? '');
  if (ayah == null) return false;
  return ayah > endPosition.verse;
}

/// Satu baris mushaf Madinah dengan justified rata kanan-kiri penuh tanpa nomor baris.
///
/// Bila lebar teks baris melebihi batas horizontal kontainer, baris diskalakan
/// proporsional via [FittedBox] agar tidak terjadi overflow tanpa mengubah susunan
/// dan urutan kata antarbaris mushaf.
class MushafJustifiedLineRow extends StatefulWidget {
  final MushafLine line;
  final Position? targetEndPosition;

  /// Dipanggil saat badge nomor ayat diketuk. `surahId` dan `ayahNumber`
  /// diambil dari kata penanda akhir ayat itu sendiri.
  final void Function(int surahId, int ayahNumber)? onAyahTap;

  /// Ketuk dua kali nomor ayat = tandai/lepas favorit.
  final void Function(int surahId, int ayahNumber)? onAyahFavoriteToggle;

  /// `verseKey` ayat awal sesi; badge-nya diberi penanda mulai.
  final String? startVerseKey;

  /// Sorotan mulai baru dijalankan setelah sesi dimulai.
  final bool highlightStartVerse;

  /// Kata pada/sebelum posisi ini tampil memudar seperti nonaktif.
  final Position? sessionStartPosition;

  /// `verseKey` ayat yang sedang diputar (murottal), untuk highlight kata.
  final String? activeVerseKey;

  /// Posisi kata aktif (1..n) di dalam ayat yang sedang diputar.
  final int? activeWordPosition;

  /// Durasi audio kata aktif, dipakai menyetel kecepatan sapuan flowing word.
  final Duration? activeWordDuration;

  /// Progres awal sapuan kata aktif (0..1) agar tidak tertinggal dari audio.
  final double activeWordStartProgress;

  /// Apakah audio murottal sedang diputar.
  final bool isAudioPlaying;

  /// Berhenti memutar audio (dipanggil dari nomor ayat yang sedang aktif).
  final VoidCallback? onStopAudio;

  /// Sinyal pulse badge nomor ayat; badge dengan `verseKey` yang cocok akan
  /// memainkan animasi mengecil-membesar.
  final ValueNotifier<String?>? pulseVerseKey;

  /// Status favorit/bookmark per surah. Halaman mushaf bisa memuat lebih dari
  /// satu surah, jadi tiap badge mencari set milik surahnya sendiri.
  final Map<int, Set<int>> favoriteAyahsBySurah;
  final Map<int, Set<int>> bookmarkedAyahsBySurah;

  /// Skala ukuran teks dan badge terhadap lebar halaman mushaf. `1.0` = lebar
  /// acuan ponsel; halaman yang lebih lebar memakai skala lebih besar agar
  /// baris tetap terisi rapat.
  final double scale;

  /// Warnai teks dengan aturan tajwid dari `textUthmaniTajweed`. Saat aktif,
  /// teks Uthmani itu menggantikan `text` (Imlaei) sepenuhnya.
  final bool showTajweed;

  /// Mode hafalan: sembunyikan teks kata dan ganti dengan titik-titik, tetapi
  /// badge nomor ayat tetap tampil. Tata letak baris tidak berubah karena lebar
  /// tiap kata tetap dihitung dari teks aslinya.
  final bool hideText;

  /// Reveal progresif saat merekam (di atas mode [hideText]): kata dengan
  /// indeks global < [revealWordCount] tampil, kata pada indeks itu tersapu
  /// sesuai [revealFraction], sisanya titik. `null` = semua titik.
  final int? revealWordCount;

  /// Progres sapuan kata aktif (0..1), digerakkan oleh suara — bukan waktu.
  final double revealFraction;

  /// Indeks global kata pertama pada baris ini untuk reveal progresif.
  final int revealStartIndex;

  /// Palet halaman ini; dipakai warna sapuan kata dan tooltip.
  final MushafTheme? mushafTheme;

  const MushafJustifiedLineRow({
    super.key,
    required this.line,
    this.targetEndPosition,
    this.onAyahTap,
    this.onAyahFavoriteToggle,
    this.startVerseKey,
    this.highlightStartVerse = false,
    this.sessionStartPosition,
    this.activeVerseKey,
    this.activeWordPosition,
    this.activeWordDuration,
    this.activeWordStartProgress = 0.0,
    this.isAudioPlaying = false,
    this.onStopAudio,
    this.pulseVerseKey,
    this.favoriteAyahsBySurah = const {},
    this.bookmarkedAyahsBySurah = const {},
    this.scale = 1.0,
    this.showTajweed = false,
    this.hideText = false,
    this.revealWordCount,
    this.revealFraction = 0.0,
    this.revealStartIndex = 0,
    this.mushafTheme,
  });

  @override
  State<MushafJustifiedLineRow> createState() => _MushafJustifiedLineRowState();
}

class _MushafJustifiedLineRowState extends State<MushafJustifiedLineRow>
    with SingleTickerProviderStateMixin {
  MushafLine? _layoutLine;
  double _layoutScale = 1.0;
  bool _layoutShowTajweed = false;
  Color? _layoutInk;
  TextStyle? _style;
  List<_MushafWordSpec> _specs = const [];
  double _wordsTotalWidth = 0.0;

  late final AnimationController _highlightController;
  late final Animation<double> _highlightOpacity;

  @override
  void initState() {
    super.initState();
    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _highlightOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _highlightController,
        curve: const Interval(0.77, 1.0, curve: Curves.easeOut),
      ),
    );
    if (widget.highlightStartVerse) _highlightController.forward();
  }

  @override
  void dispose() {
    _highlightController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _computeLayout();
  }

  @override
  void didUpdateWidget(covariant MushafJustifiedLineRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.line != widget.line ||
        oldWidget.scale != widget.scale ||
        oldWidget.showTajweed != widget.showTajweed) {
      _layoutLine = null;
      _computeLayout();
    }
    if (widget.highlightStartVerse && !oldWidget.highlightStartVerse) {
      _highlightController.forward(from: 0.0);
    }
  }

  /// Menghitung ulang lebar tiap kata hanya saat [MushafJustifiedLineRow.line]
  /// atau [MushafJustifiedLineRow.scale] berganti, bukan setiap perubahan posisi
  /// audio. TextPainter per kata adalah bagian termahal dari render baris, jadi
  /// di-cache lintas tick highlight.
  void _computeLayout() {
    final colors = context.colors;
    if (_layoutLine == widget.line &&
        _layoutScale == widget.scale &&
        _layoutShowTajweed == widget.showTajweed &&
        _layoutInk == colors.ink) {
      return;
    }

    final style = TextStyle(
      fontSize: 21.0 * widget.scale,
      fontFamily: 'Scheherazade New',
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
      height: 1.0,
      color: colors.ink,
    );

    final specs = <_MushafWordSpec>[];
    double totalWidth = 0.0;
    for (final word in widget.line.words) {
      if (word.isAyahEnd) {
        specs.add(_MushafWordSpec(word, '', true, 29.0 * widget.scale));
        totalWidth += 29.0 * widget.scale;
        continue;
      }
      final tokens = _parseTajweed(word);
      if (tokens != null) {
        final cleanText = tokens.map((token) => token.text).join();
        final tp = TextPainter(
          text: TextSpan(
            children: [for (final token in tokens) TextSpan(text: token.text)],
            style: style,
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        specs.add(_MushafWordSpec(word, cleanText, false, tp.width, tokens));
        totalWidth += tp.width;
        continue;
      }
      final cleanText = word.text.replaceAllMapped(
        RegExp(r'\s+([\u06D6-\u06ED])'),
        (m) => m.group(1)!,
      );
      final tp = TextPainter(
        text: TextSpan(text: cleanText, style: style),
        textDirection: TextDirection.rtl,
      )..layout();
      specs.add(_MushafWordSpec(word, cleanText, false, tp.width));
      totalWidth += tp.width;
    }

    _layoutLine = widget.line;
    _layoutScale = widget.scale;
    _layoutShowTajweed = widget.showTajweed;
    _layoutInk = colors.ink;
    _style = style;
    _specs = specs;
    _wordsTotalWidth = totalWidth;
  }

  /// Token tajwid kata ini, atau `null` bila mode tajwid mati / markup rusak
  /// (baris lalu jatuh ke `text` biasa alih-alih menampilkan tag mentah).
  List<TajweedToken>? _parseTajweed(MushafWord word) {
    if (!widget.showTajweed) return null;
    final source = word.textUthmaniTajweed;
    if (source == null || source.isEmpty) return null;
    try {
      return TajweedParser.normalize(TajweedParser.parse(source));
    } on TajweedParseException {
      return null;
    }
  }

  /// Span berwarna untuk satu kata tajwid. Harakat ikut warna aturan hurufnya.
  List<InlineSpan> _tajweedSpans(
    List<TajweedToken> tokens,
    TextStyle style,
    QurafyColors colors,
  ) {
    final tajweedColors = context.tajweedColors;
    return [
      for (final token in tokens)
        TextSpan(
          text: token.text,
          style: style.copyWith(
            color: tajweedColorFor(
              token.rule,
              colors: colors,
              tajweedColors: tajweedColors,
            ),
          ),
        ),
    ];
  }

  /// Ketuk badge nomor ayat membuka lembar ayat, memberi haptic, dan memicu
  /// badge itu untuk mengecil-membesar. Kata setelah target hari ini
  /// (`targetEndPosition`) dikecualikan karena tampil ter-blur.
  void _handleAyahTap(int surahId, int ayahNumber, String verseKey) {
    final onAyahTap = widget.onAyahTap;
    if (onAyahTap == null) return;

    HapticFeedback.selectionClick();

    final pulse = widget.pulseVerseKey;
    if (pulse != null) {
      pulse.value = null;
      pulse.value = verseKey;
    }

    onAyahTap(surahId, ayahNumber);
  }

  /// Membuka tooltip kata beserta pemutaran audio kata (WBW) dan arti kata
  /// dari `words[].translation` pada response halaman mushaf.
  void _showWordTooltip(BuildContext wordContext, _MushafWordSpec spec) {
    final box = wordContext.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;

    QfWordTooltip.showAt(
      context: wordContext,
      targetRect: box.localToGlobal(Offset.zero) & box.size,
      verseKey: spec.word.verseKey,
      wordPosition: spec.word.positionInVerse,
      arabicText: spec.cleanText,
      translation: spec.word.translation,
      contextLabel: wordContext.l10n.coreWordTooltipContext(
        spec.word.verseKey,
        spec.word.positionInVerse ?? 0,
      ),
      fontFamilyKey: 'scheherazade',
      mushafTheme: widget.mushafTheme,
    );
  }

  /// Kata pada/sebelum titik mulai sesi ditampilkan memudar.
  bool _isBeforeOrAtStart(MushafWord word) {
    final start = widget.sessionStartPosition;
    if (start == null) return false;
    if (word.surahId != start.surah) return word.surahId < start.surah;
    final ayah =
        word.ayahNumber ??
        int.tryParse(word.verseKey.split(':').lastOrNull ?? '');
    if (ayah == null) return false;
    return ayah < start.verse;
  }

  /// Membangun widget kata untuk satu baris. [highlightExpand] adalah separuh
  /// jarak antarkata supaya latar sorotan menyambung tanpa mengubah layout.
  List<Widget> _buildWordWidgets({required double highlightExpand}) {
    final colors = context.colors;
    final style = _style!;
    final flowColor = widget.mushafTheme?.flowColor ?? colors.accent;
    final activeKey = widget.activeVerseKey;
    final activePos = widget.activeWordPosition;
    final wordWidgets = <Widget>[];
    var textIndex = 0;
    for (final spec in _specs) {
      final word = spec.word;
      final isAfterTarget = isWordAfterTarget(word, widget.targetEndPosition);
      final isBeforeStart = _isBeforeOrAtStart(word);

      final isActivePlaying =
          spec.isAyahEnd &&
          widget.isAudioPlaying &&
          activeKey != null &&
          activeKey == word.verseKey;
      Widget wordWidget;

      if (spec.isAyahEnd) {
        final ayahNumber = word.ayahNumber ?? 0;
        final favoriteAyahs =
            widget.favoriteAyahsBySurah[word.surahId] ?? const <int>{};
        final bookmarkedAyahs =
            widget.bookmarkedAyahsBySurah[word.surahId] ?? const <int>{};
        wordWidget = ModernAyahBadge(
          ayahNumber: ayahNumber,
          verseKey: word.verseKey,
          scale: widget.scale,
          pulseVerseKey: widget.pulseVerseKey,
          isPlaying: isActivePlaying,
          isFavorite: favoriteAyahs.contains(ayahNumber),
          isBookmarked: bookmarkedAyahs.contains(ayahNumber),
          onDoubleTapFavorite:
              widget.onAyahFavoriteToggle == null || isBeforeStart
              ? null
              : () => widget.onAyahFavoriteToggle!(word.surahId, ayahNumber),
        );
      } else {
        final globalIndex = widget.revealStartIndex + textIndex;
        textIndex++;

        if (widget.revealWordCount != null) {
          if (globalIndex < widget.revealWordCount!) {
            wordWidget = Text(
              spec.cleanText,
              textDirection: TextDirection.rtl,
              style: style.copyWith(color: colors.accent),
              maxLines: 1,
              softWrap: false,
            );
          } else if (globalIndex == widget.revealWordCount) {
            wordWidget = _runningRevealWord(spec, style, colors);
          } else {
            wordWidget = _dottedWord(spec, style, colors);
          }
        } else if (widget.hideText) {
          wordWidget = _dottedWord(spec, style, colors);
        } else {
          final isActiveVerse = activeKey != null && activeKey == word.verseKey;
          final wordPos = word.positionInVerse ?? 0;
          final isCurrent =
              isActiveVerse && activePos != null && wordPos == activePos;
          final isPast =
              isActiveVerse && activePos != null && wordPos < activePos;

          if (spec.tokens != null) {
            wordWidget = QfFlowingWord(
              text: spec.cleanText,
              spans: _tajweedSpans(spec.tokens!, style, colors),
              isCurrent: isCurrent,
              isPast: isPast,
              duration: widget.activeWordDuration,
              startProgress: widget.activeWordStartProgress,
              maskBleed: (style.fontSize ?? 21.0) * 0.85,
              baseStyle: style,
              colors: colors,
              flowColor: flowColor,
              trailingSpace: false,
            );
          } else if (isCurrent) {
            // Sapuan disetel ke durasi audio kata aktif supaya isi warnanya
            // selesai tepat saat kata berganti (tidak berhenti di tengah).
            wordWidget = QfFlowingWord(
              text: spec.cleanText,
              isCurrent: true,
              isPast: false,
              duration: widget.activeWordDuration,
              startProgress: widget.activeWordStartProgress,
              maskBleed: (style.fontSize ?? 21.0) * 0.85,
              baseStyle: style,
              colors: colors,
              flowColor: flowColor,
              trailingSpace: false,
            );
          } else {
            wordWidget = Text(
              spec.cleanText,
              textDirection: TextDirection.rtl,
              style: isPast ? style.copyWith(color: flowColor) : style,
              maxLines: 1,
              softWrap: false,
            );
          }
        }
      }

      if (isBeforeStart) {
        wordWidget = Opacity(opacity: 0.32, child: wordWidget);
      }

      if (isAfterTarget) {
        wordWidget = Opacity(
          opacity: 0.28,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
            child: wordWidget,
          ),
        );
      }

      if (widget.highlightStartVerse &&
          widget.startVerseKey == word.verseKey &&
          !spec.isAyahEnd) {
        // Hanya kata milik ayat mulai; latar yang memudar, teks tetap terlihat.
        wordWidget = Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -highlightExpand,
              right: -highlightExpand,
              top: -2.0,
              bottom: -2.0,
              child: FadeTransition(
                opacity: _highlightOpacity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.accentFaint,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
            ),
            wordWidget,
          ],
        );
      }

      if (!isAfterTarget) {
        if (isActivePlaying) {
          wordWidget = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onStopAudio,
            child: wordWidget,
          );
        } else if (spec.isAyahEnd) {
          if (widget.onAyahTap != null) {
            final tappedWord = wordWidget;
            final ayahNumber = word.ayahNumber ?? 0;
            wordWidget = GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => !isBeforeStart
                  ? _handleAyahTap(word.surahId, ayahNumber, word.verseKey)
                  : null,
              child: tappedWord,
            );
          }
        } else if (widget.onAyahTap != null &&
            !isBeforeStart &&
            !widget.hideText) {
          final tappedWord = wordWidget;
          wordWidget = Builder(
            builder: (wordContext) => QfBouncyWordTap(
              onTap: () => _showWordTooltip(wordContext, spec),
              child: tappedWord,
            ),
          );
        }
      }

      wordWidgets.add(wordWidget);
    }

    return wordWidgets;
  }

  Widget _dottedWord(
    _MushafWordSpec spec,
    TextStyle style,
    QurafyColors colors,
  ) {
    return SizedBox(
      width: spec.width,
      height: (style.fontSize ?? 21.0) * 1.05,
      child: CustomPaint(painter: _DottedWordPainter(color: colors.edge)),
    );
  }

  /// Kata yang sedang diucapkan: sapuan kanan→kiri mengikuti
  /// [MushafJustifiedLineRow.revealFraction] — digerakkan suara, bukan waktu.
  Widget _runningRevealWord(
    _MushafWordSpec spec,
    TextStyle style,
    QurafyColors colors,
  ) {
    final p = widget.revealFraction.clamp(0.0, 1.0);
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [colors.accent, colors.accent, colors.ink, colors.ink],
          stops: [0.0, p, p, 1.0],
        ).createShader(bounds);
      },
      child: Text(
        spec.cleanText,
        textDirection: TextDirection.rtl,
        style: style,
        maxLines: 1,
        softWrap: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _computeLayout();
    if (_specs.isEmpty) {
      return const SizedBox.shrink();
    }

    const double minGap = 2.0;
    final int gapCount = math.max(0, _specs.length - 1);
    final double requiredWidth = _wordsTotalWidth + (gapCount * minGap);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final bool overflows =
            availableWidth > 0 && requiredWidth > availableWidth;

        final double highlightExpand;
        if (_specs.length <= 1) {
          highlightExpand = 0.0;
        } else if (overflows) {
          highlightExpand = minGap / 2;
        } else {
          final slack = math.max(0.0, availableWidth - _wordsTotalWidth);
          highlightExpand = slack / (_specs.length - 1) / 2;
        }

        final wordWidgets = _buildWordWidgets(highlightExpand: highlightExpand);

        if (overflows) {
          return SizedBox(
            width: availableWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: SizedBox(
                width: requiredWidth,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: wordWidgets,
                  ),
                ),
              ),
            ),
          );
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: wordWidgets,
          ),
        );
      },
    );
  }
}

/// Spesifikasi render satu kata yang lebar teksnya sudah dihitung dan di-cache
/// lintas rebuild highlight audio.
class _MushafWordSpec {
  final MushafWord word;
  final String cleanText;
  final bool isAyahEnd;

  /// Lebar teks kata (dipakai juga oleh placeholder titik di mode hafalan agar
  /// tata letak baris tetap sama persis).
  final double width;

  final List<TajweedToken>? tokens;

  const _MushafWordSpec(
    this.word,
    this.cleanText,
    this.isAyahEnd,
    this.width, [
    this.tokens,
  ]);
}

/// Menggambar deretan titik sepanjang lebar satu kata — pengganti teks Arab
/// saat [MushafJustifiedLineRow.hideText] aktif (mode hafalan).
class _DottedWordPainter extends CustomPainter {
  final Color color;

  const _DottedWordPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final y = size.height / 2;
    const spacing = 5.0;
    for (double x = spacing / 2; x < size.width; x += spacing) {
      canvas.drawCircle(Offset(x, y), 1.4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedWordPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Lencana penanda akhir ayat bergaya medali geometris Islam modern (Rub el Hizb 8 sudut).
///
/// Lencana bersifat presentasional: tap ditangani baris induk
/// (`_handleAyahTap`). Saat ayat diketuk, badge dengan [verseKey] yang cocok
/// memainkan animasi mengecil lalu membesar kembali.
class ModernAyahBadge extends StatefulWidget {
  final int ayahNumber;

  /// `verseKey` ayat pemilik badge, untuk mencocokkan sinyal pulse.
  final String verseKey;

  /// Skala ukuran badge agar sebanding dengan teks baris.
  final double scale;

  /// Sinyal pulse dari baris induk.
  final ValueListenable<String?>? pulseVerseKey;

  /// Ayat ini sedang diputar → tampilkan ikon stop menggantikan nomor ayat.
  final bool isPlaying;

  /// Ayat ini difavoritkan → penanda hati pink.
  final bool isFavorite;

  /// Ayat ini di-bookmark → penanda bookmark aksen.
  final bool isBookmarked;

  /// Ketuk dua kali badge = tandai/lepas favorit.
  final VoidCallback? onDoubleTapFavorite;

  const ModernAyahBadge({
    super.key,
    required this.ayahNumber,
    required this.verseKey,
    this.scale = 1.0,
    this.pulseVerseKey,
    this.isPlaying = false,
    this.isFavorite = false,
    this.isBookmarked = false,
    this.onDoubleTapFavorite,
  });

  @override
  State<ModernAyahBadge> createState() => _ModernAyahBadgeState();
}

class _ModernAyahBadgeState extends State<ModernAyahBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.82,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.82,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 60,
      ),
    ]).animate(_controller);

    widget.pulseVerseKey?.addListener(_handlePulse);
  }

  @override
  void didUpdateWidget(covariant ModernAyahBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulseVerseKey != widget.pulseVerseKey) {
      oldWidget.pulseVerseKey?.removeListener(_handlePulse);
      widget.pulseVerseKey?.addListener(_handlePulse);
    }
  }

  void _handlePulse() {
    if (widget.pulseVerseKey?.value != widget.verseKey) return;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    widget.pulseVerseKey?.removeListener(_handlePulse);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scale = widget.scale;
    final badgeSize = 25.0 * scale;
    final markerSize = 10.0 * scale;

    final badge = ScaleTransition(
      scale: _scale,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.0 * scale),
            child: CustomPaint(
              size: Size(badgeSize, badgeSize),
              painter: AyahRosettePainter(
                fillColor: colors.accentFaint,
                borderColor: colors.accent.withValues(alpha: 0.50),
                innerRingColor: colors.accent.withValues(alpha: 0.30),
                dotColor: colors.accentDeep,
              ),
              child: SizedBox(
                width: badgeSize,
                height: badgeSize,
                child: Center(
                  child: widget.isPlaying
                      ? Icon(
                          Icons.pause_circle,
                          size: 14.0 * scale,
                          color: colors.accentDeep,
                        )
                      : Text(
                          mushafArabicDigits(widget.ayahNumber),
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'Scheherazade New',
                            fontFamilyFallback: const [
                              'Noto Naskh Arabic',
                              'serif',
                            ],
                            fontSize: 10.0 * scale,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: colors.ink,
                          ),
                        ),
                ),
              ),
            ),
          ),
          // Kedua penanda selalu ada di pohon agar animasi keluar (unfavorite/
          // unbookmark) tetap terlihat; saat tidak aktif ikonnya tidak digambar.
          Positioned(
            top: -3.0 * scale,
            left: 20.0 * scale,
            child: QfAnimatedSavedIcon(
              type: QfSavedIconType.favorite,
              isActive: widget.isFavorite,
              size: markerSize,
              activeColor: const Color(0xFFFB7185),
              inactiveColor: colors.muted,
              hideWhenInactive: true,
            ),
          ),
          Positioned(
            left: 0,
            bottom: -4.0 * scale,
            child: QfAnimatedSavedIcon(
              type: QfSavedIconType.bookmark,
              isActive: widget.isBookmarked,
              size: markerSize,
              activeColor: colors.accent,
              inactiveColor: colors.muted,
              hideWhenInactive: true,
            ),
          ),
        ],
      ),
    );

    if (widget.onDoubleTapFavorite == null) return badge;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () {
        HapticFeedback.mediumImpact();
        widget.onDoubleTapFavorite!();
      },
      child: badge,
    );
  }
}
