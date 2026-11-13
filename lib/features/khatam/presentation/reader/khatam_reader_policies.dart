import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/reader/reader_completion_policy.dart';
import '../../../../core/reader/reader_save_policy.dart';
import '../../../../core/reader/save_context.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/sheets/schedule_completed_sheet.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../domain/entities/complete_schedule_result.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../../domain/usecases/complete_schedule_use_case.dart';
import '../bloc/today_schedule/today_schedule_bloc.dart';
import '../bloc/today_schedule/today_schedule_event.dart';
import '../bloc/today_schedule/today_schedule_state.dart';
import '../../../share_card/presentation/widgets/share_card_data.dart';
import '../widgets/feel_after_read_overlay.dart';

/// Persists an individual (non-group) khatam reading session by dispatching
/// [SaveReadingSessionEvent] to [TodayScheduleBloc].
///
/// The shell calls [save] on app pause / back / finish; this policy stays
/// endpoint-agnostic by only depending on the BLoC abstraction.
class KhatamReaderSavePolicy implements ReaderSavePolicy {
  final TodayScheduleBloc _bloc;
  final String _scheduleId;

  KhatamReaderSavePolicy(this._bloc, this._scheduleId);

  @override
  bool get shouldPromptOnBack => true;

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

/// Runs the post-save completion flow for an individual khatam session:
/// shows [FeelAfterReadOverlay], dispatches [CompleteTodayScheduleEvent] with
/// the selected feeling/reflection, and — when the plan is finished — navigates
/// to the khatam completion page.
///
/// The shell invokes [complete] after the session has been persisted. The
/// loading dialog / error handling for [TodayScheduleBloc] is expected to be
/// wired **outside** the shell by the host page (see [KhatamReaderPage]).
class KhatamReaderCompletionPolicy implements ReaderCompletionPolicy {
  final TodayScheduleBloc _bloc;
  final String _planTitle;
  final String _scheduleId;

  /// Called synchronously inside the overlay when the user selects a feeling.
  /// The host can read this value when handling [TodayScheduleCompleteSuccess]
  /// in order to pop with the selected emoji.
  final void Function(String emoji)? onFeelingSelected;

  /// Called when the completion flow starts submitting (i.e. the loading dialog
  /// is shown). The host can use this to gate its BlocListener / error handling.
  final VoidCallback? onSubmittingStarted;

  KhatamReaderCompletionPolicy({
    required this._bloc,
    required this._planTitle,
    required this._scheduleId,
    this.onFeelingSelected,
    this.onSubmittingStarted,
  });

  @override
  bool get hasCompletionFlow => true;

  @override
  Future<bool> complete(BuildContext context, SaveContext saveContext) async {
    final durationText = saveContext.durationSeconds > 0
        ? _formatDuration(saveContext.durationSeconds)
        : '< 1 mnt';

    final startSurah = saveContext.start.surahNameId.isNotEmpty
        ? saveContext.start.surahNameId
        : 'Al-Qur\'an';
    final startV = saveContext.start.verse;
    final endSurah = saveContext.end.surahNameId.isNotEmpty
        ? saveContext.end.surahNameId
        : startSurah;
    final endV = saveContext.end.verse;
    final surahRangeText = startSurah == endSurah
        ? '$startSurah : $startV - $endV'
        : '$startSurah:$startV - $endSurah:$endV';
    final targetText = 'Sesi baca tuntas';

    var submitted = false;

    await FeelAfterReadOverlay.show(
      context,
      durationText: durationText,
      targetText: targetText,
      surahRangeText: surahRangeText,
      onComplete: (result) {
        submitted = true;
        onFeelingSelected?.call(result.feeling.emoji);
        onSubmittingStarted?.call();
        QfLoadingDialog.show(context);

        _bloc.add(
          CompleteTodayScheduleEvent(
            CompleteScheduleWithReflectionParams(
              scheduleId: _scheduleId,
              endPosition: saveContext.end,
              durationSeconds: saveContext.durationSeconds > 0
                  ? saveContext.durationSeconds
                  : 900,
              feelingEmoji: result.feeling.emoji,
              feelingLabel: result.feeling.label,
              plainReflectionText: result.reflectionText,
            ),
          ),
        );
      },
    );

    return submitted;
  }

  /// Navigates to the khatam completion page (or pops with the emoji) once the
  /// [TodayScheduleBloc] emits [TodayScheduleCompleteSuccess].
  ///
  /// Called by the host's BlocListener — kept here so the navigation logic
  /// stays co-located with the rest of the completion flow.
  void finishSession(
    BuildContext context,
    CompleteScheduleResult result, {
    String? selectedFeelingEmoji,
  }) {
    if (!result.isPlanCompleted) {
      // Jadwal hari ini tuntas: tawarkan berbagi capaiannya dulu, baru tutup
      // pembaca. Khatam penuh punya layar perayaannya sendiri.
      ScheduleCompletedSheet.show(
        context,
        dayNumber: result.progress.dayNumber,
        totalDays: result.progress.totalDays,
        percentCompleted: result.progress.percentCompleted,
        streakDays: result.progress.streak,
        onShare: () {
          context.pushReplacement(
            AppRouter.shareCardSessionPath,
            extra: ShareCardSessionData.fromScheduleDay(
              dayNumber: result.progress.dayNumber,
              totalDays: result.progress.totalDays,
              percentCompleted: result.progress.percentCompleted,
              streakDays: result.progress.streak,
              planName: _planTitle,
            ),
          );
        },
        onDismiss: () => context.pop(selectedFeelingEmoji),
      );
      return;
    }

    AppNavigator.openKhatamCompletion(
      context: context,
      daysDone: result.progress.exactDaysDone,
      totalDays: result.progress.totalDays,
      percentCompleted: result.progress.percentCompleted,
      streakDays: result.progress.streak,
      planTitle: _planTitle,
      replace: true,
    );
  }

  /// App reader ([QfVerseReaderShell]) does not call this hook; the host page
  /// ([KhatamReaderPage]) drives [finishSession] from its own BlocListener.
  /// Kept as a no-op to satisfy the interface.
  @override
  void onSessionFinished(BuildContext context, dynamic result) {}

  String _formatDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }
}
