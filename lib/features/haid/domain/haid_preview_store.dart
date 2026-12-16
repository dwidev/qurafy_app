import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/constants/api_endpoints.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';

/// Satu siklus haid yang sudah dicatat.
class HaidCycle {
  final String? id;
  final DateTime start;
  final DateTime end;

  const HaidCycle({this.id, required this.start, required this.end});

  int get days => end.difference(start).inDays + 1;
}

/// Penyimpanan lokal siklus haid (tidak dikirim ke server).
///
/// Data disimpan di preferensi perangkat yang dikecualikan dari backup; siklus
/// dan prediksi dihitung lokal. Semua layar mendengarkan instance yang sama
/// ([instance]) supaya status di tracker, prompt beranda, dan banner sinkron.
class HaidPreviewStore extends ChangeNotifier {
  HaidPreviewStore._();

  static final HaidPreviewStore instance = HaidPreviewStore._();

  static const int defaultCycleLength = 28;
  static const String _historyKey = 'haid_cycles_v1';
  static const String _activeStartKey = 'haid_active_start_v1';
  static const String _promptDismissedKey = 'haid_prompt_dismissed_on_v1';
  static const String _remindersKey = 'haid_reminders_enabled_v1';
  static const String _quranNoticeKey = 'haid_quran_notice_enabled_v1';
  static const String _cycleLengthKey = 'haid_cycle_length_v1';
  static const String _periodLengthKey = 'haid_period_length_v1';
  static const String _lastStartKey = 'haid_last_start_v1';
  static const String _enabledKey = 'haid_enabled_v1';
  static const String _quranNoticeShownKey = 'haid_quran_notice_shown_on_v1';

  QurafyPreferenceStore? get _prefs =>
      getIt.isRegistered<QurafyPreferenceStore>()
      ? getIt<QurafyPreferenceStore>()
      : null;

  int? _configuredCycleDays;
  DateTime? _configuredLastStart;
  String? _promptDismissedOn;
  String? _activeId;
  DateTime? _predictedFrom;
  DateTime? _predictedTo;
  int? _remoteAverageCycle;
  int? _remoteAveragePeriod;

  DioClient? get _client =>
      getIt.isRegistered<DioClient>() ? getIt<DioClient>() : null;

