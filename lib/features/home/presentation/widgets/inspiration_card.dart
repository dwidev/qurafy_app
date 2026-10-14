import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import 'home_card.dart';

/// Kutipan ayat sebagai penutup dashboard.
///
/// Disajikan ringkas dan tenang sebagai penutup halaman yang teduh.
class InspirationCard extends StatelessWidget {
  const InspirationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return HomeCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ar-Ra\'d: 28',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Container(
            width: double.infinity,
            alignment: Alignment.centerRight,
            child: Text(
              'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
              style: typography.arabic.copyWith(
                fontSize: 20.0,
                color: colors.ink,
                height: 1.5,
              ),
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            '"Ingatlah, hanya dengan mengingati Allah-lah hati menjadi tenteram."',
            style: typography.body.copyWith(
              color: colors.body,
              fontStyle: FontStyle.italic,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
