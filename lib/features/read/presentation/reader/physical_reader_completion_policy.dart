import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/reader/reader_completion_policy.dart';
import '../../../../core/reader/save_context.dart';
import '../../../../core/router/app_navigator.dart';
import '../../../../core/router/params/physical_route_params.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../khatam/domain/entities/reading_source.dart';
import '../../../khatam/domain/entities/complete_schedule_result.dart';
import '../../../quran/domain/entities/position.dart';
import '../../../khatam/domain/usecases/complete_schedule_use_case.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import '../../../khatam/presentation/reader/khatam_schedule_completion.dart';
import '../../../khatam/presentation/widgets/feel_after_read_overlay.dart';
import '../../../milestone/presentation/milestone_unlock_presenter.dart';
import '../../../share_card/domain/entities/share_card_session_reference.dart';

/// Runs the post-save completion flow for a physical (mushaf) reading session:
/// shows [FeelAfterReadOverlay], dispatches [CompleteTodayScheduleEvent] with
/// the selected feeling/reflection, and — when the plan is finished — navigates
/// to the khatam completion page.
///
/// This mirrors [KhatamReaderCompletionPolicy] but uses physical-specific text
/// and the target end position stored in [PhysicalTimerParams].
class PhysicalReaderCompletionPolicy implements ReaderCompletionPolicy {
  /// Called synchronously when the user selects a feeling.
  /// The host page can read this value when handling [TodayScheduleCompleteSuccess]
  /// in order to pop with the selected emoji.
  final void Function(String emoji)? onFeelingSelected;

  /// Called when the completion flow starts submitting (i.e. the loading dialog
  /// is shown). The host page can use this to gate its BlocListener / error handling.
  final VoidCallback? onSubmittingStarted;

  PhysicalReaderCompletionPolicy({
    required this.bloc,
    required this.params,
    this.onFeelingSelected,
    this.onSubmittingStarted,
  });

  final TodayScheduleBloc bloc;
  final PhysicalTimerParams params;

  /// Emoji of the feeling the user selected in [FeelAfterReadOverlay]. Set by
  /// [complete] via [onFeelingSelected]; read back in [onSessionFinished] so the
  /// shell never has to know about the overlay result.
  String? _selectedFeelingEmoji;

  @override
  bool get hasCompletionFlow => true;

  @override
  Future<bool> complete(BuildContext context, SaveContext saveContext) async {
    final l10n = context.l10n;
    final durationText = saveContext.durationSeconds > 0
        ? _formatDuration(saveContext.durationSeconds)
        : l10n.readLessThanOneMinute;

    final targetText = l10n.readPhysicalMushafPage(params.endPage);
    final surahRangeText = params.targetTitle;

    var submitted = false;

    await FeelAfterReadOverlay.show(
      context,
      durationText: durationText,
      targetText: targetText,
      surahRangeText: surahRangeText,
      onComplete: (result) {
        submitted = true;
        _selectedFeelingEmoji = result.feeling.emoji;
        onFeelingSelected?.call(result.feeling.emoji);
        onSubmittingStarted?.call();
        QfLoadingDialog.show(context);

        bloc.add(
          CompleteTodayScheduleEvent(
            CompleteScheduleWithReflectionParams(
              scheduleId: params.scheduleId,
              endPosition: Position(
                page: params.endPage,
                surah: params.endSurah,
                verse: params.endVerse,
                juz: params.juz,
                surahNameId: params.endSurahNameId,
                surahNameArabic: params.endSurahNameArabic,
              ),
              durationSeconds: saveContext.durationSeconds > 0
                  ? saveContext.durationSeconds
                  : 60,
              feelingEmoji: result.feeling.emoji,
              feelingLabel: result.feeling.label,
              plainReflectionText: result.reflectionText,
              readingSource: ReadingSource.physical,
            ),
            language: context.read<LocaleCubit>().state.code,
          ),
        );
      },
    );

    return submitted;
  }

  /// Navigates to the khatam completion page (or pops with the emoji) once the
  /// [TodayScheduleBloc] emits [TodayScheduleCompleteSuccess].
  ///
  /// Jadwal hari yang tuntas hanya mengembalikan emoji perasaan ke halaman plan;
  /// halaman itulah yang menampilkan hujan emoji beserta tawaran berbagi, jadi
  /// tidak ada dialog berbagi kedua di sini.
  ///
  /// Called by the host's BlocListener — kept here so the navigation logic
  /// stays co-located with the rest of the completion flow.
  ///
  /// Lencana baru ikut dipulangkan lewat [KhatamScheduleCompletion.milestone]
  /// supaya trophy muncul setelah overlay "Alhamdulillah" di halaman plan
  /// ditutup. Saat plan tuntas penuh, halaman plan dilewati, jadi lencana
  /// ditampilkan lebih dulu sebelum pindah ke layar khatam tuntas.
  Future<void> finishSession(
    BuildContext context,
    CompleteScheduleResult result, {
    String? selectedFeelingEmoji,
    required String planTitle,
  }) async {
    if (!result.isPlanCompleted) {
      context.pop(
        KhatamScheduleCompletion(
          emoji: selectedFeelingEmoji,
          reference: ShareCardScheduleReference(params.scheduleId),
          milestone: result.milestone,
        ),
      );
      return;
    }

    await MilestoneUnlockPresenter.present(context, result.milestone);
    if (!context.mounted) return;

    AppNavigator.openKhatamCompletion(
      context: context,
      daysDone: result.progress.exactDaysDone,
      totalDays: result.progress.totalDays,
      percentCompleted: result.progress.percentCompleted,
      streakDays: result.progress.streak,
      planTitle: planTitle,
      replace: true,
    );
  }

  /// Shell hook: the shell calls this on [TodayScheduleCompleteSuccess]. Uses
  /// the emoji captured in [complete] and the plan title from [params], so the
  /// shell never needs to cast to this concrete policy type.
  @override
  void onSessionFinished(BuildContext context, dynamic result) {
    if (result is! CompleteScheduleResult) return;
    finishSession(
      context,
      result,
      selectedFeelingEmoji: _selectedFeelingEmoji,
      planTitle: params.planTitle,
    );
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }
}
