import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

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

/// Banner keadaan jeda, dipakai di Dashboard, Plan Detail, dan Reader.
///
/// Dua keadaan yang harus terlihat berbeda: sedang dijeda, dan masa jeda yang
/// sudah lewat tetapi belum dilanjutkan. Warnanya sengaja netral — hari jeda
/// bukan hari gagal, jadi tidak ada merah dan tidak ada hitungan yang
/// menyalahkan pengguna.
class PauseStatusBanner extends StatelessWidget {
  final DateTime pausedUntil;
  final DateTime projectedTargetDate;
  final VoidCallback onResume;

  /// Perpanjang jeda hanya masuk akal saat jeda masih berjalan.
  final VoidCallback? onExtend;

  const PauseStatusBanner({
    super.key,
    required this.pausedUntil,
    required this.projectedTargetDate,
    required this.onResume,
    this.onExtend,
  });

  bool get _isPauseOver {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final until = DateTime(
      pausedUntil.year,
      pausedUntil.month,
      pausedUntil.day,
    );
    return until.isBefore(today);
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final title = _isPauseOver
        ? 'Masa jeda sudah selesai'
        : 'Perjalananmu dijeda sampai ${_formatDate(pausedUntil)}';
    final subtitle = _isPauseOver
        ? 'Lanjut kapan saja — target khatammu bergeser ke '
              '${_formatDate(projectedTargetDate)}'
        : 'Target khatam bergeser ke ${_formatDate(projectedTargetDate)}';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: QurafySpacing.space3),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2024) : colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edge, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _isPauseOver ? LucideIcons.circlePlay : LucideIcons.pause,
                  color: colors.muted,
                  size: 18,
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            children: [
              if (onExtend != null && !_isPauseOver) ...[
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: onExtend,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.muted,
                        padding: const EdgeInsets.symmetric(
                          horizontal: QurafySpacing.space2,
                        ),
                        minimumSize: const Size(0, 32),
                      ),
                      child: Text(
                        'Perpanjang jeda',
                        style: typography.caption.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              TextButton(
                onPressed: onResume,
                style: TextButton.styleFrom(
                  foregroundColor: colors.accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space2,
                  ),
                  minimumSize: const Size(0, 32),
                ),
                child: Text(
                  _isPauseOver ? 'Lanjut' : 'Lanjut sekarang',
                  style: typography.caption.copyWith(
                    fontWeight: FontWeight.bold,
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
