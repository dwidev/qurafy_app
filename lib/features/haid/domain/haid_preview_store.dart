import 'package:flutter/foundation.dart';

/// Satu siklus haid yang sudah dicatat.
class HaidCycle {
  final DateTime start;
  final DateTime end;

  const HaidCycle({required this.start, required this.end});

  int get days => end.difference(start).inDays + 1;
}

/// Sumber data sementara untuk layar haid.
///
/// Isinya dummy dan hanya hidup di memori: dipakai supaya alur dan tampilan
/// bisa ditinjau sebelum ada penyimpanan sungguhan (perangkat maupun backend).
/// Semua layar mendengarkan instance yang sama ([instance]) supaya menekan
/// "Haid mulai" di halaman tracker langsung terlihat di beranda dalam sesi
/// yang sama.
///
/// Ganti seluruh kelas ini dengan repositori sebenarnya saat penyambungan data;
/// jangan menambah logika bisnis di sini.
class HaidPreviewStore extends ChangeNotifier {
  HaidPreviewStore._();

  static final HaidPreviewStore instance = HaidPreviewStore._();

  static const int defaultCycleLength = 28;

  bool _isActive = false;
  DateTime? _activeStart;

  /// Apakah prompt "hari ini mulai haid?" perlu ditampilkan di beranda.
  /// Dummy: mulai `true` supaya overlay langsung terlihat saat halaman beranda
  /// dibuka; setelah dijawab menjadi `false`.
  bool _isPromptDue = true;

  bool get isPromptDue => _isPromptDue;

  /// Apakah rencana khatam sedang dijeda otomatis karena haid. Dummy: mengikuti
  /// status haid, karena aturannya memang begitu.
  bool get isPlanPaused => _isActive;

  bool get isActive => _isActive;
  DateTime? get activeStart => _activeStart;

  /// Hari ke berapa haid yang sedang berjalan (1 = hari pertama).
  int get activeDay => _activeStart == null
      ? 0
      : DateTime.now().difference(_activeStart!).inDays + 1;

  /// Riwayat siklus yang sudah selesai, terbaru di atas.
  final List<HaidCycle> _history = _defaultHistory();

  static List<HaidCycle> _defaultHistory() => [
    HaidCycle(
      start: DateTime.now().subtract(const Duration(days: 38)),
      end: DateTime.now().subtract(const Duration(days: 33)),
    ),
    HaidCycle(
      start: DateTime.now().subtract(const Duration(days: 10)),
      end: DateTime.now().subtract(const Duration(days: 5)),
    ),
  ];

  List<HaidCycle> get history => List.unmodifiable(_history);

  /// Rata-rata jarak antar-awal siklus. Dihitung dari riwayat; kalau belum ada
  /// dua siklus, dipakai 28 hari.
  int get averageCycleDays {
    if (_history.length < 2) return defaultCycleLength;
    var total = 0;
    for (var i = 1; i < _history.length; i++) {
      total += _history[i].start.difference(_history[i - 1].start).inDays;
    }
    return (total / (_history.length - 1)).round();
  }

  /// Perkiraan awal siklus berikutnya; `null` selama sedang haid.
  DateTime? get predictedNextStart {
    if (_isActive || _history.isEmpty) return null;
    return _history.last.start.add(Duration(days: averageCycleDays));
  }

  /// Hari siklus yang sedang dijalani (1-indexed), baik saat sedang haid
  /// maupun pada fase bersih setelah siklus terakhir.
  int get currentCycleDay {
    if (_isActive) return activeDay < 1 ? 1 : activeDay;
    if (_history.isEmpty) return 1;
    final elapsed = _calendarDayDiff(_history.last.start, DateTime.now()) + 1;
    return elapsed < 1 ? 1 : elapsed;
  }

  /// Durasi haid terakhir yang tercatat, atau 0 bila riwayat masih kosong.
  int get lastPeriodDays => _history.isEmpty ? 0 : _history.last.days;

  /// Rata-rata durasi haid dari riwayat; kembali ke 6 hari bila belum ada data.
  int get averagePeriodDays {
    if (_history.isEmpty) return 6;
    var total = 0;
    for (final cycle in _history) {
      total += cycle.days;
    }
    return (total / _history.length).round();
  }

  /// Sisa hari menuju perkiraan awal siklus berikutnya; negatif bila lewat
  /// dari perkiraan, dan `null` saat sedang haid atau belum ada riwayat.
  int? get daysUntilNextStart {
    final next = predictedNextStart;
    if (next == null) return null;
    return _calendarDayDiff(DateTime.now(), next);
  }

  /// Durasi terpanjang di riwayat (minimal 10 hari) sebagai skala batang
  /// proporsional pada daftar catatan siklus.
  int get historyScaleDays {
    var maxDays = 10;
    for (final cycle in _history) {
      if (cycle.days > maxDays) maxDays = cycle.days;
    }
    return maxDays;
  }

  int _calendarDayDiff(DateTime from, DateTime to) {
    final a = DateTime(from.year, from.month, from.day);
    final b = DateTime(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  bool _remindersEnabled = false;
  bool get remindersEnabled => _remindersEnabled;

  bool _quranNoticeEnabled = true;
  bool get quranNoticeEnabled => _quranNoticeEnabled;

  void startToday() {
    if (_isActive) return;
    _isActive = true;
    _activeStart = DateTime.now();
    _isPromptDue = false;
    notifyListeners();
  }

  /// Jawaban "belum" pada prompt beranda: tidak menggeser apa pun.
  void dismissPrompt() {
    if (!_isPromptDue) return;
    _isPromptDue = false;
    notifyListeners();
  }

  void endToday() {
    if (!_isActive || _activeStart == null) return;
    _history.add(HaidCycle(start: _activeStart!, end: DateTime.now()));
    _isActive = false;
    _activeStart = null;
    notifyListeners();
  }

  /// Mengembalikan seluruh keadaan ke awal. Hanya untuk test — di aplikasi
  /// tidak ada yang perlu mereset tampilan dummy ini.
  @visibleForTesting
  void resetForTest() {
    _isActive = false;
    _activeStart = null;
    _isPromptDue = true;
    _remindersEnabled = false;
    _quranNoticeEnabled = true;
    _history
      ..clear()
      ..addAll(_defaultHistory());
    notifyListeners();
  }

  void setRemindersEnabled(bool value) {
    if (_remindersEnabled == value) return;
    _remindersEnabled = value;
    notifyListeners();
  }

  void setQuranNoticeEnabled(bool value) {
    if (_quranNoticeEnabled == value) return;
    _quranNoticeEnabled = value;
    notifyListeners();
  }
}
