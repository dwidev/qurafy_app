import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

class AnalyticsEmptyState extends StatelessWidget {
  const AnalyticsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: QurafySpacing.space4),
          // Concentric circles with bar chart icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.edgeSoft.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.accentSoft,
                    ),
                    child: Center(
                      child: Icon(
                        LucideIcons.barChart2,
                        color: colors.accent,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),

          Text(
            'Belum Ada Riwayat Tilawah',
            style: typography.fontVoice.copyWith(
              color: colors.ink,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space3),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Text(
              'Statistik kecepatan baca, tren mingguan, dan kalender konsistensi akan muncul otomatis setelah kamu menyelesaikan tilawah.',
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),

          SizedBox(
            width: 220,
            child: QfButton(
              label: 'Mulai Tilawah Sekarang',
              onPressed: () {
                context.go(AppRouter.surahPath);
              },
            ),
          ),
        ],
      ),
    );
  }
}