  String _d(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic>? _dataOf(dynamic response) {
    final raw = response.data;
    if (raw is! Map<String, dynamic>) return null;
    final data = raw['data'];
    return data is Map<String, dynamic> ? data : raw;
  }

  /// Muat dari cache lalu segarkan dari server (sumber kebenaran DB).
  Future<void> refresh() async {
    final client = _client;
    if (client == null) return;
    try {
      final response = await client.get(ApiEndpoints.haidPeriods);
      final data = _dataOf(response);
      if (data == null) return;
      final periods = (data['periods'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>();
      final completed = <HaidCycle>[];
      String? activeId;
      DateTime? activeStart;
      for (final p in periods) {
        final start = DateTime.tryParse((p['startedOn'] as String?) ?? '');
        if (start == null) continue;
        final endRaw = p['endedOn'] as String?;
        final end = endRaw != null ? DateTime.tryParse(endRaw) : null;
        final id = p['id'] as String?;
        if (end == null) {
          activeId = id;
          activeStart = DateTime(start.year, start.month, start.day);
        } else {
          completed.add(
            HaidCycle(
              id: id,
              start: DateTime(start.year, start.month, start.day),
              end: DateTime(end.year, end.month, end.day),
            ),
          );
        }
      }
      completed.sort((a, b) => a.start.compareTo(b.start));
      _history
        ..clear()
        ..addAll(completed);
      _isActive = activeStart != null;
      _activeStart = activeStart;
      _activeId = activeId;
      final summary = data['summary'];
      if (summary is Map<String, dynamic>) {
        _remoteAverageCycle = (summary['averageCycleDays'] as num?)?.toInt();
        _remoteAveragePeriod = (summary['averagePeriodDays'] as num?)?.toInt();
        final fromRaw = summary['predictedStartFrom'] as String?;
        final toRaw = summary['predictedStartTo'] as String?;
        _predictedFrom = fromRaw != null ? DateTime.tryParse(fromRaw) : null;
        _predictedTo = toRaw != null ? DateTime.tryParse(toRaw) : null;
      }
      _persist();
      notifyListeners();
    } catch (_) {
      // Offline: tetap pakai cache lokal.
    }
  }

  /// Memuat siklus tersimpan. Dipanggil sekali saat startup.
  Future<void> init() async {
    final prefs = _prefs;
    if (prefs == null) return;
    _history.clear();
    final raw = prefs.read<String>(_historyKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final item in list.whereType<Map<String, dynamic>>()) {
          final start = DateTime.tryParse(item['start'] as String? ?? '');
          final end = DateTime.tryParse(item['end'] as String? ?? '');
          if (start != null && end != null) {
            _history.add(
              HaidCycle(id: item['id'] as String?, start: start, end: end),
            );
          }
        }
      } catch (_) {
        // Data rusak diabaikan; mulai dari riwayat kosong.
      }
    }
    final activeRaw = prefs.read<String>(_activeStartKey);
    _activeStart = activeRaw != null ? DateTime.tryParse(activeRaw) : null;
    _isActive = _activeStart != null;
    _haidEnabled = prefs.read<bool>(_enabledKey) ?? false;
    _quranNoticeShownFor = prefs.read<String>(_quranNoticeShownKey);
    _promptDismissedOn = prefs.read<String>(_promptDismissedKey);
    _remindersEnabled = prefs.read<bool>(_remindersKey) ?? false;
    _quranNoticeEnabled = prefs.read<bool>(_quranNoticeKey) ?? true;
    _configuredCycleDays = prefs.read<int>(_cycleLengthKey);
    _activeId = prefs.read<String>('haid_active_id_v1');
    final pf = prefs.read<String>('haid_pred_from_v1');
    final pt = prefs.read<String>('haid_pred_to_v1');
    _predictedFrom = pf != null ? DateTime.tryParse(pf) : null;
    _predictedTo = pt != null ? DateTime.tryParse(pt) : null;
    final lastStartRaw = prefs.read<String>(_lastStartKey);
    _configuredLastStart = lastStartRaw != null
        ? DateTime.tryParse(lastStartRaw)
        : null;
    notifyListeners();
    await refresh();
  }

  void _persist() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.write(
      _historyKey,
      jsonEncode([
        for (final cycle in _history)
          {
            if (cycle.id != null) 'id': cycle.id,
            'start': cycle.start.toIso8601String(),
            'end': cycle.end.toIso8601String(),
          },
      ]),
    );
    if (_activeStart == null) {
      prefs.remove(_activeStartKey);
    } else {
      prefs.write(_activeStartKey, _activeStart!.toIso8601String());
    }
    if (_promptDismissedOn != null) {
      prefs.write(_promptDismissedKey, _promptDismissedOn!);
    }
    prefs.write(_remindersKey, _remindersEnabled);
    prefs.write(_quranNoticeKey, _quranNoticeEnabled);
    prefs.write(_enabledKey, _haidEnabled);
    if (_quranNoticeShownFor != null) {
      prefs.write(_quranNoticeShownKey, _quranNoticeShownFor!);
    } else {
      prefs.remove(_quranNoticeShownKey);
    }
    if (_activeId != null) prefs.write('haid_active_id_v1', _activeId!);
    if (_predictedFrom != null) {
      prefs.write('haid_pred_from_v1', _d(_predictedFrom!));
    }
    if (_predictedTo != null) {
      prefs.write('haid_pred_to_v1', _d(_predictedTo!));
    }
  }

  /// Menyimpan default siklus dari langkah onboarding perempuan.
  Future<void> configureFromOnboarding({
    required int periodDays,
    required int cycleDays,
    required DateTime lastStart,
  }) async {
    final prefs = _prefs;
    _configuredCycleDays = cycleDays.clamp(21, 40);
    _configuredLastStart = DateTime(
      lastStart.year,
      lastStart.month,
      lastStart.day,
    );
    _haidEnabled = true;
    await prefs?.write(_enabledKey, true);
    await prefs?.write(_cycleLengthKey, _configuredCycleDays);
    await prefs?.write(_periodLengthKey, periodDays.clamp(3, 10));
    await prefs?.write(_lastStartKey, _configuredLastStart!.toIso8601String());
    notifyListeners();
  }

