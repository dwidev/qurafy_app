import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';

/// Immutable snapshot of a reading session at the moment it is saved.
///
/// Passed to [ReaderSavePolicy.save] and [ReaderCompletionPolicy.complete] so
/// the shell does not need to know which repository or BLoC consumes it.
class SaveContext {
  final ReadingPosition start;
  final ReadingPosition end;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;

  SaveContext({
    required this.start,
    required this.end,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
  });
}
