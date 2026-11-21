import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';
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
  static const String _prefix = 'calendar:';

  /// Umur cache. Sengaja pendek: status habit dan jadwal bisa berubah dari
  /// layar lain tanpa memberi tahu repository ini.
  static const Duration _ttl = Duration(minutes: 1);

  final CalendarRemoteDataSource _remoteDataSource;
  final QurafyInMemoryCacheManager _cache;

  /// Habit adalah bagian dari payload kalender (§11), jadi setiap entry yang
  /// berubah membuat cache basi. Hanya key kalender yang dibuang supaya cache
  /// domain lain tidak ikut hilang.
  CalendarRepositoryImpl(
    this._remoteDataSource,
    this._cache,
    HabitRepository habitRepository,
  ) {
    habitRepository.onHabitEntryChanged.listen(
      (_) => _cache.clearPrefix(_prefix),
    );
  }

  @override
  Future<CalendarMonth> getMonth({String? month, String? from, String? to}) {
    return _cache.getOrLoad(
      '${_prefix}month:${month ?? ''}:${from ?? ''}:${to ?? ''}',
      () => _remoteDataSource.getMonth(month: month, from: from, to: to),
      ttl: _ttl,
    );
  }

  @override
  Future<CalendarWeek> getWeek({String? date, int? weekOffset}) {
    return _cache.getOrLoad(
      '${_prefix}week:${date ?? ''}:${weekOffset ?? 0}',
      () => _remoteDataSource.getWeek(date: date, weekOffset: weekOffset),
      ttl: _ttl,
    );
  }

  @override
  Future<CalendarDay> getDay(String date) {
    return _cache.getOrLoad(
      '${_prefix}day:$date',
      () => _remoteDataSource.getDay(date),
      ttl: _ttl,
    );
  }
}
