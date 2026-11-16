import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Watermark brand Qurafy: logo + wordmark, dengan label domain opsional.
///
/// Dipakai semua kartu bagikan (ayat, sesi, pencapaian) supaya asal konten
/// tetap terbaca setelah gambar tersebar. [domain] kosong = label domain
/// disembunyikan.
class QfWatermark extends StatelessWidget {
  final double logoSize;
  final double gap;
  final Color? color;
  final Color? domainColor;

  const QfWatermark({
    super.key,
    this.logoSize = 14.0,
    this.gap = QurafySpacing.space1,
    this.color,
    this.domainColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(  
          'assets/logo.png',
          width: logoSize,
          height: logoSize,
          filterQuality: FilterQuality.medium,
          cacheWidth: (logoSize * 3).round(),
        ),
        SizedBox(width: gap),
        Text(
          'Qurafy',
          style: typography.fontVoice.copyWith(
            fontSize: 12.0,
            fontWeight: FontWeight.w700,
            color: color ?? colors.ink,
          ),
        ),
      ],
    );
  }
}
