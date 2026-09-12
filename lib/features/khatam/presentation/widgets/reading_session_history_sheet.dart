import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class ReadingSessionItem {
  final int sessionNumber;
  final String timeRange;
  final int durationMinutes;
  final String startPositionText;
  final String endPositionText;

  const ReadingSessionItem({
    required this.sessionNumber,
    required this.timeRange,
    required this.durationMinutes,
    required this.startPositionText,
    required this.endPositionText,
  });
}

class ReadingSessionHistorySheet extends StatelessWidget {
  final int dayNumber;
  final String scheduleTitle;
  final int totalDurationMinutes;
  final List<ReadingSessionItem> sessions;
  final VoidCallback? onContinueReading;

  const ReadingSessionHistorySheet({
    super.key,
    required this.dayNumber,
    required this.scheduleTitle,
    this.totalDurationMinutes = 18,
    this.sessions = const [
      ReadingSessionItem(
        sessionNumber: 1,
        timeRange: '08:30 – 08:40',
        durationMinutes: 10,
        startPositionText: 'Hal 1 (Al-Fatihah: 1)',
        endPositionText: 'Hal 2 (Al-Baqarah: 10)',
      ),
      ReadingSessionItem(
        sessionNumber: 2,
        timeRange: '12:15 – 12:23',
        durationMinutes: 8,
        startPositionText: 'Hal 3 (Al-Baqarah: 11)',
        endPositionText: 'Hal 4 (Al-Baqarah: 25)',
      ),
    ],
    this.onContinueReading,
  });

  static Future<void> show(
    BuildContext context, {
    required int dayNumber,
    required String scheduleTitle,
    int totalDurationMinutes = 18,
    List<ReadingSessionItem>? sessions,
    VoidCallback? onContinueReading,
  }) {
    final colors = context.colors;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ReadingSessionHistorySheet(
        dayNumber: dayNumber,
        scheduleTitle: scheduleTitle,
        totalDurationMinutes: totalDurationMinutes,
        sessions:
            sessions ??
            const [
              ReadingSessionItem(
                sessionNumber: 1,
                timeRange: '08:30 – 08:40',
                durationMinutes: 10,
                startPositionText: 'Hal 1 (Al-Fatihah: 1)',
                endPositionText: 'Hal 2 (Al-Baqarah: 10)',
              ),
              ReadingSessionItem(
                sessionNumber: 2,
                timeRange: '12:15 – 12:23',
                durationMinutes: 8,
                startPositionText: 'Hal 3 (Al-Baqarah: 11)',
                endPositionText: 'Hal 4 (Al-Baqarah: 25)',
              ),
            ],
        onContinueReading: onContinueReading,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.edge,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Sesi Membaca',
                      style: typography.heading.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hari ke-$dayNumber • $scheduleTitle',
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '${sessions.length} Sesi',
                    style: typography.caption.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Summary Stats Row
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSummaryItem(
                      label: 'TOTAL WAKTU',
                      value: '$totalDurationMinutes Menit',
                      icon: LucideIcons.clock,
                      colors: colors,
                      typography: typography,
                    ),
                  ),
                  Container(width: 1, height: 28, color: colors.edgeSoft),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: _buildSummaryItem(
                        label: 'TERAKHIR DIBACA',
                        value: sessions.isNotEmpty
                            ? sessions.last.endPositionText
                            : '-',
                        icon: LucideIcons.bookOpen,
                        colors: colors,
                        typography: typography,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Session List
            Text(
              'DAFTAR SESI HARI INI',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 8),

            ...sessions.map(
              (session) => _buildSessionTile(session, colors, typography),
            ),

            const SizedBox(height: 16),

            // Action Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  if (onContinueReading != null) {
                    onContinueReading!();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Lanjutkan Membaca',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required String value,
    required IconData icon,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 11, color: colors.muted),
            const SizedBox(width: 4),
            Text(
              label,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: typography.body.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 12.5,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildSessionTile(
    ReadingSessionItem session,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Row(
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
                '#${session.sessionNumber}',
                style: typography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${session.startPositionText} → ${session.endPositionText}',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  session.timeRange,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              '${session.durationMinutes} mnt',
              style: typography.caption.copyWith(
                color: colors.body,
                fontWeight: FontWeight.w600,
                fontSize: 10.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
