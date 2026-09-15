import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/reading_position.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../bloc/today_schedule/today_schedule_bloc.dart';
import '../bloc/today_schedule/today_schedule_event.dart';

/// Owns the lifecycle of a single reading session: the elapsed-time timer,
/// the current/start [ReadingPosition], the progress fraction, and
/// persisting the session via [TodayScheduleBloc].
///
/// Extends [ChangeNotifier] so a widget can simply do
/// `session.addListener(() => setState(() {}))` to stay in sync, or be
/// wrapped in a `ListenableBuilder` / `AnimatedBuilder`.
class ReadingSessionController extends ChangeNotifier {
  ReadingSessionController({
    required this.todayScheduleBloc,
    required this.scheduleId,
    required ReadingPosition startPosition,
  }) : _startPosition = startPosition,
       _currentPosition = startPosition;

  final TodayScheduleBloc todayScheduleBloc;
  final String? scheduleId;

  ReadingPosition _startPosition;
  ReadingPosition _currentPosition;
  double _progressFraction = 0.0;
  bool _isStarted = false;
  int _secondsElapsed = 0;
  Timer? _timer;
  bool _disposed = false;

  ReadingPosition get startPosition => _startPosition;
  ReadingPosition get currentPosition => _currentPosition;
  double get progressFraction => _progressFraction;
  bool get isStarted => _isStarted;
  int get secondsElapsed => _secondsElapsed;

  /// Whether the reader has moved past the starting point in any meaningful
  /// way (different verse/surah, or more than 5% progress).
  bool get hasProgress =>
      _currentPosition.verse != _startPosition.verse ||
      _currentPosition.surah != _startPosition.surah ||
      _progressFraction > 0.05;

  /// Whether the session is "worth" saving/prompting about.
  bool get isEligibleToSave => _secondsElapsed >= 15 || hasProgress;

  /// Marks the session as started from [initialPosition] /
  /// [initialProgress] and kicks off the elapsed-time timer.
  void start(ReadingPosition initialPosition, double initialProgress) {
    _isStarted = true;
    _startPosition = initialPosition;
    _currentPosition = initialPosition;
    _progressFraction = initialProgress;
    _startTimer();
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _secondsElapsed++;
      notifyListeners();
    });
  }

  /// Applies a new active position/progress (typically from
  /// [VerseScrollTracker.evaluate] or an auto-scroll completion).
  void updatePosition(ReadingPosition position, double progress) {
    _currentPosition = position;
    _progressFraction = progress;
    notifyListeners();
  }

  /// Persists the session to the schedule, unless [force] is false and the
  /// session is too short / has no progress to be worth saving.
  void saveSilently({bool force = false}) {
    final id = scheduleId;
    if (id == null || id.isEmpty) return;
    if (!force && _secondsElapsed < 15 && !hasProgress) return;

    final now = DateTime.now();
    final startedAt = now.subtract(Duration(seconds: _secondsElapsed));

    todayScheduleBloc.add(
      SaveReadingSessionEvent(
        CreateReadingSessionParams(
          scheduleId: id,
          startPosition: _startPosition,
          endPosition: _currentPosition,
          startedAt: startedAt,
          endedAt: now,
          durationSeconds: _secondsElapsed,
        ),
      ),
    );
  }

  /// Elapsed time formatted as `mm:ss`.
  String get formattedTimer {
    final minutes = (_secondsElapsed ~/ 60).toString().padLeft(2, '0');
    final seconds = (_secondsElapsed % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
