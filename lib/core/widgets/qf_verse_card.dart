import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/widgets/reader/qf_animated_saved_icon.dart';
import 'package:qurafy_app/core/widgets/reader/qf_flowing_word.dart';
import 'package:qurafy_app/core/widgets/reader/qf_tajweed_text.dart';
import 'package:qurafy_app/core/widgets/reader/qf_word_tooltip.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';
import 'package:qurafy_app/features/quran/domain/utils/tajweed_parser.dart';

class QfVerseCard extends StatefulWidget {
  final String? verseKey;
  final String verseNumber;
  final String arabicText;
  final String? tajweedText;
  final bool showTajweed;
  final String translation;
  final String? latinTransliteration;
  final List<WordItem> words;
  final List<AudioSegment> audioSegments;
  final int? activeWordPosition;
  final bool isPlaying;
  final bool isActive;
  final bool isBookmarked;
  final bool isFavorite;
  final bool showTranslation;
  final bool showTransliteration;
  final bool isInteractive;
  final bool showBottomBorder;
  final String? arabicFontFamily;
  final double? arabicFontSize;
  final VoidCallback? onPlayPressed;
  final VoidCallback? onTafsirPressed;
  final VoidCallback? onBookmarkPressed;
  final VoidCallback? onFavoritePressed;

  /// Posisi audio saat ini (relatif terhadap awal audio ayat). Dipakai untuk
  /// menyelaraskan awal sapuan flowing word dengan bacaan.
  final Duration audioPosition;

  /// Dipanggil dengan posisi global kata yang sedang diputar setelah frame
  /// selesai, supaya reader bisa menggulir mengikuti kata di ayat panjang.
  final ValueChanged<Rect>? onActiveWordRect;

  /// Dipanggil dengan posisi global seluruh kartu saat ayat ini aktif, dipakai
  /// reader untuk menempatkan awal ayat (tengah layar atau paling atas).
  final ValueChanged<Rect>? onActiveVerseRect;

  /// Dipanggil saat sebuah kata dalam ayat diketuk pengguna. Bila `null`,
  /// kartu menampilkan [QfWordTooltip] bawaan secara otomatis.
  final void Function(WordItem word, Rect targetRect)? onWordTap;

  /// Dipanggil saat tombol audio kata pada tooltip ditekan.
  final ValueChanged<int>? onPlayWordPressed;

  const QfVerseCard({
    super.key,
    this.verseKey,
    required this.verseNumber,
    required this.arabicText,
    this.tajweedText,
    this.showTajweed = false,
    required this.translation,
    this.latinTransliteration,
    this.words = const [],
    this.audioSegments = const [],
    this.activeWordPosition,
    this.isPlaying = false,
    this.isActive = false,
    this.isBookmarked = false,
    this.isFavorite = false,
    this.showTranslation = true,
    this.showTransliteration = false,
    this.isInteractive = true,
    this.showBottomBorder = true,
    this.arabicFontFamily,
    this.arabicFontSize,
    this.onPlayPressed,
    this.onTafsirPressed,
    this.onBookmarkPressed,
    this.onFavoritePressed,
    this.onActiveWordRect,
    this.onActiveVerseRect,
    this.onWordTap,
    this.onPlayWordPressed,
    this.audioPosition = Duration.zero,
  });

  @override
  State<QfVerseCard> createState() => _QfVerseCardState();
}

class _QfVerseCardState extends State<QfVerseCard> {
  late bool _isBookmarked;
  late bool _isFavorite;
  late List<List<TajweedToken>> _tajweedWords;

  /// Status buka terjemahan disimpan di state kartu, bukan di widget
  /// terjemahan. Saat audio mulai berjalan struktur subtree kartu berubah
  /// (pembungkus posisi aktif), sehingga state turunan bisa ter-reset dan
  /// terjemahan yang sedang terbuka ikut mengecil.
  bool _translationExpanded = false;

  @override
  void initState() {
    super.initState();
    _isBookmarked = widget.isBookmarked;
    _isFavorite = widget.isFavorite;
    _tajweedWords = _parseTajweedWords();
  }

  @override
  void didUpdateWidget(covariant QfVerseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isBookmarked = widget.isBookmarked;
    _isFavorite = widget.isFavorite;
    if (oldWidget.tajweedText != widget.tajweedText) {
      _tajweedWords = _parseTajweedWords();
    }
    if (oldWidget.translation != widget.translation) {
      _translationExpanded = false;
    }
  }

