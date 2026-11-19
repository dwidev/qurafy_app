import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'hifz_session_engine.dart';
import 'hifz_session_mock.dart';

/// Empat langkah sesi hafalan, berurutan.
enum HifzStep { dengar, ikuti, sembunyikan, rekam }

/// Keadaan mikrofon pada langkah Rekam.
enum MicState { idle, recording, processing, result, permissionDenied, error }

/// Keadaan tampilan satu kata pada teks ayat.
enum SessionWordState {
  visible,
  highlighted,

  /// Sudah dibaca audio dan tetap berwarna aksen, seperti daftar ayat.
  past,
  hidden,
  firstLetter,
  correct,
  helped,
  incorrect,
  skipped,
}

/// Tingkat penyembunyian kata pada langkah Sembunyikan.
enum HideLevel { l1, l2, l3, l4 }

extension HideLevelX on HideLevel {
  /// Nomor tingkat 1–4. Dinamai [number] karena `index` enum sudah 0-based.
  int get number => HideLevel.values.indexOf(this) + 1;
  String get label => 'L$number';
}

/// Controller tunggal untuk seluruh state UI sesi hafalan.
///
/// Memegang langkah aktif, tingkat sembunyi, hitungan bantuan, status per kata,
/// dan ayat yang sedang dikerjakan. Engine audio & perekam disuntikkan sebagai
/// interface agar nanti diganti mesin nyata tanpa menyentuh halaman.
class HifzSessionController extends ChangeNotifier {
  HifzSessionController({
    required this.surahId,
    required this.ayahStart,
    required this.ayahEnd,
    required this.onFinished,
    HifzAudioEngine? audioEngine,
    HifzRecorder? recorder,
  }) : _audio = audioEngine ?? MockAudioEngine(),
       _recorder = recorder ?? MockRecorder() {
    _ayahs = [for (var a = ayahStart; a <= ayahEnd; a++) a];
    _words = sessionVerseWords(surahId, currentAyah);
    _wordStates = List.filled(_words.length, SessionWordState.visible);
  }

  final int surahId;
  final int ayahStart;
  final int ayahEnd;
  final VoidCallback onFinished;

  final HifzAudioEngine _audio;
  final HifzRecorder _recorder;

  late final List<int> _ayahs;
  int _currentAyahIndex = 0;

  late List<String> _words;
  late List<SessionWordState> _wordStates;

  HifzStep _step = HifzStep.dengar;
  bool _rangkai = false;

  // Langkah Dengar.
  bool _playing = false;
  int _highlightIndex = -1;
  double _speed = 1.0;

  // Langkah Ikuti.
  int _repeatTarget = 5;
  int _repeatCount = 0;

  // Langkah Sembunyikan.

  // Langkah Rekam.
  MicState _micState = MicState.idle;
  List<RecitationWordStatus?> _results = [];
  bool _resultComplete = false;
  bool _practiceMode = false;
  bool _referencePlaying = false;

  // Pengaturan sesi.
  double _arabicFontSize = 32.0;
  String _qari = 'Mishary Alafasy';
  bool _simulatePermissionDenied = false;

  bool _disposed = false;

  // ── Getter umum ────────────────────────────────────────────────────────

  int get currentAyah => _ayahs[_currentAyahIndex];
  int get currentAyahIndex => _currentAyahIndex;
  bool get isLastAyah => _currentAyahIndex == _ayahs.length - 1;
  List<int> get ayahs => List.unmodifiable(_ayahs);
  List<String> get words => _words;
  List<SessionWordState> get wordStates => _wordStates;

  /// Status kata untuk tampilan. Saat mode tanpa penilaian aktif, status hasil
  /// (benar/dibantu/salah/terlewat) dinetralkan menjadi kata biasa tanpa warna.
  List<SessionWordState> get displayWordStates {
    if (!_practiceMode) return _wordStates;
    return [for (final s in _wordStates) _neutralize(s)];
  }

  SessionWordState _neutralize(SessionWordState s) {
    return switch (s) {
      SessionWordState.correct ||
      SessionWordState.helped ||
      SessionWordState.incorrect ||
      SessionWordState.skipped => SessionWordState.visible,
      _ => s,
    };
  }

