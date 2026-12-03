import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/data/quran_data.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/widgets/sheets/reading_session_formatter.dart';
import '../../../../../core/widgets/sheets/reading_sessions_sheet.dart';

import '../../../../quran/domain/entities/position.dart';
import '../../../../khatam/domain/entities/reading_session.dart';
import '../../../domain/entities/khatam_relay_slot.dart';
import '../../../domain/entities/relay_slot_session_summary.dart';
import '../../../../khatam/domain/usecases/get_reading_sessions_use_case.dart';
import '../../../../khatam/presentation/bloc/reading_sessions/reading_sessions_cubit.dart';
import '../../../../khatam/presentation/bloc/reading_sessions/reading_sessions_state.dart';

export '../../../../../core/widgets/sheets/reading_sessions_sheet.dart'
    show ReadingSessionItem, ReadingSessionSubject, ReadingSessionSummary;

/// Riwayat sesi baca **satu porsi** Khatam Bareng — adapter tipis di atas
/// [ReadingSessionsSheet], widget dan usecase yang sama dengan Khatam personal.
///
/// Perbedaan yang tersisa hanya sumber datanya: usecase menerima
/// [GetReadingSessionsParams.group], sedangkan sheet personal mengirim
/// [GetReadingSessionsParams.personal]. Daftar sesi yang kembali sama-sama
/// `List<ReadingSession>`, jadi pemetaan tampilan pun identik.
class GroupSlotSessionsSheet extends StatelessWidget {
  final String groupId;
  final KhatamRelaySlot slot;

  /// Aksi bawah sheet. Menerima posisi lanjut dari **sesi terakhir** porsi
  /// (`end + 1`), atau `null` bila belum ada sesi berakhir.
  final ValueChanged<Position?>? onContinueReading;

  const GroupSlotSessionsSheet({
    super.key,
    required this.groupId,
    required this.slot,
    this.onContinueReading,
  });

  /// Membuka sheet riwayat untuk satu porsi grup.
  static Future<void> show(
    BuildContext context, {
    required String groupId,
    required KhatamRelaySlot slot,
    ValueChanged<Position?>? onContinueReading,
  }) {
    final subject = ReadingSessionSubject(
      dayNumber: slot.dayNumber,
      title: slot.verseRange,
    );
    final summary = ReadingSessionSummary(
      sessionCount: slot.sessionSummary?.sessionCount ?? 0,
      totalDurationMinutes: slot.sessionSummary?.totalDurationMinutes ?? 0,
      lastReadPositionText: _lastReadText(context, slot.sessionSummary),
    );

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider(
        create: (_) => getIt<ReadingSessionsCubit>()
          ..load(
            GetReadingSessionsParams.group(groupId: groupId, slotId: slot.id),
          ),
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
                        _toItem(context, sessions[i], i + 1),
                    ],
              isLoading: state is ReadingSessionsLoading,
              isFailed: state is ReadingSessionsFailed,
              actionLabel: slot.isDone
                  ? context.l10n.khatamGroupViewReading
                  : context.l10n.khatamGroupContinueReading,
              onAction: onContinueReading == null
                  ? null
                  : () => onContinueReading(_resumeAfterLastSession(sessions)),
            );
          },
        ),
      ),
    );
  }

  /// Posisi lanjut dari **sesi berakhir terakhir** (bukan `slot.resumeFrom`
  /// yang menunjuk ujung terjauh, dan bukan awal porsi/target harian).
  ///
  /// Bila tak ada sesi, hasilnya `null` sehingga pemanggil jatuh ke
  /// `slot.resumeFrom`. Sesi tanpa `endPosition` (atau berakhir di ayat
  /// terakhir surah) juga `null`: posisi lanjutnya harus datang dari server —
  /// menebak `end + 1` di situ menghasilkan surah 0 / ayat di luar surah dan
  /// membuat reader membuka dari awal porsi.
  static Position? _resumeAfterLastSession(List<ReadingSession>? sessions) {
    if (sessions == null || sessions.isEmpty) return null;
    final end = sessions.last.endPosition;
    if (end.surah < 1 || end.surah > quranSurahs.length || end.verse < 1) {
      return null;
    }
    if (end.verse >= quranSurahs[end.surah - 1].totalVerses) return null;
    return Position(
      page: end.page,
      surah: end.surah,
      verse: end.verse + 1,
      juz: end.juz,
      surahNameId: end.surahNameId,
      surahNameArabic: end.surahNameArabic,
    );
  }

  /// Posisi terakhir disentuh; jatuh ke posisi lanjut baca bila kosong (mis.
  /// sesi dibuat tetapi belum ditutup).
  static String? _lastReadText(
    BuildContext context,
    RelaySlotSessionSummary? summary,
  ) {
    final pos = summary?.lastReadPosition ?? summary?.resumePosition;
    if (pos == null) return null;
    return ReadingSessionFormatter.positionText(pos, context: context);
  }

  static ReadingSessionItem _toItem(
    BuildContext context,
    ReadingSession s,
    int number,
  ) {
    return ReadingSessionFormatter.item(
      number: number,
      startedAt: s.startedAt.toLocal(),
      endedAt: s.endedAt.toLocal(),
      durationMinutes: s.durationMinutes,
      start: s.startPosition,
      end: s.endPosition,
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sheet dibuka lewat [show]; kelas ini hanya wadah data → tampilan.
    return ReadingSessionsSheet(
      subject: ReadingSessionSubject(
        dayNumber: slot.dayNumber,
        title: slot.verseRange,
      ),
      summary: ReadingSessionSummary(
        sessionCount: slot.sessionSummary?.sessionCount ?? 0,
        totalDurationMinutes: slot.sessionSummary?.totalDurationMinutes ?? 0,
        lastReadPositionText: _lastReadText(context, slot.sessionSummary),
      ),
      actionLabel: slot.isDone
          ? context.l10n.khatamGroupViewReading
          : context.l10n.khatamGroupContinueReading,
      onAction: onContinueReading == null
          ? null
          : () => onContinueReading!(null),
    );
  }
}
