import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Avatar Qurafy memakai logo aplikasi sampai aset maskot AI tersedia.
class QurafyAvatar extends StatelessWidget {
  final double size;

  const QurafyAvatar({super.key, this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: qfCardShadow(context),
      ),
      child: ClipOval(
        child: Padding(
          padding: EdgeInsets.all(size * 0.06),
          child: Image.asset(
            'assets/logo.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            cacheWidth: (size * 3).round(),
          ),
        ),
      ),
    );
  }
}

/// Nama pengirim Qurafy di atas kartu jawaban.
class QurafySenderLabel extends StatelessWidget {
  const QurafySenderLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      'Qurafy',
      style: typography.body.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
    );
  }
}
