import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:qurafy_app/core/constants/api_endpoints.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';

/// Satu siklus haid yang sudah dicatat server.
class HaidCycle {
  final String? id;
  final DateTime start;
  final DateTime end;

  const HaidCycle({this.id, required this.start, required this.end});

  int get days => end.difference(start).inDays + 1;
}

/// Kontrak baca/tulis periode haid ke API.
///
/// Implementasi produksi membungkus [DioClient]; test dapat menggantinya lewat
/// [HaidPreviewStore.apiOverride] tanpa menyentuh jaringan.
abstract class HaidPeriodsApi {
  Future<Map<String, dynamic>?> fetchPeriods();
  Future<void> createPeriod({required String startedOn, String? endedOn});
  Future<void> updatePeriod(String id, {String? startedOn, String? endedOn});
  Future<void> deletePeriod(String id);
}

class _DioHaidPeriodsApi implements HaidPeriodsApi {
  final DioClient _client;

  const _DioHaidPeriodsApi(this._client);

  Map<String, dynamic>? _dataOf(dynamic response) {
    final raw = response.data;
    if (raw is! Map<String, dynamic>) return null;
    final data = raw['data'];
    return data is Map<String, dynamic> ? data : raw;
  }

  @override
  Future<Map<String, dynamic>?> fetchPeriods() async {
    final response = await _client.get(ApiEndpoints.haidPeriods);
    return _dataOf(response);
  }

  @override
  Future<void> createPeriod({
    required String startedOn,
    String? endedOn,
  }) async {
    await _client.post(
      ApiEndpoints.haidPeriods,
      data: {'startedOn': startedOn, 'endedOn': ?endedOn},
    );
  }

  @override
  Future<void> updatePeriod(
    String id, {
    String? startedOn,
    String? endedOn,
  }) async {
    await _client.patch(
      ApiEndpoints.haidPeriod(id),
      data: {'startedOn': ?startedOn, 'endedOn': ?endedOn},
    );
  }

  @override
  Future<void> deletePeriod(String id) async {
    await _client.delete(ApiEndpoints.haidPeriod(id));
  }
}

/// Status tracker haid yang bersumber hanya dari API.
///
/// Tidak ada baca/tulis `SharedPreferences` untuk data haid. Setiap init dan
/// buka tracker memuat `GET /api/v1/me/haid/periods`; aksi mulai/selesai/ubah/
/// hapus mengirim API lalu memuat ulang. Kegagalan API tampil sebagai state
/// error dan tidak pernah jatuh ke data lokal. Jawaban prompt hari ini dan
/// penanda pemberitahuan hanya hidup di memori sampai aplikasi ditutup.
///
/// [haidEnabled] dan [quranNoticeEnabled] tetap berasal dari
/// `GET/PATCH /settings` lewat `SettingsBloc`, bukan preferensi perangkat.
class HaidPreviewStore extends ChangeNotifier {
  HaidPreviewStore._();

  static final HaidPreviewStore instance = HaidPreviewStore._();

  static const int defaultCycleLength = 28;
  static const String _loadFailedMessage =
      'Gagal memuat data haid dari server.';

  /// Key lama sebelum data haid pindah sepenuhnya ke API. Dihapus sekali saat
  /// init dan logout supaya perangkat tidak menyimpan sisa data siklus.
  static const List<String> _legacyKeys = [
    'haid_cycles_v1',
    'haid_active_start_v1',
    'haid_prompt_dismissed_on_v1',
    'haid_reminders_enabled_v1',
    'haid_quran_notice_enabled_v1',
    'haid_cycle_length_v1',
    'haid_period_length_v1',
    'haid_last_start_v1',
    'haid_enabled_v1',
    'haid_quran_notice_shown_on_v1',
    'haid_active_id_v1',
    'haid_pred_from_v1',
    'haid_pred_to_v1',
  ];

  QurafyPreferenceStore? get _prefs =>
      getIt.isRegistered<QurafyPreferenceStore>()
      ? getIt<QurafyPreferenceStore>()
      : null;

  /// Pengganti API untuk test. `null` di aplikasi.
  @visibleForTesting
  HaidPeriodsApi? apiOverride;

  HaidPeriodsApi? get _api {
    if (apiOverride != null) return apiOverride;
    if (!getIt.isRegistered<DioClient>()) return null;
    return _DioHaidPeriodsApi(getIt<DioClient>());
  }

  final List<HaidCycle> _history = [];
  bool _isActive = false;
  DateTime? _activeStart;
  String? _activeId;
  int? _remoteAverageCycle;
  int? _remoteAveragePeriod;
  DateTime? _predictedFrom;
  String? _promptDismissedOn;
  String? _quranNoticeShownFor;

