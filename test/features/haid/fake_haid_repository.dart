import 'dart:async';

import 'package:qurafy_app/features/haid/domain/entities/haid_pause.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_period.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_summary.dart';
import 'package:qurafy_app/features/haid/domain/repositories/haid_repository.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/domain/repositories/settings_repository.dart';

/// Repository haid in-memory untuk test yang meniru kontrak API server.
class FakeHaidRepository implements HaidRepository {
  final List<HaidPeriod> periods = [];
  final List<String> events = [];
  HaidSummary summary = HaidSummary.empty;
  bool fail = false;
  Completer<void>? getPeriodsGate;
  HaidPlanAdjustment? lastPlanAdjustment;
  HaidResumeOn? lastResumeOn;
  DateTime? lastEndedOn;
  int _nextId = 1;

  @override
  Future<List<HaidPeriod>> getPeriods() async {
    _record('getPeriods');
    final gate = getPeriodsGate;
    if (gate != null) await gate.future;
    return List.unmodifiable(periods);
  }

  @override
  Future<HaidSummary> getSummary() async {
    _record('getSummary');
    return summary;
  }

  @override
  Future<HaidPeriod> createPeriod({
    required DateTime startedOn,
    DateTime? endedOn,
    String? note,
  }) async {
    _record('create');
    final period = HaidPeriod(
      id: 'period-${_nextId++}',
      startedOn: dateOnly(startedOn),
      endedOn: endedOn == null ? null : dateOnly(endedOn),
      note: note,
    );
    periods.add(period);
    return period;
  }

  @override
  Future<HaidPeriod> updatePeriod(
    String id, {
    DateTime? startedOn,
    DateTime? endedOn,
    String? note,
  }) async {
    _record('update');
    final index = periods.indexWhere((period) => period.id == id);
    if (index < 0) throw StateError('period not found');
    final current = periods[index];
    final updated = HaidPeriod(
      id: current.id,
      startedOn: startedOn == null ? current.startedOn : dateOnly(startedOn),
      endedOn: endedOn == null ? current.endedOn : dateOnly(endedOn),
      note: note ?? current.note,
    );
    periods[index] = updated;
    return updated;
  }

  @override
  Future<HaidEndResult> endPeriod({
    required String id,
    required DateTime endedOn,
    required HaidPlanAdjustment planAdjustment,
    HaidResumeOn resumeOn = HaidResumeOn.tomorrow,
  }) async {
    _record('end');
    lastEndedOn = dateOnly(endedOn);
    lastPlanAdjustment = planAdjustment;
    lastResumeOn = resumeOn;
    final index = periods.indexWhere((period) => period.id == id);
    if (index < 0) throw StateError('period not found');
    final current = periods[index];
    final updated = HaidPeriod(
      id: current.id,
      startedOn: current.startedOn,
      endedOn: dateOnly(endedOn),
      note: current.note,
    );
    periods[index] = updated;
    return HaidEndResult(period: updated);
  }

  @override
  Future<void> deletePeriod(String id) async {
    _record('delete');
    periods.removeWhere((period) => period.id == id);
  }

  void seedCompleted(DateTime start, DateTime end) {
    periods.add(
      HaidPeriod(
        id: 'period-${_nextId++}',
        startedOn: dateOnly(start),
        endedOn: dateOnly(end),
      ),
    );
  }

  void seedActive(DateTime start) {
    periods.add(
      HaidPeriod(id: 'period-${_nextId++}', startedOn: dateOnly(start)),
    );
  }

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  void _record(String event) {
    if (fail) throw Exception('network down');
    events.add(event);
  }
}

/// Settings repository in-memory untuk test aktivasi tracker haid.
class FakeHaidSettingsRepository implements SettingsRepository {
  UserSettings current = const UserSettings(theme: 'dark', language: 'id');

  @override
  Future<UserSettings> getSettings() async => current;

  @override
  Future<void> updateSettings(UserSettings settings) async {
    current = settings;
  }
}