  List<String> wordsForAyah(int ayah) => sessionVerseWords(surahId, ayah);

  HifzStep get step => _step;
  bool get rangkai => _rangkai;

  bool get playing => _playing;
  int get highlightIndex => _highlightIndex;
  double get speed => _speed;

  int get repeatTarget => _repeatTarget;
  int get repeatCount => _repeatCount;
  bool get repeatDone => _repeatCount >= _repeatTarget;

  MicState get micState => _micState;
  bool get resultComplete => _resultComplete;
  bool get practiceMode => _practiceMode;
  bool get referencePlaying => _referencePlaying;

  double get arabicFontSize => _arabicFontSize;
  String get qari => _qari;
  bool get simulatePermissionDenied => _simulatePermissionDenied;

  int get correctCount =>
      _results.where((s) => s == RecitationWordStatus.correct).length;
  int get helpedCount =>
      _results.where((s) => s == RecitationWordStatus.helped).length;
  int get incorrectCount =>
      _results.where((s) => s == RecitationWordStatus.incorrect).length;
  int get skippedCount =>
      _results.where((s) => s == RecitationWordStatus.skipped).length;
  int get wrongCount => incorrectCount + skippedCount;

  // ── Navigasi langkah ───────────────────────────────────────────────────

  void enterStep(int index) {
    if (index < 0 || index >= HifzStep.values.length) return;
    _stopEngines();
    _step = HifzStep.values[index];
    _prepareStep();
    notifyListeners();
  }

  void nextStep() {
    if (_step == HifzStep.rekam) {
      _finishAyah();
      return;
    }
    _stopEngines();
    _step = HifzStep.values[_step.index + 1];
    _prepareStep();
    notifyListeners();
  }

  void continueFromRangkai() {
    _rangkai = false;
    _currentAyahIndex++;
    _words = sessionVerseWords(surahId, currentAyah);
    _step = HifzStep.dengar;
    _prepareStep();
    notifyListeners();
  }

  void _finishAyah() {
    if (isLastAyah) {
      onFinished();
      return;
    }
    _rangkai = true;
    notifyListeners();
  }

  void _prepareStep() {
    switch (_step) {
      case HifzStep.dengar:
        _playing = false;
        _highlightIndex = -1;
        _wordStates = List.filled(_words.length, SessionWordState.visible);
      case HifzStep.ikuti:
        _repeatCount = 0;
        _wordStates = List.filled(_words.length, SessionWordState.visible);
      case HifzStep.sembunyikan:
        _wordStates = List.filled(_words.length, SessionWordState.hidden);
      case HifzStep.rekam:
        _prepareRekam();
    }
  }

  // ── Langkah Dengar ─────────────────────────────────────────────────────

  Future<void> togglePlay() async {
    if (_playing) {
      await _pausePlayback();
      return;
    }
    await _startPlayback();
  }

  Future<void> replay() async {
    _wordStates = List.filled(_words.length, SessionWordState.visible);
    await _startPlayback(startIndex: 0);
  }

  Future<void> _startPlayback({int? startIndex}) async {
    if (_disposed) return;
    _playing = true;
    notifyListeners();

    await _audio.play(
      wordCount: _words.length,
      startIndex: startIndex ?? math.max(0, _highlightIndex),
      speed: _speed,
      onWord: (index) {
        if (_disposed) return;
        _markProgress(index);
        _highlightIndex = index;
        notifyListeners();
      },
      onDone: () {
        if (_disposed) return;
        _playing = false;
        _pastHighlight();
        notifyListeners();
      },
    );
  }

  Future<void> _pausePlayback() async {
    await _audio.stop();
    if (_disposed) return;
    _playing = false;
    notifyListeners();
  }

  /// Kata sebelum [index] menjadi `past` (tetap aksen), kata itu sendiri
  /// menjadi `highlighted` untuk sapuan flowing word.
  void _markProgress(int index) {
    for (var i = 0; i < _wordStates.length; i++) {
      if (i < index && _wordStates[i] != SessionWordState.hidden) {
        _wordStates[i] = SessionWordState.past;
      } else if (i == index) {
        _wordStates[i] = SessionWordState.highlighted;
      }
    }
  }