  bool _haidEnabled = false;
  bool _remindersEnabled = false;
  bool _quranNoticeEnabled = true;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;

  /// Pesan non-lokal untuk diagnosis. UI memakai teks terlokalisasi saat
  /// [errorMessage] tidak null.
  String? get errorMessage => _errorMessage;

  Future<void> retry() => refresh();

  /// Muat ulang seluruh data haid dari server. Sumber tunggal kebenaran.
  Future<void> refresh() async {
    final api = _api;
    if (api == null) {
      _errorMessage = _loadFailedMessage;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _applyData(await api.fetchPeriods());
    } catch (_) {
      _errorMessage = _loadFailedMessage;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Dipanggil sekali saat startup: bersihkan sisa preferensi lama lalu muat
  /// dari API.
  Future<void> init() async {
    await _removeLegacyPrefs();
    await refresh();
  }

  void _applyData(Map<String, dynamic>? data) {
    if (data == null) {
      _errorMessage = _loadFailedMessage;
      return;
    }

    final periods = (data['periods'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>();
    final completed = <HaidCycle>[];
    String? activeId;
    DateTime? activeStart;
    for (final period in periods) {
      final start = DateTime.tryParse((period['startedOn'] as String?) ?? '');
      if (start == null) continue;
      final endRaw = period['endedOn'] as String?;
      final end = endRaw != null ? DateTime.tryParse(endRaw) : null;
      final id = period['id'] as String?;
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

    _remoteAverageCycle = null;
    _remoteAveragePeriod = null;
    _predictedFrom = null;
    final summary = data['summary'];
    if (summary is Map<String, dynamic>) {
      _remoteAverageCycle = (summary['averageCycleDays'] as num?)?.toInt();
      _remoteAveragePeriod = (summary['averagePeriodDays'] as num?)?.toInt();
      _predictedFrom = DateTime.tryParse(
        (summary['predictedStartFrom'] as String?) ?? '',
      );
    }
    _errorMessage = null;
  }

  Future<void> _mutate(
    Future<void> Function(HaidPeriodsApi api) action, {
    bool rethrowError = false,
  }) async {
    final api = _api;
    if (api == null) {
      _errorMessage = _loadFailedMessage;
      notifyListeners();
      if (rethrowError) throw StateError(_loadFailedMessage);
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action(api);
      _applyData(await api.fetchPeriods());
    } catch (_) {
      _errorMessage = _loadFailedMessage;
      if (rethrowError) rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _d(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _dateKey(DateTime date) => _d(date);

  /// Menyimpan default siklus dari langkah onboarding perempuan sebagai satu
  /// periode selesai di server; tidak ada lagi preferensi lokal.
  Future<void> configureFromOnboarding({
    required int periodDays,
    required int cycleDays,
    required DateTime lastStart,
  }) {
    _haidEnabled = true;
    notifyListeners();
    final today = DateTime.now();
    final start = lastStart.isAfter(today) ? today : lastStart;
    final candidate = start.add(Duration(days: periodDays.clamp(3, 10) - 1));
    final end = candidate.isAfter(today) ? today : candidate;
    return _mutate(
      (api) => api.createPeriod(startedOn: _d(start), endedOn: _d(end)),
    );
  }

  /// Prompt "Hari ini mulai haid?" muncul saat hari perkiraan tiba, belum
  /// dijawab hari ini, dan tidak sedang haid. Perkiraan hanya dari summary API.
  bool get isPromptDue {
    if (!_haidEnabled || _isActive) return false;
    final predicted = predictedNextStart;
    if (predicted == null) return false;
    final today = DateTime.now();
    if (_calendarDayDiff(predicted, today) < 0) return false;
    return _promptDismissedOn != _dateKey(today);
  }

  /// Apakah rencana khatam sedang dijeda otomatis karena haid.
  bool get isPlanPaused => isActive;

  /// Tracker haid menyala (preferensi `haidEnabled` dari server).
  bool get haidEnabled => _haidEnabled;

  bool get isActive => _haidEnabled && _isActive;
  DateTime? get activeStart => _activeStart;

  /// Hari ke berapa haid yang sedang berjalan (1 = hari pertama).
  int get activeDay => _activeStart == null
      ? 0
      : DateTime.now().difference(_activeStart!).inDays + 1;

  /// Riwayat siklus yang sudah selesai, terbaru di atas.
  List<HaidCycle> get history => List.unmodifiable(_history);

  /// Rata-rata jarak antar-awal siklus dari summary API.
  int get averageCycleDays => _remoteAverageCycle ?? defaultCycleLength;

  /// Perkiraan awal siklus berikutnya dari summary API; `null` saat sedang
  /// haid atau server belum punya dasar prediksi.
  DateTime? get predictedNextStart => _isActive ? null : _predictedFrom;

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

  /// Rata-rata durasi haid dari summary API; 6 hari sebagai tampilan awal.
  int get averagePeriodDays => _remoteAveragePeriod ?? 6;

  /// Sisa hari menuju perkiraan awal siklus berikutnya; negatif bila lewat
  /// dari perkiraan, dan `null` saat sedang haid atau belum ada prediksi.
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

  bool get remindersEnabled => _remindersEnabled;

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

  /// Tandai pemberitahuan siklus aktif sudah tampil (memori sesi ini saja).
  void markQuranNoticeShown() {
    final start = _activeStart;
    if (start == null) return;
    _quranNoticeShownFor = _dateKey(start);
    notifyListeners();
  }

  Future<void> startToday() {
    if (!_haidEnabled || _isActive) return Future.value();
    final now = DateTime.now();
    _promptDismissedOn = _dateKey(now);
    return _mutate((api) => api.createPeriod(startedOn: _d(now)));
  }

  /// Jawaban "belum" pada prompt beranda: tidak menggeser apa pun.
  void dismissPrompt() {
    _promptDismissedOn = _dateKey(DateTime.now());
    notifyListeners();
  }

  Future<void> endToday() {
    if (!_isActive) return Future.value();
    final now = DateTime.now();
    final id = _activeId;
    final start = _activeStart ?? now;
    return _mutate(
      (api) => id != null
          ? api.updatePeriod(id, endedOn: _d(now))
          : api.createPeriod(startedOn: _d(start), endedOn: _d(now)),
    );
  }

  /// Ubah tanggal satu siklus lewat PATCH /me/haid/periods/{id}.
  Future<void> updateCycle(
    HaidCycle cycle, {
    required DateTime start,
    required DateTime end,
  }) {
    final id = cycle.id;
    if (id == null) {
      _errorMessage = _loadFailedMessage;
      notifyListeners();
      return Future.error(StateError(_loadFailedMessage));
    }
    return _mutate(
      (api) => api.updatePeriod(id, startedOn: _d(start), endedOn: _d(end)),
      rethrowError: true,
    );
  }

  /// Hapus satu siklus lewat DELETE /me/haid/periods/{id}.
  Future<void> deleteCycle(HaidCycle cycle) {
    final id = cycle.id;
    if (id == null) {
      _errorMessage = _loadFailedMessage;
      notifyListeners();
      return Future.error(StateError(_loadFailedMessage));
    }
    return _mutate((api) => api.deletePeriod(id), rethrowError: true);
  }

  /// Logout: kosongkan state memori dan bersihkan sisa preferensi lama.
  void clearForLogout() {
    _history.clear();
    _activeStart = null;
    _activeId = null;
    _isActive = false;
    _predictedFrom = null;
    _remoteAverageCycle = null;
    _remoteAveragePeriod = null;
    _promptDismissedOn = null;
    _quranNoticeShownFor = null;
    _remindersEnabled = false;
    _quranNoticeEnabled = true;
    _haidEnabled = false;
    _isLoading = false;
    _errorMessage = null;
    unawaited(_removeLegacyPrefs());
    notifyListeners();
  }

  Future<void> _removeLegacyPrefs() async {
    final prefs = _prefs;
    if (prefs == null) return;
    for (final key in _legacyKeys) {
      await prefs.remove(key);
    }
  }

  /// Mengembalikan seluruh keadaan ke awal. Hanya untuk test.
  @visibleForTesting
  void resetForTest() {
    apiOverride = null;
    _isActive = false;
    _activeStart = null;
    _activeId = null;
    _predictedFrom = null;
    _remoteAverageCycle = null;
    _remoteAveragePeriod = null;
    _promptDismissedOn = null;
    _remindersEnabled = false;
    _quranNoticeEnabled = true;
    _haidEnabled = false;
    _quranNoticeShownFor = null;
    _isLoading = false;
    _errorMessage = null;
    _history.clear();
    notifyListeners();
  }

  void setRemindersEnabled(bool value) {
    if (_remindersEnabled == value) return;
    _remindersEnabled = value;
    notifyListeners();
  }

  void setHaidEnabled(bool value) {
    if (_haidEnabled == value) return;
    _haidEnabled = value;
    notifyListeners();
  }

  void setQuranNoticeEnabled(bool value) {
    if (_quranNoticeEnabled == value) return;
    _quranNoticeEnabled = value;
    notifyListeners();
  }
}
