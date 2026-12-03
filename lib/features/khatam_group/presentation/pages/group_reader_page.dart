import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/reader/reading_session_start_time.dart';
import '../../../../core/reader/save_context.dart';
import '../../../../core/widgets/reader/qf_verse_reader_shell.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../quran/domain/entities/position.dart';
import '../../../khatam/presentation/pages/reading_session_controller.dart';
import '../../../khatam/presentation/widgets/save_session_dialog.dart';
import '../../domain/usecases/get_group_relay_slot_verses_use_case.dart';
import '../bloc/group_reading_session/group_reading_session_bloc.dart';
import '../bloc/group_reading_session/group_reading_session_state.dart';
import '../reader/group_reader_save_policy.dart';
import '../reader/group_relay_slot_verse_source.dart';
import '../l10n/khatam_group_labels.dart';

/// Host page for a Khatam Bareng (group/relay) reading session.
///
/// Mirrors [KhatamReaderPage] but targets [GroupReadingSessionBloc] and loads
/// verses from a relay-slot range via [GroupRelaySlotVerseSource]. Group sessions
/// show a save confirmation dialog on back and have no completion flow —
/// finishing the target simply saves and pops.
class GroupReaderPage extends StatefulWidget {
  final String title;
  final String groupId;
  final String slotId;
  final Position startPosition;
  final Position? endPosition;
  final bool initialFocusMode;

  /// `true` bila porsi ini milik pemanggil **dan** sudah punya sesi baca
  /// sebelumnya (`RelaySlot.resumeFrom` ada, §3.20.0). Membuat reader membuka
  /// di posisi lanjutan dan memberi label "Lanjutkan Sesi Membaca?".
  final bool hasResume;

  const GroupReaderPage({
    super.key,
    required this.title,
    required this.groupId,
    required this.slotId,
    this.startPosition = const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    this.endPosition,
    this.initialFocusMode = false,
    this.hasResume = false,
  });

  @override
  State<GroupReaderPage> createState() => _GroupReaderPageState();
}

class _GroupReaderPageState extends State<GroupReaderPage> {
  late final GroupReadingSessionBloc _groupReadingSessionBloc;
  late final ReadingSessionController _session;
  late final FocusLockBloc _focusLockBloc;
  late final GroupReaderSavePolicy _savePolicy;

  /// Jam dinding saat halaman ini hidup — batas bawah jam mulai sesi, supaya
  /// jam perangkat yang mundur tak menggeser sesi ke hari yang salah
  /// (`docs/api-contract.md` §3.20.20). Berlaku juga untuk sesi grup di
  /// §3.20.20 yang direncanakan ikut memperketat `startedAt`.
  late final DateTime _openedAt;

  @override
  void initState() {
    super.initState();
    _openedAt = DateTime.now();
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

  Future<void> _onBack(BuildContext context) async {
    if (!_session.isEligibleToSave) {
      if (context.mounted) context.pop();
      return;
    }

    final currentSurahName = _session.currentPosition.surahNameId;

    final confirmed = await SaveSessionDialog.show(
      context,
      session: _session,
      currentSurahName: currentSurahName,
    );

    if (confirmed && context.mounted) {
      await _savePolicy.save(
        ReadingSessionStartTime.build(
          now: DateTime.now(),
          secondsElapsed: _session.secondsElapsed,
          earliestPossible: _openedAt,
          assemble: (startedAt, endedAt) => SaveContext(
            start: _session.startPosition,
            end: _session.currentPosition,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: _session.secondsElapsed,
          ),
        ),
      );
      _session.saveSilently(force: true);
      if (context.mounted) context.pop();
    }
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
            QfSnackBar.error(
              context,
              localizedKhatamGroupError(
                context.l10n,
                state.code,
                state.message,
              ),
            );
          }
        },
        child: QfVerseReaderShell.create(
          verseSource: GroupRelaySlotVerseSource(
            params: GetGroupRelaySlotVersesParams(
              groupId: widget.groupId,
              slotId: widget.slotId,
            ),
            title: widget.title,
          ),
          title: widget.title,
          startPosition: widget.startPosition,
          isResuming: widget.hasResume,
          endPosition: widget.endPosition,
          initialFocusMode: widget.initialFocusMode,
          session: _session,
          savePolicy: _savePolicy,
          completionPolicy: null,
          focusLockBloc: _focusLockBloc,
          onBack: () => _onBack(context),
        ),
      ),
    );
  }
}