  /// Token berwarna dari `textUthmaniTajweed`, dipecah per kata. Kata yang
  /// belum dibaca memakai warna ini; kata yang sudah lewat tetap hijau sampai
  /// ayat berganti. Kosong bila markup rusak atau data tidak ada.
  List<List<TajweedToken>> _parseTajweedWords() {
    final text = widget.tajweedText;
    if (text == null || text.isEmpty) return const [];
    try {
      return TajweedParser.wordTokens(text);
    } on TajweedParseException {
      return const [];
    }
  }

  /// Span berwarna untuk satu kata tajwid. Warna diambil dari token per huruf,
  /// jadi harakat dan tanda madd ikut warna aturannya.
  List<InlineSpan> _tajweedSpans(
    List<TajweedToken> tokens,
    TextStyle baseStyle,
    QurafyColors colors,
  ) {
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

  /// Umpan balik taktil + mulai/hentikan audio. Dipakai tap kartu dan tombol
  /// play di header kartu supaya keduanya terasa sama.
  void _handlePlayPressed() {
    HapticFeedback.selectionClick();
    widget.onPlayPressed?.call();
  }

  /// Ketuk dua kali di kartu ayat = tandai/lepas favorit, sama seperti tombol
  /// love.
  void _handleFavoriteDoubleTap() {
    if (widget.onFavoritePressed == null) return;
    HapticFeedback.mediumImpact();
    setState(() => _isFavorite = !_isFavorite);
    widget.onFavoritePressed!();
  }

  List<WordItem> _extractFallbackWords(String text) {
    final tokens = text.trim().split(RegExp(r'\s+'));
    final list = <WordItem>[];
    var pos = 1;
    for (final token in tokens) {
      if (token.isNotEmpty) {
        list.add(
          WordItem(position: pos++, textUthmani: token, textIndopak: token),
        );
      }
    }
    return list;
  }

  Widget _buildArabicContent(
    BuildContext context,
    TextStyle arabicStyle,
    QurafyColors colors,
  ) {
    final tajweedText = widget.tajweedText;
    final hasTajweed =
        widget.showTajweed && tajweedText != null && tajweedText.isNotEmpty;

    final currentPos = (widget.isActive && widget.activeWordPosition != null)
        ? widget.activeWordPosition
        : null;

    final effectiveWords = widget.words.isNotEmpty
        ? widget.words
        : _extractFallbackWords(widget.arabicText);

    final tajweedReady =
        hasTajweed && _tajweedWords.length == effectiveWords.length;

    // Hanya fallback ke QfTajweedText jika tidak ada kata yang bisa dipecah
    if (effectiveWords.isEmpty && hasTajweed) {
      return QfTajweedText(
        tajweedText: tajweedText,
        fallbackText: widget.arabicText,
        baseStyle: arabicStyle,
        colors: colors,
        tajweedColors: context.tajweedColors,
      );
    }

    if (effectiveWords.isNotEmpty) {
      final useTajweedWords = hasTajweed && tajweedReady;

      return Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: effectiveWords.asMap().entries.map((entry) {
            final index = entry.key;
            final word = entry.value;
            final isCurrent = currentPos != null && currentPos == word.position;
            final isPast = currentPos != null && word.position < currentPos;

            Duration? segmentDuration;
            double startProgress = 0.0;
            if (isCurrent && widget.audioSegments.isNotEmpty) {
              for (final s in widget.audioSegments) {
                if (s.wordPosition == word.position) {
                  if (s.endMs > s.startMs) {
                    segmentDuration = Duration(
                      milliseconds: s.endMs - s.startMs,
                    );
                    final elapsedMs =
                        widget.audioPosition.inMilliseconds - s.startMs;
                    if (elapsedMs > 0) {
                      startProgress = (elapsedMs / (s.endMs - s.startMs)).clamp(
                        0.0,
                        0.95,
                      );
                    }
                  }
                  break;
                }
              }
            }

            final Widget wordWidget = QfFlowingWord(
              key: ValueKey(
                'word_${widget.verseNumber}_${word.position}_$index',
              ),
              text: useTajweedWords
                  ? _tajweedWords[index].map((token) => token.text).join()
                  : word.textForFont(widget.arabicFontFamily),
              spans: useTajweedWords
                  ? _tajweedSpans(_tajweedWords[index], arabicStyle, colors)
                  : null,
              isCurrent: isCurrent,
              isPast: isPast,
              duration: segmentDuration,
              startProgress: startProgress,
              baseStyle: arabicStyle,
              colors: colors,
            );

            Widget itemWidget = wordWidget;

            if (isCurrent && widget.onActiveWordRect != null) {
              itemWidget = _ActiveRectReporter(
                key: wordWidget.key,
                onReport: widget.onActiveWordRect!,
                child: wordWidget,
              );
            }

            if (widget.isInteractive) {
              final content = itemWidget;
              itemWidget = Builder(
                builder: (wordContext) {
                  return _BouncyWordTap(
                    onTap: () => _handleWordTap(wordContext, word),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: content,
                    ),
                  );
                },
              );
            }

            return itemWidget;
          }).toList(),
        ),
      );
    }

    return Text(
      widget.arabicText,
      style: arabicStyle,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
    );
  }

  /// Menampilkan tooltip arti kata dan kontrol audio saat sebuah kata diketuk.
  void _handleWordTap(BuildContext wordContext, WordItem word) {
    final box = wordContext.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final targetRect = box.localToGlobal(Offset.zero) & box.size;

    if (widget.onWordTap != null) {
      widget.onWordTap!(word, targetRect);
      return;
    }

    final isWordActive =
        widget.isActive &&
        widget.activeWordPosition == word.position &&
        widget.isPlaying;

    QfWordTooltip.showAt(
      context: context,
      targetRect: targetRect,
      verseKey: widget.verseKey,
      wordPosition: word.position,
      arabicText: word.textForFont(widget.arabicFontFamily),
      translation: word.translation,
      contextLabel: 'QS ${widget.verseNumber} • Kata ${word.position}',
      fontFamilyKey: widget.arabicFontFamily,
      isPlaying: isWordActive,
      onPlayAudio: widget.onPlayWordPressed != null
          ? () => widget.onPlayWordPressed!(word.position)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final arabicStyle = QurafyTypography.getArabicTextStyle(
      fontFamilyKey: widget.arabicFontFamily,
      fontSize: widget.arabicFontSize,
      color: colors.ink,
    );

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(
        vertical: QurafySpacing.space6,
        horizontal: QurafySpacing.space2,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: widget.isActive ? BorderRadius.circular(12) : null,
        border: widget.showBottomBorder
            ? Border(
                bottom: BorderSide(
                  color: widget.isActive
                      ? colors.accent.withValues(alpha: 0.3)
                      : colors.edgeSoft,
                  width: 1.0,
                ),
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Verse number chip & Interactive actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              QfChip(label: widget.verseNumber, shape: QfChipShape.square),
              if (widget.isInteractive)
                Row(
                  children: [
                    if (widget.onPlayPressed != null)
                      IconButton(
                        icon: Icon(
                          widget.isPlaying
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          size: 22,
                          color: widget.isPlaying
                              ? colors.accent
                              : colors.muted,
                        ),
                        onPressed: _handlePlayPressed,
                      ),
                    if (widget.onTafsirPressed != null)
                      IconButton(
                        tooltip: 'Tafsir',
                        icon: Icon(
                          LucideIcons.messageCircle,
                          size: 20,
                          color: colors.muted,
                        ),
                        onPressed: widget.onTafsirPressed,
                      ),
                    if (widget.onFavoritePressed != null)
                      IconButton(
                        icon: QfAnimatedSavedIcon(
                          type: QfSavedIconType.favorite,
                          isActive: _isFavorite,
                          size: 22.0,
                          activeColor: const Color(0xFFFB7185),
                          inactiveColor: colors.muted,
                        ),
                        onPressed: () {
                          setState(() {
                            _isFavorite = !_isFavorite;
                          });
                          widget.onFavoritePressed!();
                        },
                      ),
                    if (widget.onBookmarkPressed != null)
                      IconButton(
                        icon: QfAnimatedSavedIcon(
                          type: QfSavedIconType.bookmark,
                          isActive: _isBookmarked,
                          size: 20.0,
                          activeColor: colors.accent,
                          inactiveColor: colors.muted,
                        ),
                        onPressed: () {
                          widget.onBookmarkPressed!();
                        },
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Arabic Text (Structured with QfFlowingWord)
          Container(
            width: double.infinity,
            alignment: Alignment.centerRight,
            child: _buildArabicContent(context, arabicStyle, colors),
          ),

          // Latin Transliteration Text
          if (widget.showTransliteration &&
              widget.latinTransliteration != null &&
              widget.latinTransliteration!.isNotEmpty) ...[
            const SizedBox(height: QurafySpacing.space3),
            Text(
              widget.latinTransliteration!,
              style: typography.body.copyWith(
                color: colors.ink.withValues(alpha: 0.70),
                fontSize: 14.0,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ],

          // Translation Text (Relaxed leading)
          if (widget.showTranslation && widget.translation.isNotEmpty) ...[
            const SizedBox(height: QurafySpacing.space3),
            _ExpandableTranslation(
              text: widget.translation,
              expanded: _translationExpanded,
              onToggle: () =>
                  setState(() => _translationExpanded = !_translationExpanded),
              style: typography.body.copyWith(
                color: colors.ink.withValues(alpha: 0.85),
                fontSize: 15.0,
                height: 1.6,
              ),
              colors: colors,
            ),
          ],
        ],
      ),
    );

    // Audio ayat diputar lewat tombol play di header kartu, bukan tap seluruh
    // kartu. Ketuk dua kali tetap menandai favorit.
    Widget result = card;
    if (widget.isInteractive && widget.onFavoritePressed != null) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: _handleFavoriteDoubleTap,
        child: card,
      );
    }

    if (widget.isActive && widget.onActiveVerseRect != null) {
      return _ActiveRectReporter(
        onReport: widget.onActiveVerseRect!,
        child: result,
      );
    }

    return result;
  }
}

/// Terjemahan ayat yang diringkas tiga baris.
///
/// Tombol "Selengkapnya" hanya muncul bila teks benar-benar melebihi tiga baris,
/// supaya kartu ayat panjang tidak mendominasi layar saat audio diputar.
/// Status buka/tutup dikendalikan parent agar tidak hilang saat kartu di-rebuild
/// karena audio mulai berjalan.
class _ExpandableTranslation extends StatelessWidget {
  static const _collapsedLines = 3;

  final String text;
  final TextStyle style;
  final QurafyColors colors;
  final bool expanded;
  final VoidCallback onToggle;

  const _ExpandableTranslation({
    required this.text,
    required this.style,
    required this.colors,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: _collapsedLines,
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();

        final isExpanded = expanded && overflows;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: Text(
                text,
                style: style,
                maxLines: isExpanded ? null : _collapsedLines,
                overflow: isExpanded
                    ? TextOverflow.clip
                    : TextOverflow.ellipsis,
              ),
            ),
            if (overflows)
              TextButton.icon(
                onPressed: onToggle,
                style: TextButton.styleFrom(
                  foregroundColor: colors.accent,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                ),
                iconAlignment: IconAlignment.end,
                icon: Icon(
                  isExpanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  size: 16,
                ),
                label: Text(
                  isExpanded ? 'Sembunyikan' : 'Selengkapnya',
                  style: style.copyWith(
                    fontSize: 13.0,
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Pelapor posisi global elemen aktif, sekali per frame setelah layout selesai.
///
/// Dipakai reader untuk menggulir mengikuti kata yang sedang diputar dan
/// menempatkan awal ayat. Sengaja memakai state lokal, bukan [GlobalKey],
/// supaya tidak bentrok dengan daur hidup elemen daftar.
class _ActiveRectReporter extends StatefulWidget {
  final ValueChanged<Rect> onReport;
  final Widget child;

  const _ActiveRectReporter({
    super.key,
    required this.onReport,
    required this.child,
  });

  @override
  State<_ActiveRectReporter> createState() => _ActiveRectReporterState();
}

class _ActiveRectReporterState extends State<_ActiveRectReporter> {
  @override
  void initState() {
    super.initState();
    _scheduleReport();
  }

  @override
  void didUpdateWidget(covariant _ActiveRectReporter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleReport();
  }

  void _scheduleReport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) return;
      widget.onReport(box.localToGlobal(Offset.zero) & box.size);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Pembungkus kata dengan animasi membal (scale down lalu normal) dan haptic saat diketuk.
class _BouncyWordTap extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _BouncyWordTap({required this.child, required this.onTap});

  @override
  State<_BouncyWordTap> createState() => _BouncyWordTapState();
}

class _BouncyWordTapState extends State<_BouncyWordTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.88,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    HapticFeedback.lightImpact();
    await _controller.forward();
    if (mounted) {
      await _controller.reverse();
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(),
      onTapCancel: () => _controller.reverse(),
      onTap: _handleTap,
      child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
    );
  }
}
