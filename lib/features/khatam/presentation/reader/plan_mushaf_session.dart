import 'package:flutter/widgets.dart';

import '../../../../core/reader/save_context.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../bloc/today_schedule/today_schedule_bloc.dart';
import '../bloc/today_schedule/today_schedule_event.dart';
import 'khatam_mushaf_session.dart';
import 'khatam_reader_policies.dart';

/// Sesi mushaf untuk **jadwal khatam personal**.
///
/// Menggantikan jalur yang dulu ditulis langsung di `KhatamMushafPage`:
/// `SaveReadingSessionEvent` ke [TodayScheduleBloc] saat menyimpan ayat, dan
/// [KhatamReaderCompletionPolicy] saat menuntaskan target.
///
/// Status UI simpan/complete tetap ditangani halaman lewat `BlocListener` —
/// halaman memang pemilik bloc-nya. Kelas ini hanya memutuskan **ke mana**
/// sesi dikirim, supaya halaman tidak perlu bercabang per endpoint.
class PlanMushafSession implements KhatamMushafSession {
  /// Jadwal yang menerima sesi (`POST /schedules/{id}/sessions`).
  final TodayScheduleBloc bloc;

  /// ID jadwal; kosong berarti halaman tidak menawarkan aksi simpan.
  final String scheduleId;

  /// Bahasa saat sesi dibuka, untuk pesan gagal simpan.
  final String language;

  /// Alur refleksi + emoji milik sesi personal.
  final KhatamReaderCompletionPolicy completion;

  PlanMushafSession({
    required this.bloc,
    required this.scheduleId,
    required this.language,
    required this.completion,
  });

  @override
  bool get canSave => scheduleId.isNotEmpty;

  @override
  Future<void> save(SaveContext context) async {
    if (scheduleId.isEmpty) return;

    bloc.add(
      SaveReadingSessionEvent(
        CreateReadingSessionParams(
          scheduleId: scheduleId,
          startPosition: context.start,
          endPosition: context.end,
          startedAt: context.startedAt,
          endedAt: context.endedAt,
          durationSeconds: context.durationSeconds,
        ),
        language: language,
      ),
    );
  }

  @override
  Future<void> complete(BuildContext context, SaveContext saveContext) {
    return completion.complete(context, saveContext);
  }

  @override
  void dispose() => bloc.close();
}
