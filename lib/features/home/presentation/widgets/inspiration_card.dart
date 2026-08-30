import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class InspirationCard extends StatelessWidget {
  const InspirationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INSPIRASI HARI INI',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Container(
            width: double.infinity,
            alignment: Alignment.centerRight,
            child: Text(
              'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
              style: typography.arabic.copyWith(
                fontSize: 22,
                color: colors.ink,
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
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'AR-RA\'D: 28',
            style: typography.caption.copyWith(color: colors.faint),
          ),
        ],
      ),
    );
  }
}
