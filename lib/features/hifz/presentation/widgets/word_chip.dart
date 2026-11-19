import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/reader/qf_flowing_word.dart';
import '../hifz_session_controller.dart';

/// Satu kata ayat dalam keadaan terlihat/disorot/dinilai.
///
/// Kata yang tersembunyi (placeholder) tidak dirender di sini — itu tugas
/// [HiddenWordPlaceholder]. Status penilaian dibedakan lewat warna **dan** gaya
/// garis bawah, supaya tidak bergantung pada warna saja.
class WordChip extends StatelessWidget {
  final String text;
  final SessionWordState state;
  final double fontSize;

  const WordChip({
    super.key,
    required this.text,
    required this.state,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final feedback = context.recitationFeedback;

    Color color = colors.ink;
    TextDecoration? decoration;
    TextDecorationStyle? decorationStyle;

    switch (state) {
      case SessionWordState.highlighted:
      case SessionWordState.past:
      case SessionWordState.correct:
        color = feedback.correct;
      case SessionWordState.helped:
        color = feedback.helped;
        decoration = TextDecoration.underline;
        decorationStyle = TextDecorationStyle.dotted;
      case SessionWordState.incorrect:
        color = feedback.incorrect;
        decoration = TextDecoration.underline;
        decorationStyle = TextDecorationStyle.wavy;
      case SessionWordState.skipped:
        color = feedback.skipped;
        decoration = TextDecoration.underline;
        decorationStyle = TextDecorationStyle.dashed;
      case SessionWordState.visible:
      case SessionWordState.hidden:
      case SessionWordState.firstLetter:
        break;
    }

    final style = context.typography.arabic.copyWith(
      fontSize: fontSize,
      color: color,
      decoration: decoration,
      decorationStyle: decorationStyle,
      decorationColor: color,
    );

    if (state == SessionWordState.highlighted) {
      return QfFlowingWord(
        text: text,
        isCurrent: true,
        isPast: false,
        baseStyle: style,
        colors: colors,
        trailingSpace: false,
        maskBleed: 3.0,
      );
    }

    if (state == SessionWordState.past) {
      return QfFlowingWord(
        text: text,
        isCurrent: false,
        isPast: true,
        baseStyle: style,
        colors: colors,
        trailingSpace: false,
      );
    }

    return Text(text, textDirection: TextDirection.rtl, style: style);
  }
}
