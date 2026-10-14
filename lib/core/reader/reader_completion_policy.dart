import 'package:flutter/material.dart';

import 'save_context.dart';

/// Decouples post-save completion UI from the shell.
///
/// Examples: showing [FeelAfterReadOverlay], navigating to a completion page,
/// or opening a reflection sheet for a Khatam Bareng session.
abstract class ReaderCompletionPolicy {
  /// Whether the reader should run a completion flow after saving.
  bool get hasCompletionFlow;

  /// Run the completion UI.
  ///
  /// [saveContext] is the same snapshot that was passed to
  /// [ReaderSavePolicy.save]. [saveResult] is an opaque value the host can
  /// pass through if it needs the result of the save operation.
  Future<void> complete(
    BuildContext context,
    SaveContext saveContext,
    dynamic saveResult,
  );

  /// Called by the shell once the server confirms the session is finished
  /// (e.g. [TodayScheduleCompleteSuccess]) with the emission [result].
  ///
  /// Default is a no-op: policies that need to navigate to a post-session
  /// screen (like the khatam completion page) override this so the shell can
  /// stay free of feature-specific result types.
  void onSessionFinished(BuildContext context, dynamic result) {}
}
