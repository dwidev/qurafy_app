import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class KhatamEmptyState extends StatelessWidget {
  final VoidCallback? onCreatePlanPressed;

  const KhatamEmptyState({super.key, this.onCreatePlanPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: QurafySpacing.space4),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5),
                  isDark ? const Color(0xFF022C22) : const Color(0xFFD1FAE5),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colors.accent.withValues(alpha: 0.15),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Icon(LucideIcons.bookOpen, color: colors.accent, size: 32),
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          Text(
            'Belum ada rencana khatam',
            style: typography.fontVoice.copyWith(
              color: colors.ink,
              fontSize: 22.0,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            'Buat targetmu, dan Qurafy akan menyusun jadwal bacaan harian sampai kamu khatam.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space6),
          SizedBox(
            width: 220,
            height: 48,
            child: ElevatedButton(
              onPressed: onCreatePlanPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.plus, size: 16, color: colors.paper),
                  const SizedBox(width: 8),
                  Text(
                    'Buat Plan Khatam',
                    style: typography.body.copyWith(
                      color: colors.paper,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space8),
          Divider(color: colors.edgeSoft, thickness: 1),
          const SizedBox(height: QurafySpacing.space6),
          Align(
            alignment: Alignment.center,
            child: Text(
              'CARA KERJANYA',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Step 1
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '1',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.body,
                      fontSize: 13.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    'Tentukan titik mulai — Juz, Surah:Ayat, atau Halaman.',
                    style: typography.body.copyWith(
                      color: colors.body,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Step 2
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '2',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.body,
                      fontSize: 13.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    'Pilih target durasi atau tanggal selesai.',
                    style: typography.body.copyWith(
                      color: colors.body,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Step 3
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '3',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.body,
                      fontSize: 13.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    'Qurafy susun jadwal harian — tinggal ikuti tiap hari.',
                    style: typography.body.copyWith(
                      color: colors.body,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
