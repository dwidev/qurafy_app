import 'save_context.dart';

/// Decouples persistence of a reading session from the shell UI.
///
/// The shell calls [save] on app pause / back / finish. The implementation is
/// free to dispatch a `TodayScheduleBloc` event, a `GroupReadingSessionBloc`
/// event, or anything else — the shell never imports those blocs directly.
abstract class ReaderSavePolicy {
  /// Whether to show a confirmation / save prompt when user presses back.
  ///
  /// Reserved for hosts that want the shell (or themselves) to gate the back
  /// navigation behind a "save before leaving?" dialog.
  bool get shouldPromptOnBack;

  /// Persist the session described by [context].
  ///
  /// Called on app pause/inactive, on explicit back, and on finish. Should be
  /// idempotent and safe to call multiple times within the same session.
  Future<void> save(SaveContext context);
}
