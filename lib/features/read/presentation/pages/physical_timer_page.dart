import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/failure_copy.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/params/physical_route_params.dart';
import '../../../../core/widgets/physical/physical_timer_shell.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_state.dart';
import '../reader/physical_reader_completion_policy.dart';

/// Host page for an individual physical (mushaf) reading session.
///
/// The UI lives in [PhysicalTimerShell]. This page only wires the feature
/// concerns: the [TodayScheduleBloc] state listener (loading / success / error),
/// the individual save & completion policies, and the focus-lock bloc.
///
/// Mirrors `KhatamReaderPage` (which hosts `QfVerseReaderShell`).
class PhysicalTimerPage extends StatelessWidget {
  final PhysicalTimerParams params;

  const PhysicalTimerPage({super.key, required this.params});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<TodayScheduleBloc>()
        ..add(
          LoadTodayScheduleEvent(
            language: context.read<LocaleCubit>().state.code,
          ),
        ),
      child: _IndividualPhysicalTimer(
        params: params,
        focusLockBloc: context.read<FocusLockBloc>(),
      ),
    );
  }
}

class _IndividualPhysicalTimer extends StatefulWidget {
  final PhysicalTimerParams params;
  final FocusLockBloc focusLockBloc;

  const _IndividualPhysicalTimer({
    required this.params,
    required this.focusLockBloc,
  });

  @override
  State<_IndividualPhysicalTimer> createState() =>
      _IndividualPhysicalTimerState();
}

class _IndividualPhysicalTimerState extends State<_IndividualPhysicalTimer> {
  final GlobalKey<PhysicalTimerShellState> _shellKey =
      GlobalKey<PhysicalTimerShellState>();

  late final TodayScheduleBloc _bloc;
  late final PhysicalReaderCompletionPolicy _completionPolicy;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<TodayScheduleBloc>();

    _completionPolicy = PhysicalReaderCompletionPolicy(
      bloc: _bloc,
      params: widget.params,
      onSubmittingStarted: () =>
          _shellKey.currentState?.handleSubmittingStarted(),
    );
  }

  PhysicalTimerSession get _session => PhysicalTimerSession(
    sessionId: widget.params.scheduleId,
    startSurah: widget.params.startSurah,
    startVerse: widget.params.startVerse,
    startPage: widget.params.startPage,
    endSurah: widget.params.endSurah,
    endVerse: widget.params.endVerse,
    endPage: widget.params.endPage,
    juz: widget.params.juz,
    dayNumber: widget.params.dayNumber,
    totalDays: widget.params.totalDays,
    planTitle: widget.params.planTitle,
    targetTitle: widget.params.targetTitle,
    startSurahNameId: widget.params.startSurahNameId,
    startSurahNameArabic: widget.params.startSurahNameArabic,
    endSurahNameId: widget.params.endSurahNameId,
    endSurahNameArabic: widget.params.endSurahNameArabic,
  );

  @override
  Widget build(BuildContext context) {
    return BlocListener<TodayScheduleBloc, TodayScheduleState>(
      listener: (context, state) {
        final shell = _shellKey.currentState;
        if (state is TodayScheduleLoading) {
          if (shell?.isSubmitting ?? false) {
            QfLoadingDialog.show(context);
          }
        } else if (state is TodayScheduleCompleteSuccess) {
          if (shell?.isSubmitting ?? false) {
            QfLoadingDialog.hide(context);
            shell?.handleFinished();
            _completionPolicy.onSessionFinished(context, state.result);
          }
        } else if (state is TodayScheduleError) {
          if (shell?.isSubmitting ?? false) {
            QfLoadingDialog.hide(context);
          }
          shell?.handleFailed();
          QfSnackBar.error(
            context,
            localizedFailureMessage(context, message: state.message),
          );
        }
      },
      child: PhysicalTimerShell.create(
        key: _shellKey,
        session: _session,
        isFocusMode: widget.params.isFocus,
        completionPolicy: _completionPolicy,
        focusLockBloc: widget.focusLockBloc,
        onBack: () => context.pop(),
      ),
    );
  }
}
