import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../domain/entities/reading_position.dart';

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agt',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Dialog setelah jeda dilanjutkan.
///
/// Angka di sini wajib berasal dari server (`shift.*`), bukan hitungan klien:
/// melanjut lebih awal memotong jeda, jadi pergeseran nyatanya bisa lebih kecil
/// daripada proyeksi yang ditampilkan saat jeda dinyatakan. Aturan produknya
/// satu — tidak ada pergeseran target tanpa sepengetahuan pengguna.
class ResumeShiftDialog extends StatelessWidget {
  final DateTime oldTargetDate;
  final DateTime newTargetDate;
  final int shiftDays;
  final ReadingPosition? resumedFrom;
  final VoidCallback onStartReading;

  const ResumeShiftDialog({
    super.key,
    required this.oldTargetDate,
    required this.newTargetDate,
    required this.shiftDays,
    required this.onStartReading,
    this.resumedFrom,
  });

  static Future<void> show(
    BuildContext context, {
    required DateTime oldTargetDate,
    required DateTime newTargetDate,
    required int shiftDays,
    required VoidCallback onStartReading,
    ReadingPosition? resumedFrom,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => ResumeShiftDialog(
        oldTargetDate: oldTargetDate,
        newTargetDate: newTargetDate,
        shiftDays: shiftDays,
        resumedFrom: resumedFrom,
        onStartReading: onStartReading,
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

  String get _shiftLabel =>
      shiftDays == 1 ? '1 hari lebih panjang' : '$shiftDays hari lebih panjang';

  String? get _resumeLabel {
    final position = resumedFrom;
    if (position == null) return null;

    final surahName = position.surahName;
    if (surahName == null || surahName.isEmpty) return null;

    final verse = position.verse;
    return verse == null ? surahName : '$surahName $verse';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final resumeLabel = _resumeLabel;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                LucideIcons.circlePlay,
                color: colors.accent,
                size: 20,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),

            Text(
              'Jeda selesai',
              style: typography.heading.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 18.0,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              'Target khatammu bergeser dari '
              '${_formatDate(oldTargetDate)} menjadi '
              '${_formatDate(newTargetDate)} ($_shiftLabel).',
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: 12.0,
              ),
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
              ),
              child: Row(
                children: [
                  Text(
                    _formatDate(oldTargetDate),
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 12.5,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space2,
                    ),
                    child: Icon(
                      LucideIcons.arrowRight,
                      size: 14,
                      color: colors.muted,
                    ),
                  ),
                  Text(
                    _formatDate(newTargetDate),
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),

            if (resumeLabel != null) ...[
              const SizedBox(height: QurafySpacing.space3),
              Row(
                children: [
                  Icon(LucideIcons.bookOpen, size: 14, color: colors.muted),
                  const SizedBox(width: QurafySpacing.space2),
                  Expanded(
                    child: Text(
                      'Lanjut membaca dari $resumeLabel',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: QurafySpacing.space6),

            SizedBox(
              width: double.infinity,
              child: QfButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onStartReading();
                },
                variant: QfButtonVariant.primary,
                size: QfButtonSize.lg,
                label: 'Mulai baca',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
