import 'package:qurafy_app/features/haid/domain/haid_preview_store.dart';

/// API periode haid in-memory untuk test. Meniru kontrak server:
/// `GET/POST /me/haid/periods` dan `PATCH/DELETE /me/haid/periods/{id}`.
class FakeHaidPeriodsApi implements HaidPeriodsApi {
  final List<Map<String, dynamic>> periods = [];
  Map<String, dynamic>? summary;
  bool fail = false;
  int _nextId = 1;

  @override
  Future<Map<String, dynamic>?> fetchPeriods() async {
    _throwIfFailing();
    return {
      'periods': [
        for (final period in periods) Map<String, dynamic>.from(period),
      ],
      if (summary != null) 'summary': summary,
    };
  }

  @override
  Future<void> createPeriod({
    required String startedOn,
    String? endedOn,
  }) async {
    _throwIfFailing();
    periods.add({
      'id': 'period-${_nextId++}',
      'startedOn': startedOn,
      'endedOn': ?endedOn,
    });
  }

  @override
  Future<void> updatePeriod(
    String id, {
    String? startedOn,
    String? endedOn,
  }) async {
    _throwIfFailing();
    final period = periods.firstWhere((item) => item['id'] == id);
    if (startedOn != null) period['startedOn'] = startedOn;
    if (endedOn != null) period['endedOn'] = endedOn;
  }

  @override
  Future<void> deletePeriod(String id) async {
    _throwIfFailing();
    periods.removeWhere((period) => period['id'] == id);
  }

  void seedCompleted(DateTime start, DateTime end) {
    periods.add({
      'id': 'period-${_nextId++}',
      'startedOn': date(start),
      'endedOn': date(end),
    });
  }

  void seedActive(DateTime start) {
    periods.add({'id': 'period-${_nextId++}', 'startedOn': date(start)});
  }

  static String date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  void _throwIfFailing() {
    if (fail) throw Exception('network down');
  }
}
