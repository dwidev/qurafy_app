import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/reading_session.dart';
import '../../domain/usecases/get_schedule_sessions_use_case.dart';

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

class ReadingSessionHistorySheet extends StatefulWidget {
  final String? scheduleId;
  final int dayNumber;
  final String scheduleTitle;
  final int totalDurationMinutes;
  final List<ReadingSessionItem>? initialSessions;
  final VoidCallback? onContinueReading;

  const ReadingSessionHistorySheet({
    super.key,
    this.scheduleId,
    required this.dayNumber,
    required this.scheduleTitle,
    this.totalDurationMinutes = 0,
    this.initialSessions,
    this.onContinueReading,
  });

  static Future<void> show(
    BuildContext context, {
    String? scheduleId,
    required int dayNumber,
    required String scheduleTitle,
    int totalDurationMinutes = 0,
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
        scheduleId: scheduleId,
        dayNumber: dayNumber,
        scheduleTitle: scheduleTitle,
        totalDurationMinutes: totalDurationMinutes,
        initialSessions: sessions,
        onContinueReading: onContinueReading,
      ),
    );
  }

  @override
  State<ReadingSessionHistorySheet> createState() =>
      _ReadingSessionHistorySheetState();
}

class _ReadingSessionHistorySheetState
    extends State<ReadingSessionHistorySheet> {
  late List<ReadingSessionItem> _sessions;
  late int _totalDurationMinutes;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _totalDurationMinutes = widget.totalDurationMinutes;
    _sessions = widget.initialSessions ?? const [];

    if (widget.scheduleId != null && widget.scheduleId!.isNotEmpty) {
      _fetchRemoteSessions();
    }
  }

  Future<void> _fetchRemoteSessions() async {
    setState(() {
      _isLoading = true;
    });

    final useCase = getIt<GetScheduleSessionsUseCase>();
    final result = await useCase(widget.scheduleId!);

    if (!mounted) return;

    result.fold(
      (_) {
        setState(() {
          _isLoading = false;
        });
      },
      (remoteSessions) {
        if (remoteSessions.isNotEmpty) {
          final mapped = remoteSessions.map(_mapToSessionItem).toList();
          final totalMins =
              (remoteSessions.fold<int>(
                        0,
                        (sum, s) => sum + s.durationSeconds,
                      ) /
                      60)
                  .ceil();

          setState(() {
            _sessions = mapped;
            _totalDurationMinutes = totalMins;
            _isLoading = false;
          });
        } else {
          setState(() {
            _isLoading = false;
          });
        }
      },
    );
  }

  ReadingSessionItem _mapToSessionItem(ReadingSession s) {
    final startHour = s.startedAt.toLocal().hour.toString().padLeft(2, '0');
    final startMin = s.startedAt.toLocal().minute.toString().padLeft(2, '0');
    final endHour = s.endedAt.toLocal().hour.toString().padLeft(2, '0');
    final endMin = s.endedAt.toLocal().minute.toString().padLeft(2, '0');

    final startSurahName = s.startPosition.surahNameId.isNotEmpty
        ? s.startPosition.surahNameId
        : 'Ayat';
    final endSurahName = s.endPosition.surahNameId.isNotEmpty
        ? s.endPosition.surahNameId
        : 'Ayat';
    final startPos =
        'Hal ${s.startPosition.page} ($startSurahName: ${s.startPosition.verse})';
    final endPos =
        'Hal ${s.endPosition.page} ($endSurahName: ${s.endPosition.verse})';

    return ReadingSessionItem(
      sessionNumber: s.sessionNumber,
      timeRange: '$startHour:$startMin – $endHour:$endMin',
      durationMinutes: s.durationMinutes,
      startPositionText: startPos,
      endPositionText: endPos,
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
                        fontSize: 18.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hari ke-${widget.dayNumber} • ${widget.scheduleTitle}',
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
                    '${_sessions.length} Sesi',
                    style: typography.caption.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 11.0,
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
                      value: '$_totalDurationMinutes Menit',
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
                        value: _sessions.isNotEmpty
                            ? _sessions.last.endPositionText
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
                fontSize: 10.0,
              ),
            ),
            const SizedBox(height: 8),

            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (_sessions.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Belum ada sesi membaca untuk jadwal ini.',
                    style: typography.body.copyWith(
                      color: colors.muted,
                      fontSize: 13.0,
                    ),
                  ),
                ),
              )
            else
              ..._sessions.map(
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
                  if (widget.onContinueReading != null) {
                    widget.onContinueReading!();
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
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.0),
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
                  fontSize: 11.0,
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
                    fontSize: 11.0,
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
