import '../../../../core/reader/reader_save_policy.dart';
import '../../../../core/reader/save_context.dart';
import '../../../khatam/presentation/extensions/reading_position_to_verse_position.dart';
import '../../../khatam/domain/entities/reading_source.dart';
import '../../domain/repositories/khatam_group_repository.dart';
import '../bloc/group_reading_session/group_reading_session_bloc.dart';
import '../bloc/group_reading_session/group_reading_session_event.dart';

/// Persists a Khatam Bareng (group/relay slot) reading session by dispatching
/// [SaveGroupReadingSessionEvent] to [GroupReadingSessionBloc].
///
/// Group sessions save silently — no back confirmation prompt.
class GroupReaderSavePolicy implements ReaderSavePolicy {
  final GroupReadingSessionBloc _bloc;
  final String _groupId;
  final String _slotId;

  /// `app` untuk reader digital, `physical` untuk sesi timer mushaf fisik
  /// (`docs/api-contract.md` §3.20.20).
  final ReadingSource readingSource;

  GroupReaderSavePolicy(
    this._bloc,
    this._groupId,
    this._slotId, {
    this.readingSource = ReadingSource.app,
  });

  @override
  bool get shouldPromptOnBack => false;

  @override
  Future<void> save(SaveContext context) async {
    if (_groupId.isEmpty || _slotId.isEmpty) return;

    _bloc.add(
      SaveGroupReadingSessionEvent(
        CreateGroupReadingSessionParams(
          groupId: _groupId,
          slotId: _slotId,
          start: toVersePosition(context.start),
          end: toVersePosition(context.end),
          startedAt: context.startedAt,
          endedAt: context.endedAt,
          durationSeconds: context.durationSeconds,
          readingSource: readingSource,
        ),
      ),
    );
  }
}
