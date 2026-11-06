import 'package:injectable/injectable.dart';

import '../../../habit_tracker/domain/repositories/habit_repository.dart';
import '../../domain/entities/calendar_month.dart';
import '../../domain/repositories/calendar_repository.dart';
import '../datasources/calendar_remote_data_source.dart';

/// Cache in-memory berumur pendek untuk respons kalender yang read-only.
///
/// Kalender dipanggil berulang saat berpindah bulan/hari. Cache ini menjaga
/// request yang sama tidak diulang, sementara TTL singkat memastikan data
/// habit/jadwal dari layar lain tidak tertinggal lama. Cache hidup di
/// repository (bukan remote data source), sesuai `AGENTS.md` §2.6.
@LazySingleton(as: CalendarRepository)
class CalendarRepositoryImpl implements CalendarRepository {
  final CalendarRemoteDataSource _remoteDataSource;

  final Map<String, _CacheEntry> _cache = {};

  /// Umur cache. Sengaja pendek: status habit dan jadwal bisa berubah dari
  /// layar lain tanpa memberi tahu repository ini.
  static const Duration _ttl = Duration(minutes: 1);

  /// Habit adalah bagian dari payload kalender (§11), jadi setiap entry yang
  /// berubah membuat cache basi. Repository berlangganan stream entry habit
  /// dan membuang seluruh cache agar pemanggilan berikutnya segar.
  CalendarRepositoryImpl(
    this._remoteDataSource,
    HabitRepository habitRepository,
  ) {
    habitRepository.onHabitEntryChanged.listen((_) => _cache.clear());
  }

  @override
  Future<CalendarMonth> getMonth({String? month, String? from, String? to}) {
    final key = 'month:${month ?? ''}:${from ?? ''}:${to ?? ''}';
    return _cached(
      key,
      () => _remoteDataSource.getMonth(month: month, from: from, to: to),
    );
  }

  @override
  Future<CalendarWeek> getWeek({String? date, int? weekOffset}) {
    final key = 'week:${date ?? ''}:${weekOffset ?? 0}';
    return _cached(
      key,
      () => _remoteDataSource.getWeek(date: date, weekOffset: weekOffset),
    );
  }

  @override
  Future<CalendarDay> getDay(String date) {
    return _cached('day:$date', () => _remoteDataSource.getDay(date));
  }

  Future<T> _cached<T extends Object>(
    String key,
    Future<T> Function() fetch,
  ) async {
    final entry = _cache[key];
    if (entry != null && entry.isFresh) return entry.value as T;

    final value = await fetch();
    _cache[key] = _CacheEntry(value, DateTime.now().add(_ttl));
    return value;
  }
}

class _CacheEntry {
  final Object value;
  final DateTime expiresAt;

  const _CacheEntry(this.value, this.expiresAt);

  bool get isFresh => DateTime.now().isBefore(expiresAt);
}
