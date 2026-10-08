import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/reader/qf_reader_shell.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../khatam/domain/entities/reading_position.dart';
import '../../../khatam/presentation/extensions/reading_position_to_verse_position.dart';
import '../../../khatam/presentation/pages/reading_session_controller.dart';
import '../../domain/entities/verse_position.dart';
import '../../domain/usecases/get_group_slot_reader_range_use_case.dart';
import '../bloc/group_reading_session/group_reading_session_bloc.dart';
import '../bloc/group_reading_session/group_reading_session_state.dart';
import '../reader/group_reader_save_policy.dart';
import '../reader/group_slot_verse_source.dart';

/// Host page for a Khatam Bareng (group/relay) reading session.
///
/// Mirrors [KhatamReaderPage] but targets [GroupReadingSessionBloc] and loads
/// verses from a relay-slot range via [GroupSlotVerseSource]. Group sessions
/// save silently (no back prompt) and have no completion flow — finishing the
/// target simply saves and pops.
class GroupReaderPage extends StatefulWidget {
  final String title;
  final String groupId;
  final String slotId;
  final ReadingPosition startPosition;
  final ReadingPosition? endPosition;
  final bool initialFocusMode;

  const GroupReaderPage({
    super.key,
    required this.title,
    required this.groupId,
    required this.slotId,
    this.startPosition = const ReadingPosition(page: 1, surah: 1, verse: 1),
    this.endPosition,
    this.initialFocusMode = false,
  });

  @override
  State<GroupReaderPage> createState() => _GroupReaderPageState();
}

class _GroupReaderPageState extends State<GroupReaderPage> {
  late final GroupReadingSessionBloc _groupReadingSessionBloc;
  late final ReadingSessionController _session;
  late final FocusLockBloc _focusLockBloc;
  late final GroupReaderSavePolicy _savePolicy;

  @override
  void initState() {
    super.initState();
    _focusLockBloc = context.read<FocusLockBloc>();
    _groupReadingSessionBloc = getIt<GroupReadingSessionBloc>();

    _session = ReadingSessionController(
      scheduleId: widget.slotId,
      startPosition: widget.startPosition,
    );

    _savePolicy = GroupReaderSavePolicy(
      _groupReadingSessionBloc,
      widget.groupId,
      widget.slotId,
    );
  }

  @override
  void dispose() {
    _session.dispose();
    _groupReadingSessionBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _groupReadingSessionBloc,
      child: BlocListener<GroupReadingSessionBloc, GroupReadingSessionState>(
        listener: (context, state) {
          // Loading is intentionally silent for group sessions.
          if (state is GroupReadingSessionSaved) {
            if (context.mounted) context.pop();
          } else if (state is GroupReadingSessionError) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        child: QfReaderShell(
          verseSource: GroupSlotVerseSource(
            params: GetGroupSlotReaderRangeParams(
              start: _toVersePosition(widget.startPosition),
              end: _toVersePosition(widget.endPosition ?? widget.startPosition),
            ),
            title: widget.title,
          ),
          title: widget.title,
          startPosition: widget.startPosition,
          endPosition: widget.endPosition,
          initialFocusMode: widget.initialFocusMode,
          session: _session,
          savePolicy: _savePolicy,
          completionPolicy: null,
          focusLockBloc: _focusLockBloc,
        ),
      ),
    );
  }

  VersePosition _toVersePosition(ReadingPosition position) =>
      toVersePosition(position);
}
