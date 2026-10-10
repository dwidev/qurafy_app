import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

/// Fondasi visual **semua kartu** di dashboard Home.
///
/// Sebelumnya tiap kartu menyetel gaya sendiri-sendiri: ada yang radius 16, ada
/// yang `radiusXl` (12); sebagian berbayang, sebagian tidak; padding pun
/// berbeda-beda. Akibatnya dashboard terasa seperti tempelan dari beberapa
/// aplikasi. Widget ini menyatukan semuanya ke satu bahasa visual:
///
/// - permukaan `surface`, sudut [radius]
/// - **garis tepi tipis** `edgeSoft`, **tanpa bayangan** (gaya bersih & lapang —
///   kedalaman hadir lewat garis & ruang, bukan bayangan)
/// - padding dalam seragam [padding], bawaan `space4`
///
/// Pakai ini untuk setiap kartu Home agar tidak ada lagi gaya yang menyimpang.
/// Ia sengaja tak tahu apa-apa soal isi — pemanggil yang mengisi [child].
class HomeCard extends StatelessWidget {
  final Widget child;

  /// Padding dalam. Bawaan `space4` (16) — seragam untuk semua kartu.
  final EdgeInsetsGeometry padding;

  final VoidCallback? onTap;

  /// Radius sudut. Bawaan [radius]; dijadikan parameter untuk kasus khusus,
  /// tapi sengaja tetap satu nilai agar konsisten.
  final double radius;

  /// Gradasi latar belakang opsional (mis. kartu gelap khatam).
  final Gradient? gradient;

  /// Garis tepi opsional, bawaan 1px `colors.edgeSoft`.
  final BoxBorder? border;

  const HomeCard({
    super.key,
    required this.child,
    this.padding = QurafySpacing.all4,
    this.onTap,
    this.radius = 16.0,
    this.gradient,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final borderRadius = BorderRadius.circular(radius);

    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? colors.surface : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: border ?? Border.all(color: colors.edgeSoft, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          enableFeedback: false,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