  void _pastHighlight() {
    for (var i = 0; i < _wordStates.length; i++) {
      if (_wordStates[i] == SessionWordState.highlighted) {
        _wordStates[i] = SessionWordState.past;
      }
    }
  }

  void setSpeed(double value) {
    _speed = value;
    if (_playing) unawaited(_startPlayback());
    notifyListeners();
  }

  // ── Langkah Ikuti ──────────────────────────────────────────────────────

  void setRepeatTarget(int target) {
    if (_repeatTarget == target) return;
    _repeatTarget = target;
    _repeatCount = 0;
    notifyListeners();
  }

  void incrementRepeat() {
    if (_repeatCount >= _repeatTarget) return;
    _repeatCount++;
    notifyListeners();
  }

  // ── Langkah Sembunyikan ────────────────────────────────────────────────

  /// Buka atau tutup satu kata. Kata lain tidak bergeser, hanya kabur lagi.
  void toggleWord(int index) {
    if (index < 0 || index >= _wordStates.length) return;
    _wordStates[index] = _wordStates[index] == SessionWordState.hidden
        ? SessionWordState.visible
        : SessionWordState.hidden;
    notifyListeners();
  }

  // ── Langkah Rekam ──────────────────────────────────────────────────────

  void _prepareRekam() {
    _micState = MicState.idle;
    _results = List.filled(_words.length, null);
    _resultComplete = false;
    _wordStates = List.filled(_words.length, SessionWordState.hidden);
  }

  Future<void> startRecording() async {
    if (_disposed) return;
    if (_simulatePermissionDenied) {
      _micState = MicState.permissionDenied;
      notifyListeners();
      return;
    }
    _micState = MicState.recording;
    _results = List.filled(_words.length, null);
    _resultComplete = false;
    notifyListeners();

    await _recorder.start(
      wordCount: _words.length,
      onPhase: (phase) {
        if (_disposed) return;
        _micState = phase == MicPhase.recording
            ? MicState.recording
            : MicState.processing;
        notifyListeners();
      },
      onWord: (index, status) {
        if (_disposed) return;
        _results[index] = status;
        _wordStates[index] = _toSessionState(status);
        _micState = MicState.result;
        notifyListeners();
      },
      onDone: () {
        if (_disposed) return;
        _resultComplete = true;
        notifyListeners();
      },
    );
  }

  SessionWordState _toSessionState(RecitationWordStatus status) {
    return switch (status) {
      RecitationWordStatus.correct => SessionWordState.correct,
      RecitationWordStatus.helped => SessionWordState.helped,
      RecitationWordStatus.incorrect => SessionWordState.incorrect,
      RecitationWordStatus.skipped => SessionWordState.skipped,
    };
  }

  Future<void> retryRecording() async {
    await _recorder.cancel();
    if (_disposed) return;
    _prepareRekam();
    notifyListeners();
  }

  Future<void> playReference() async {
    if (_referencePlaying) {
      await _audio.stop();
      _referencePlaying = false;
      notifyListeners();
      return;
    }
    _referencePlaying = true;
    _wordStates = List.filled(_words.length, SessionWordState.visible);
    notifyListeners();

    await _audio.play(
      wordCount: _words.length,
      startIndex: 0,
      speed: _speed,
      onWord: (index) {
        if (_disposed) return;
        _markProgress(index);
        notifyListeners();
      },
      onDone: () {
        if (_disposed) return;
        _referencePlaying = false;
        if (_micState == MicState.idle) _prepareRekam();
        notifyListeners();
      },
    );
  }

  void setPracticeMode(bool value) {
    _practiceMode = value;
    notifyListeners();
  }

  void setSimulatePermissionDenied(bool value) {
    _simulatePermissionDenied = value;
    notifyListeners();
  }

  // ── Pengaturan sesi ────────────────────────────────────────────────────

  void setArabicFontSize(double value) {
    _arabicFontSize = value;
    notifyListeners();
  }

  void setQari(String value) {
    _qari = value;
    notifyListeners();
  }

  // ── Siklus hidup ───────────────────────────────────────────────────────

  void _stopEngines() {
    unawaited(_audio.stop());
    unawaited(_recorder.cancel());
    _playing = false;
    _referencePlaying = false;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopEngines();
    super.dispose();
  }
}
