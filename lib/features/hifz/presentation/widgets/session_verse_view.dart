import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../hifz_session_controller.dart';
import 'hidden_word_placeholder.dart';
import 'word_chip.dart';

/// Blok teks ayat kata-per-kata, RTL dan mengalir, dengan penanda nomor ayat.
///
/// Menerima daftar kata beserta status tiap kata, tanpa tahu apa pun soal
/// engine. Kata tersembunyi dirender sebagai [HiddenWordPlaceholder], sisanya
/// sebagai [WordChip].
class SessionVerseView extends StatelessWidget {
  final List<String> words;
  final List<SessionWordState> states;
  final double fontSize;

  /// Dipanggil saat placeholder diketik (indeks kata).
  final void Function(int index)? onWordTap;

  /// Nomor ayat dalam angka Arab (mis. "١"), null bila tidak ditampilkan.
  final String? ayahMarker;

  const SessionVerseView({
    super.key,
    required this.words,
    required this.states,
    required this.fontSize,
    this.onWordTap,
    this.ayahMarker,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      textDirection: TextDirection.rtl,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 7.0,
      runSpacing: 12.0,
      children: [
        for (var i = 0; i < words.length; i++) _buildWord(i),
        if (ayahMarker != null) _AyahMarker(label: ayahMarker!),
      ],
    );
  }

  Widget _buildWord(int index) {
    final state = states[index];
    if (state == SessionWordState.hidden) {
      return _BlurredWord(
        text: words[index],
        fontSize: fontSize,
        onTap: onWordTap == null ? null : () => onWordTap!(index),
      );
    }
    if (state == SessionWordState.firstLetter) {
      return HiddenWordPlaceholder(
        text: words[index],
        revealStep: 1,
        fontSize: fontSize,
        onTap: onWordTap == null ? null : () => onWordTap!(index),
      );
    }
    return WordChip(text: words[index], state: state, fontSize: fontSize);
  }
}

/// Kata tersembunyi yang tetap menempati ruang aslinya — hanya dikaburkan,
/// sehingga susunan ayat tidak berubah saat satu kata dibuka.
class _BlurredWord extends StatelessWidget {
  final String text;
  final double fontSize;
  final VoidCallback? onTap;

  const _BlurredWord({required this.text, required this.fontSize, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: onTap != null,
      label: 'Kata tersembunyi, ketuk untuk melihat',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
          child: Text(
            text,
            textDirection: TextDirection.rtl,
            style: context.typography.arabic.copyWith(
              fontSize: fontSize,
              color: colors.ink.withValues(alpha: 0.45),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nomor ayat kecil dalam lingkaran aksen, diletakkan di ujung kiri (RTL).
class _AyahMarker extends StatelessWidget {
  final String label;

  const _AyahMarker({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 28.0,
      height: 28.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        label,
        style: context.typography.arabic.copyWith(
          fontSize: 14.0,
          color: colors.accentDeep,
        ),
      ),
    );
  }
}

/// Ubah angka Latin menjadi angka Arab-Indik (٠–٩).
String arabicNumeral(int value) {
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return value.toString().split('').map((c) => digits[int.parse(c)]).join();
}
