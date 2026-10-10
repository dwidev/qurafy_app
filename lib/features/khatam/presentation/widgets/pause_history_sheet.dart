import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/plan_pause.dart';
import '../../domain/entities/pause_reason.dart';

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

/// Ikon per alasan, sama seperti yang dipakai chip di `PausePlanSheet`.
const Map<PauseReason, IconData> _reasonIcons = {
  PauseReason.sick: LucideIcons.heartPulse,
  PauseReason.travel: LucideIcons.plane,
  PauseReason.work: LucideIcons.briefcase,
  PauseReason.menstruation: LucideIcons.moon,
  PauseReason.family: LucideIcons.users,
  PauseReason.rest: LucideIcons.batteryLow,
  PauseReason.other: LucideIcons.pencil,
};

/// Lembar riwayat jeda: daftar seluruh jeda pada satu rencana.
///
/// Jeda bukan status, jadi riwayat ini hanya bacaan — tidak ada aksi di sini.
/// Karena itu bentuknya bottom sheet tenang dengan daftar, bukan halaman penuh
/// yang menuntut keputusan.
class PauseHistorySheet extends StatelessWidget {
  final List<PlanPause> pauses;

  const PauseHistorySheet({super.key, required this.pauses});

  static Future<void> show(
    BuildContext context, {
    required List<PlanPause> pauses,
  }) {
    final colors = context.colors;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PauseHistorySheet(pauses: pauses),
    );
  }

  /// Rentang ringkas: bulan/tahun tak diulang bila jedanya dalam bulan sama.
  String _range(PlanPause pause) {
    final start = pause.startDate;
    final end = pause.endDate;
    final sameMonth = start.month == end.month && start.year == end.year;

    if (sameMonth) {
      return '${start.day} – ${end.day} ${_monthNames[end.month - 1]} '
          '${end.year}';
    }

    return '${start.day} ${_monthNames[start.month - 1]} – '
        '${end.day} ${_monthNames[end.month - 1]} ${end.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Terbaru di atas: yang paling relevan dengan keadaan sekarang.
    final ordered = pauses.reversed.toList();

    // Tinggi maksimum dibatasi supaya sheet tidak menutup seluruh layar saat
    // riwayatnya panjang; isinya sendiri yang menggulir.
    final maxHeight = MediaQuery.of(context).size.height * 0.8;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Riwayat jeda',
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 18.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusPill,
                      ),
                    ),
                    child: Text(
                      '${pauses.length} kali',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space1),
              Text(
                'Semua jeda pada rencana ini, terbaru di atas.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),

              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: ordered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: QurafySpacing.space2),
                  itemBuilder: (_, index) =>
                      _buildTile(context, ordered[index]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, PlanPause pause) {
    final colors = context.colors;
    final typography = context.typography;
    final reason = pause.reason;
    final reasonText = pause.reasonDisplay;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _range(pause),
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(
                    QurafySpacing.radiusPill,
                  ),
                ),
                child: Text(
                  '${pause.effectiveShiftDays} hari',
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          // Alasan opsional: jeda tanpa alasan tidak diberi baris kosong.
          if (reasonText != null) ...[
            const SizedBox(height: 5.0),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1.0),
                  child: Icon(
                    reason != null
                        ? _reasonIcons[reason] ?? LucideIcons.circleHelp
                        : LucideIcons.pencil,
                    size: 13.0,
                    color: colors.faint,
                  ),
                ),
                const SizedBox(width: 6.0),
                Expanded(
                  child: Text(
                    reasonText,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 5.0),
          Row(
            children: [
              Icon(LucideIcons.hash, size: 12.0, color: colors.faint),
              const SizedBox(width: 5.0),
              Text(
                'Jeda ke-${pause.sequence}',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
