import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/physical/physical_timer_shell.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../bloc/group_reading_session/group_reading_session_bloc.dart';
import '../bloc/group_reading_session/group_reading_session_state.dart';
import '../reader/group_reader_save_policy.dart';

/// Host page for a Khatam Bareng (group/relay) physical (mushaf) session.
///
/// Mirrors `GroupReaderPage` (app reader) but hosts [PhysicalTimerShell]
/// instead of `QfReaderShell`. Group physical sessions have **no completion
/// flow**: finishing simply saves via [GroupReaderSavePolicy] and pops.
///
/// The UI lives in [PhysicalTimerShell]; this page only wires the feature
/// concerns (the [GroupReadingSessionBloc] listener and the group save policy).
class GroupPhysicalTimerPage extends StatefulWidget {
  final String groupId;
  final String slotId;
  final String title;
  final bool isFocusMode;
  final PhysicalTimerSession session;

  const GroupPhysicalTimerPage({
    super.key,
    required this.groupId,
    required this.slotId,
    required this.title,
    required this.isFocusMode,
    required this.session,
  });

  @override
  State<GroupPhysicalTimerPage> createState() => _GroupPhysicalTimerPageState();
}

class _GroupPhysicalTimerPageState extends State<GroupPhysicalTimerPage> {
  final GlobalKey<PhysicalTimerShellState> _shellKey =
      GlobalKey<PhysicalTimerShellState>();

  late final GroupReadingSessionBloc _bloc;
  late final GroupReaderSavePolicy _savePolicy;
  late final FocusLockBloc _focusLockBloc;

  @override
  void initState() {
    super.initState();
    _focusLockBloc = context.read<FocusLockBloc>();
    _bloc = getIt<GroupReadingSessionBloc>();
    _savePolicy = GroupReaderSavePolicy(_bloc, widget.groupId, widget.slotId);
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocListener<GroupReadingSessionBloc, GroupReadingSessionState>(
        listener: (context, state) {
          if (state is GroupReadingSessionSaved) {
            QfLoadingDialog.hide(context);
            // Shell tidak navigate; host yang pop setelah sesi dibersihkan.
            _shellKey.currentState?.handleFinished();
            if (context.mounted) context.pop();
          } else if (state is GroupReadingSessionError) {
            QfLoadingDialog.hide(context);
            _shellKey.currentState?.handleFailed();
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        child: PhysicalTimerShell(
          key: _shellKey,
          session: widget.session,
          isFocusMode: widget.isFocusMode,
          savePolicy: _savePolicy,
          // Grup tidak lewat endpoint `complete`; shell menyimpan via save
          // policy saat user menekan "Selesai Membaca".
          completionPolicy: null,
          focusLockBloc: _focusLockBloc,
          onBack: () => context.pop(),
        ),
      ),
    );
  }
}