  bool _isActive = false;
  DateTime? _activeStart;
  bool _haidEnabled = false;
  String? _quranNoticeShownFor;

  /// Prompt "Hari ini mulai haid?" muncul saat hari perkiraan tiba, belum
  /// dijawab hari ini, dan tidak sedang haid.
  bool get isPromptDue {
    if (!_haidEnabled || _isActive) return false;
    final predicted = predictedNextStart;
    if (predicted == null) return false;
    final today = DateTime.now();
    final due = _calendarDayDiff(predicted, today) >= 0;
    if (!due) return false;
    return _promptDismissedOn != _dateKey(today);
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// Apakah rencana khatam sedang dijeda otomatis karena haid. Dummy: mengikuti
  /// status haid, karena aturannya memang begitu.
  bool get isPlanPaused => _isActive;

  /// Tracker haid menyala (preferensi `haidEnabled` dari server).
  bool get haidEnabled => _haidEnabled;

  bool get isActive => _haidEnabled && _isActive;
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
    if (_history.length >= 2) {
      final sorted = [..._history]..sort((a, b) => a.start.compareTo(b.start));
      var total = 0;
      for (var i = 1; i < sorted.length; i++) {
        total += sorted[i].start.difference(sorted[i - 1].start).inDays;
      }
      final avg = (total / (sorted.length - 1)).round();
      return avg.clamp(21, 40);
    }
    return _remoteAverageCycle ?? _configuredCycleDays ?? defaultCycleLength;
  }

  /// Perkiraan awal siklus berikutnya; `null` selama sedang haid atau belum
  /// ada dasar prediksi (riwayat < 2 dan onboarding tidak mengisi siklus).
  DateTime? get predictedNextStart {
    if (_isActive) return null;
    if (_predictedFrom != null) return _predictedFrom;
    final base = _history.isNotEmpty
        ? (_history.reduce((a, b) => a.start.isAfter(b.start) ? a : b).start)
        : _configuredLastStart;
    if (base == null) return null;
    if (_history.length < 2 && _configuredCycleDays == null) return null;
    return DateTime(
      base.year,
      base.month,
      base.day,
    ).add(Duration(days: averageCycleDays));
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
    if (_remoteAveragePeriod != null) return _remoteAveragePeriod!;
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

  /// Pemberitahuan baca Quran tampil sekali per siklus haid aktif: hanya saat
  /// haid menyala, preferensi tidak dimatikan, dan belum ditampilkan untuk
  /// awal siklus yang sedang berjalan.
  bool get shouldShowQuranNotice {
    final start = _activeStart;
    return _haidEnabled &&
        _quranNoticeEnabled &&
        _isActive &&
        start != null &&
        _quranNoticeShownFor != _dateKey(start);
  }

  /// Tandai pemberitahuan siklus aktif sudah tampil.
  void markQuranNoticeShown() {
    final start = _activeStart;
    if (start == null) return;
    _quranNoticeShownFor = _dateKey(start);
    _persist();
  }

  void startToday() {
    if (!_haidEnabled || _isActive) return;
    final now = DateTime.now();
    _isActive = true;
    _activeStart = DateTime(now.year, now.month, now.day);
    _promptDismissedOn = _dateKey(now);
    _persist();
    notifyListeners();
    unawaited(_createRemote(_activeStart!, null));
  }

  Future<void> _createRemote(DateTime start, DateTime? end) async {
    final client = _client;
    if (client == null) return;
    try {
      await client.post(
        ApiEndpoints.haidPeriods,
        data: {'startedOn': _d(start), if (end != null) 'endedOn': _d(end)},
      );
      await refresh();
    } catch (_) {
      // Offline: cache lokal dipertahankan; refresh berikutnya menyelaraskan.
    }
  }

  /// Jawaban "belum" pada prompt beranda: tidak menggeser apa pun.
  void dismissPrompt() {
    _promptDismissedOn = _dateKey(DateTime.now());
    _persist();
    notifyListeners();
  }

  void endToday() {
    if (!_isActive || _activeStart == null) return;
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day);
    _history.add(
      HaidCycle(
        start: _activeStart!,
        end: end.isBefore(_activeStart!) ? _activeStart! : end,
      ),
    );
    if (_history.length > 24) {
      _history.removeRange(0, _history.length - 24);
    }
    _isActive = false;
    _activeStart = null;
    _persist();
    notifyListeners();
    final id = _activeId;
    _activeId = null;
    if (id != null && _client != null) {
      unawaited(_endRemote(id, end));
    } else {
      unawaited(_createRemote(_history.last.start, end));
    }
  }

