import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Fondasi visual **semua kartu** di dashboard Home.
///
/// Sebelumnya tiap kartu menyetel gaya sendiri-sendiri. Sekarang ini adalah
/// lapisan tipis di atas [QfSurfaceCard] — satu bahasa visual yang sama dengan
/// kartu di Pengaturan, Pemberitahuan, dan Analitik: permukaan `surface`,
/// sudut [radius] (bawaan 20), border `edgeSoft` tipis, dan bayangan lembut.
///
/// Ia sengaja tak tahu apa-apa soal isi — pemanggil yang mengisi [child].
class HomeCard extends StatelessWidget {
  final Widget child;

  /// Padding dalam. Bawaan `space4` (16) — seragam untuk semua kartu.
  final EdgeInsetsGeometry padding;

  final VoidCallback? onTap;

  /// Radius sudut. Bawaan 20 (seragam dengan kartu lain di aplikasi).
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
    this.radius = 20.0,
    this.gradient,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return QfSurfaceCard(
      radius: radius,
      padding: padding,
      onTap: onTap,
      gradient: gradient,
      border: border,
      child: child,
    );
  }
}

