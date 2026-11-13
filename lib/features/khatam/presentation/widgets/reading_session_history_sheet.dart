import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../share_card/presentation/widgets/share_card_data.dart';
import '../../../../core/widgets/sheets/reading_session_formatter.dart';
import '../../../../core/widgets/sheets/reading_sessions_sheet.dart';
import '../../domain/entities/reading_session.dart';
import '../../domain/usecases/get_reading_sessions_use_case.dart';
import '../bloc/reading_sessions/reading_sessions_cubit.dart';
import '../bloc/reading_sessions/reading_sessions_state.dart';

export '../../../../core/widgets/sheets/reading_sessions_sheet.dart'
    show ReadingSessionItem, ReadingSessionSubject, ReadingSessionSummary;

/// Riwayat sesi baca **Khatam personal** — adapter tipis di atas
/// [ReadingSessionsSheet] yang dipakai bersama Khatam Bareng.
///
/// Tugasnya hanya tiga, dan tak satu pun memanggil use case langsung:
/// 1. minta data lewat [ReadingSessionsCubit] (dimiliki sheet ini),
/// 2. petakan `ReadingSession` → [ReadingSessionItem] dengan
///    [ReadingSessionFormatter], lalu
/// 3. serahkan seluruh tampilan ke [ReadingSessionsSheet].
///
/// Cubit lokal membuat sheet bisa dibuka dari Home maupun layar Rencana tanpa
/// bergantung pada BLoC halaman mana pun. Karena bentuk UI, spasi, dan teksnya
/// berasal dari widget bersama, sheet ini dan versi grup tidak bisa lagi
/// menyimpang satu sama lain.
class ReadingSessionHistorySheet extends StatelessWidget {
  /// Jadwal yang riwayatnya ditampilkan.
  final String scheduleId;

  final ReadingSessionSubject subject;

  /// Ringkasan dari kartu (`sessionSummary`) — tampil sebelum jaringan menjawab.
  final ReadingSessionSummary summary;

  final VoidCallback? onContinueReading;

  const ReadingSessionHistorySheet({
    super.key,
    required this.scheduleId,
    required this.subject,
    required this.summary,
    this.onContinueReading,
  });

  /// Membuka sheet riwayat untuk satu jadwal. Pemanggil cukup menyediakan data
  /// yang sudah ada di kartu; daftar rinci dimuat sheet sendiri.
  static Future<void> show(
    BuildContext context, {
    required String scheduleId,
    required int dayNumber,
    required String scheduleTitle,
    required int sessionCount,
    required int totalDurationMinutes,
    String? lastReadPositionText,
    VoidCallback? onContinueReading,
  }) {
    final summary = ReadingSessionSummary(
      sessionCount: sessionCount,
      totalDurationMinutes: totalDurationMinutes,
      lastReadPositionText: lastReadPositionText,
    );
    final subject = ReadingSessionSubject(
      dayNumber: dayNumber,
      title: scheduleTitle,
    );

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider(
        create: (_) =>
            getIt<ReadingSessionsCubit>()
              ..load(GetReadingSessionsParams.personal(scheduleId: scheduleId)),
        child: BlocBuilder<ReadingSessionsCubit, ReadingSessionsState>(
          builder: (context, state) {
            final sessions = state is ReadingSessionsLoaded
                ? state.sessions
                : null;

            return ReadingSessionsSheet(
              subject: subject,
              summary: summary,
              sessions: sessions == null
                  ? null
                  : [
                      for (var i = 0; i < sessions.length; i++)
                        _toItem(context, sessions[i], i + 1, subject.dayNumber),
                    ],
              isLoading: state is ReadingSessionsLoading,
              isFailed: state is ReadingSessionsFailed,
              actionLabel: 'Lanjutkan Membaca',
              onAction: onContinueReading,
            );
          },
        ),
      ),
    );
  }

  static ReadingSessionItem _toItem(
    BuildContext context,
    ReadingSession s,
    int number,
    int dayNumber,
  ) {
    final end = s.endPosition;
    final item = ReadingSessionFormatter.item(
      number: number,
      startedAt: s.startedAt.toLocal(),
      endedAt: s.endedAt.toLocal(),
      durationMinutes: s.durationMinutes,
      start: s.startPosition,
      end: end,
    );

    return ReadingSessionItem(
      sessionNumber: item.sessionNumber,
      timeRange: item.timeRange,
      durationMinutes: item.durationMinutes,
      startPositionText: item.startPositionText,
      endPositionText: item.endPositionText,
      onShare: () => context.push(
        AppRouter.shareCardSessionPath,
        extra: ShareCardSessionData.fromSession(
          minutes: s.durationMinutes,
          pages: (end.page - s.startPosition.page).abs() + 1,
          surahName: end.surahNameId,
          surahNameArabic: end.surahNameArabic,
          surahNumber: '${end.surah}',
          verseLabel: '${end.verse}',
          positionLabel: '${end.surahNameId} · ${end.surah}:${end.verse}',
          sessionRange:
              '${s.startPosition.surahNameId} '
              '${s.startPosition.surah}:${s.startPosition.verse} → '
              '${end.surahNameId} ${end.surah}:${end.verse}',
          dayNumber: dayNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sheet dibuka lewat [show]; kelas ini hanya wadah data → tampilan.
    return ReadingSessionsSheet(
      subject: subject,
      summary: summary,
      actionLabel: 'Lanjutkan Membaca',
      onAction: onContinueReading,
    );
  }
}