  Future<void> _endRemote(String id, DateTime end) async {
    final client = _client;
    if (client == null) return;
    try {
      await client.patch(
        ApiEndpoints.haidPeriod(id),
        data: {'endedOn': _d(end)},
      );
      await refresh();
    } catch (_) {
      // Offline: cache lokal dipertahankan.
    }
  }

  /// Ubah tanggal satu siklus lewat PATCH /me/haid/periods/{id}.
  Future<void> updateCycle(
    HaidCycle cycle, {
    required DateTime start,
    required DateTime end,
  }) async {
    final client = _client;
    if (client != null && cycle.id != null) {
      await client.patch(
        ApiEndpoints.haidPeriod(cycle.id!),
        data: {'startedOn': _d(start), 'endedOn': _d(end)},
      );
    }
    final index = _history.indexWhere(
      (item) => item.id == cycle.id && item.start == cycle.start,
    );
    if (index >= 0) {
      _history[index] = HaidCycle(
        id: cycle.id,
        start: DateTime(start.year, start.month, start.day),
        end: DateTime(end.year, end.month, end.day),
      );
      _persist();
      notifyListeners();
    }
    if (client != null) await refresh();
  }

  /// Hapus satu siklus lewat DELETE /me/haid/periods/{id}.
  Future<void> deleteCycle(HaidCycle cycle) async {
    final client = _client;
    if (client != null && cycle.id != null) {
      await client.delete(ApiEndpoints.haidPeriod(cycle.id!));
    }
    _history.removeWhere(
      (item) => item.id == cycle.id && item.start == cycle.start,
    );
    _persist();
    notifyListeners();
    if (client != null) await refresh();
  }

  /// Logout: hapus cache lokal siklus (server tetap sumber kebenaran).
  void clearForLogout() {
    _history.clear();
    _activeStart = null;
    _activeId = null;
    _isActive = false;
    _predictedFrom = null;
    _predictedTo = null;
    _promptDismissedOn = null;
    _haidEnabled = false;
    _quranNoticeShownFor = null;
    final prefs = _prefs;
    if (prefs != null) {
      prefs.remove(_enabledKey);
      prefs.remove(_quranNoticeShownKey);
      prefs.remove(_historyKey);
      prefs.remove(_activeStartKey);
      prefs.remove('haid_active_id_v1');
      prefs.remove(_promptDismissedKey);
      prefs.remove('haid_pred_from_v1');
      prefs.remove('haid_pred_to_v1');
    }
    notifyListeners();
  }

  /// Mengembalikan seluruh keadaan ke awal. Hanya untuk test — di aplikasi
  /// tidak ada yang perlu mereset tampilan dummy ini.
  @visibleForTesting
  void resetForTest() {
    _isActive = false;
    _activeStart = null;
    _promptDismissedOn = null;
    _configuredCycleDays = null;
    _configuredLastStart = null;
    _activeId = null;
    _predictedFrom = null;
    _predictedTo = null;
    _remindersEnabled = false;
    _quranNoticeEnabled = true;
    _haidEnabled = false;
    _quranNoticeShownFor = null;
    _history
      ..clear()
      ..addAll(_defaultHistory());
    final prefs = _prefs;
    if (prefs != null) {
      prefs.remove(_historyKey);
      prefs.remove(_activeStartKey);
      prefs.remove(_promptDismissedKey);
      prefs.remove(_cycleLengthKey);
      prefs.remove(_periodLengthKey);
      prefs.remove(_lastStartKey);
    }
    notifyListeners();
  }

  void setRemindersEnabled(bool value) {
    if (_remindersEnabled == value) return;
    _remindersEnabled = value;
    _persist();
    notifyListeners();
  }

  void setHaidEnabled(bool value) {
    if (_haidEnabled == value) return;
    _haidEnabled = value;
    _persist();
    notifyListeners();
  }

  void setQuranNoticeEnabled(bool value) {
    if (_quranNoticeEnabled == value) return;
    _quranNoticeEnabled = value;
    _persist();
    notifyListeners();
  }
}
