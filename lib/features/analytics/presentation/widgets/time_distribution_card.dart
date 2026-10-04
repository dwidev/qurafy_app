import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/analytics_speed_insight.dart';

class TimeDistributionCard extends StatelessWidget {
  final double averageMinutesPerPage;
  final String primeTimeWindow;
  final TimeDistribution timeDistribution;

  const TimeDistributionCard({
    super.key,
    required this.averageMinutesPerPage,
    required this.primeTimeWindow,
    required this.timeDistribution,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final slots = [
      _TimeSlot(label: 'Subuh', minutes: timeDistribution.subuh),
      _TimeSlot(label: 'Dhuha', minutes: timeDistribution.dhuha),
      _TimeSlot(label: 'Dzuhur', minutes: timeDistribution.dzuhur),
      _TimeSlot(label: 'Ashar', minutes: timeDistribution.ashar),
      _TimeSlot(label: 'Maghrib', minutes: timeDistribution.maghrib),
      _TimeSlot(label: 'Isya', minutes: timeDistribution.isya),
      _TimeSlot(label: 'Malam', minutes: timeDistribution.night),
    ];

    final totalMinutes = slots.fold(0, (sum, s) => sum + s.minutes);
    final peakMinutes = slots.fold(
      0,
      (max, s) => s.minutes > max ? s.minutes : max,
    );

    final hasSpeedData = averageMinutesPerPage > 0;
    final speedText = hasSpeedData
        ? '$averageMinutesPerPage mnt / hal'
        : 'Belum ada data';
    final hasPrimeTime =
        primeTimeWindow.trim().isNotEmpty && primeTimeWindow.trim() != '-';
    final primeTimeText = hasPrimeTime ? primeTimeWindow : 'Belum cukup sesi';

    return Container(
      padding: QurafySpacing.all4,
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.timer, size: 14, color: colors.muted),
                        const SizedBox(width: 6),
                        Text(
                          'KECEPATAN',
                          style: typo.caption.copyWith(
                            color: colors.faint,
                            fontSize: 10.0,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      speedText,
                      style: typo.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: hasSpeedData ? colors.ink : colors.muted,
                        fontSize: hasSpeedData ? 14.0 : 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 32, color: colors.edgeSoft),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.sunrise,
                            size: 14,
                            color: colors.muted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'WAKTU UTAMA',
                            style: typo.caption.copyWith(
                              color: colors.faint,
                              fontSize: 10.0,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        primeTimeText,
                        style: typo.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: hasPrimeTime ? colors.ink : colors.muted,
                          fontSize: hasPrimeTime ? 14.0 : 12.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (totalMinutes > 0) ...[
            const SizedBox(height: QurafySpacing.space4),
            Divider(color: colors.edgeSoft, height: 1),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'DISTRIBUSI WAKTU TILAWAH',
              style: typo.caption.copyWith(
                color: colors.faint,
                fontWeight: FontWeight.bold,
                fontSize: 10.5,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            ...slots.map(
              (slot) => _buildRow(
                slot: slot,
                totalMinutes: totalMinutes,
                peakMinutes: peakMinutes,
                colors: colors,
                typo: typo,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow({
    required _TimeSlot slot,
    required int totalMinutes,
    required int peakMinutes,
    required dynamic colors,
    required dynamic typo,
  }) {
    final ratio = totalMinutes > 0 ? slot.minutes / totalMinutes : 0.0;
    final pct = (ratio * 100).round();
    final isPeak = slot.minutes == peakMinutes && peakMinutes > 0;
    final showGreen = pct > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(
              slot.label,
              style: typo.caption.copyWith(
                color: isPeak ? colors.ink : colors.muted,
                fontWeight: isPeak ? FontWeight.bold : FontWeight.w500,
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: Stack(
                  children: [
                    Container(color: colors.edgeSoft),
                    if (showGreen)
                      FractionallySizedBox(
                        widthFactor: ratio.clamp(0.02, 1.0),
                        child: Container(color: colors.chart),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 32,
            child: Text(
              '$pct%',
              textAlign: TextAlign.right,
              style: typo.caption.copyWith(
                color: isPeak ? colors.ink : colors.muted,
                fontWeight: isPeak ? FontWeight.bold : FontWeight.w600,
                fontSize: 11.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeSlot {
  final String label;
  final int minutes;

  const _TimeSlot({required this.label, required this.minutes});
}
