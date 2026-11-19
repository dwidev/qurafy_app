import 'package:flutter/material.dart';

import '../../../../core/design_system/colors.dart';

/// Satu kata ayat yang **tersembunyi lalu tersingkap** dari kanan ke kiri
/// seiring [progress] naik.
///
/// Dipakai fase "Uji" di intro hafalan: teks tidak langsung terlihat — ia
/// menghilang dulu, lalu muncul perlahan begitu sapuan flowing melewatinya,
/// meniru momen mengingat hafalan. Bagian yang belum tersingkap tetap memakan
/// ruang (tak terlihat) agar baris tidak bergeser.
class RevealArabicWord extends StatelessWidget {
  final String text;

  /// 0 = tersembunyi penuh, 1 = terlihat penuh.
  final double progress;

  final TextStyle baseStyle;
  final QurafyColors colors;

  /// Tambahkan spasi setelah kata (dipakai `Wrap`).
  final bool trailingSpace;

  const RevealArabicWord({
    super.key,
    required this.text,
    required this.progress,
    required this.baseStyle,
    required this.colors,
    this.trailingSpace = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = trailingSpace ? '$text ' : text;
    final p = progress.clamp(0.0, 1.0);

    if (p >= 1.0) {
      return Text(
        label,
        style: baseStyle.copyWith(color: colors.ink),
        textDirection: TextDirection.rtl,
      );
    }

    if (p <= 0.0) {
      return ExcludeSemantics(
        child: Opacity(
          opacity: 0.0,
          child: Text(
            label,
            style: baseStyle,
            textDirection: TextDirection.rtl,
          ),
        ),
      );
    }

    const edge = 0.06;

    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            colors.ink,
            colors.ink,
            colors.accent,
            Colors.transparent,
            Colors.transparent,
          ],
          stops: [
            0.0,
            (p - edge).clamp(0.0, 1.0),
            p,
            (p + edge).clamp(0.0, 1.0),
            1.0,
          ],
        ).createShader(bounds);
      },
      child: Text(label, style: baseStyle, textDirection: TextDirection.rtl),
    );
  }
}
