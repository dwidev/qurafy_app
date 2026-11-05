import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/reader/reading_session_start_time.dart';
import '../../../quran/domain/entities/position.dart';

/// Owns the lifecycle of a single reading session: the elapsed-time timer,
/// the current/start [Position], the progress fraction, and persisting
/// the session via the [onSave] callback supplied by the host page.
///
/// The controller is **endpoint-agnostic**: it does not know whether the
/// session is being saved to the individual khatam plan endpoint or to the
/// Khatam Bareng (group) endpoint. The host page ([KhatamReaderPage]) supplies
/// an [onSave] callback that dispatches the appropriate BLoC event for the
/// current context (individual vs. group).
///
/// Extends [ChangeNotifier] so a widget can simply do
/// `session.addListener(() => setState(() {}))` to stay in sync, or be
/// wrapped in a `ListenableBuilder` / `AnimatedBuilder`.
class ReadingSessionController extends ChangeNotifier {
  static const int maxSessionsPerSchedule = 30;
  static const int minSessionSeconds = 60;

  ReadingSessionController({
    this.onSave,
    required Position startPosition,
    this.scheduleId,
    int initialSessionCount = 0,
  }) : _startPosition = startPosition,
       _sessionCount = initialSessionCount,
       _currentPosition = startPosition;

  /// Persist the session. Implemented by the host page so the same controller
  /// works for both individual (`TodayScheduleBloc`) and group
  /// (`GroupReadingSessionBloc`) flows. May be `null` when the host wires
  /// persistence entirely through a [ReaderSavePolicy] instead.
  final Future<void> Function({
    required Position startPosition,
    required Position endPosition,
    required DateTime startedAt,
    required DateTime endedAt,
    required int durationSeconds,
  })?
  onSave;

  /// Optional schedule/session identifier — used for idempotency context and
  /// labels only. May be `null` for group sessions, which key the save off
  /// `groupId`/`slotId` passed via [onSave] instead.
  final String? scheduleId;

  Position _startPosition;
  Position _currentPosition;
  int _sessionCount;
  double _progressFraction = 0.0;
  bool _isStarted = false;
  int _secondsElapsed = 0;
  Timer? _timer;
  bool _isTimerPaused = false;
  bool _disposed = false;

  Position get startPosition => _startPosition;
  Position get currentPosition => _currentPosition;
  double get progressFraction => _progressFraction;
  bool get isStarted => _isStarted;
  bool get isTimerPaused => _isTimerPaused;
  int get secondsElapsed => _secondsElapsed;
  int get sessionCount => _sessionCount;
  bool get isSessionLimitReached => _sessionCount >= maxSessionsPerSchedule;

  /// Whether the reader has moved past the starting point in any meaningful
  /// way (different verse/surah).
  bool get hasProgress =>
      _currentPosition.verse != _startPosition.verse ||
      _currentPosition.surah != _startPosition.surah;

  /// Whether the session is "worth" saving/prompting about.
  /// Wajib sudah membaca minimal [minSessionSeconds] detik, ada progres ayat,
  /// dan belum mencapai batas sesi.
  bool get isEligibleToSave =>
      !isSessionLimitReached &&
      hasProgress &&
      _secondsElapsed >= minSessionSeconds;

  /// Marks the session as started from [initialPosition] /
  /// [initialProgress] and kicks off the elapsed-time timer.
  void start(Position initialPosition, double initialProgress) {
    _isStarted = true;
    _startPosition = initialPosition;
    _currentPosition = initialPosition;
    _progressFraction = initialProgress;
    _startTimer();
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_isTimerPaused) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _secondsElapsed++;
      notifyListeners();
    });
  }

  /// Menghentikan hitungan waktu tanpa mengakhiri sesi — dipakai saat audio
  /// ayat sedang diputar, karena waktu mendengarkan bukan waktu membaca.
  void pauseTimer() {
    if (_isTimerPaused || _disposed) return;
    _isTimerPaused = true;
    _timer?.cancel();
    notifyListeners();
  }

  /// Melanjutkan hitungan waktu setelah audio berhenti.
  void resumeTimer() {
    if (!_isTimerPaused || _disposed) return;
    _isTimerPaused = false;
    _startTimer();
    notifyListeners();
  }

  /// Applies a new active position/progress (typically from
  /// [VerseScrollTracker.evaluate] or an auto-scroll completion).
  void updatePosition(Position position, double progress) {
    _currentPosition = position;
    _progressFraction = progress;
    notifyListeners();
  }

  /// Persists the session via [onSave], unless [force] is false and the
  /// session is too short / has no progress to be worth saving.
  void saveSilently({bool force = false}) {
    if (isSessionLimitReached) return;
    if (!force && !hasProgress) return;

    // Jam mulai dirakit lewat helper bersama supaya seluruh alur sesi memakai
    // penjepit yang sama terhadap jam perangkat yang mundur
    // (`docs/api-contract.md` §3.20.20).
    final now = DateTime.now();
    final startedAt = ReadingSessionStartTime.startedAtFrom(
      now: now,
      secondsElapsed: _secondsElapsed,
    );

    onSave?.call(
      startPosition: _startPosition,
      endPosition: _currentPosition,
      startedAt: startedAt,
      endedAt: now,
      durationSeconds: _secondsElapsed,
    );
    _sessionCount++;
    notifyListeners();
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
