import '../../../../core/reader/reader_save_policy.dart';
import '../../../../core/reader/save_context.dart';
import '../../../khatam/domain/repositories/khatam_repository.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_event.dart';

/// Persists a physical (mushaf) reading session by dispatching
/// [SaveReadingSessionEvent] to [TodayScheduleBloc].
///
/// The physical timer page is not a Quran reader, so it does not use
/// [QfReaderShell]; this policy lets it share the same save abstraction as
/// [KhatamReaderSavePolicy] without inheriting the shell's other behaviour.
class PhysicalReaderSavePolicy implements ReaderSavePolicy {
  final TodayScheduleBloc _bloc;
  final String _scheduleId;

  PhysicalReaderSavePolicy(this._bloc, this._scheduleId);

  @override
  bool get shouldPromptOnBack => false; // physical has its own exit dialog

  @override
  Future<void> save(SaveContext context) async {
    if (_scheduleId.isEmpty) return;
    _bloc.add(
      SaveReadingSessionEvent(
        CreateReadingSessionParams(
          scheduleId: _scheduleId,
          startPosition: context.start,
          endPosition: context.end,
          startedAt: context.startedAt,
          endedAt: context.endedAt,
          durationSeconds: context.durationSeconds,
        ),
      ),
    );
  }
}
