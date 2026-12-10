import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/services/quran_cache_manager.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';

void main() {
  final now = DateTime(2026, 11, 21, 10);

  group('QurafyInMemoryCacheManager', () {
    late QurafyInMemoryCacheManager manager;

    setUp(() => manager = QurafyInMemoryCacheManager());

    test('key tanpa isi mengembalikan null', () {
      expect(manager.get<String>('quran:metadata'), isNull);
    });

    test('nilai tersimpan bisa dibaca lagi', () {
      manager.put('quran:metadata', 'meta');

      expect(manager.get<String>('quran:metadata'), 'meta');
    });

    test('entry basi dibuang saat dibaca', () {
      manager.put(
        'calendar:day:2026-11-21',
        'day',
        ttl: const Duration(minutes: 1),
        now: now,
      );

      expect(manager.get<String>('calendar:day:2026-11-21', now: now), 'day');
      expect(
        manager.get<String>(
          'calendar:day:2026-11-21',
          now: now.add(const Duration(minutes: 2)),
        ),
        isNull,
      );
    });

    test('tanpa TTL entry tidak pernah basi', () {
      manager.put('prayer:schedule:2026-11-21', 'schedule', now: now);

      expect(
        manager.get<String>(
          'prayer:schedule:2026-11-21',
          now: now.add(const Duration(days: 30)),
        ),
        'schedule',
      );
    });

    test('getOrLoad mengisi cache dan pemanggil kedua memakai cache', () async {
      var calls = 0;

      Future<String> load() async {
        calls++;
        return 'data';
      }

      final first = await manager.getOrLoad('calendar:day:1', load);
      final second = await manager.getOrLoad('calendar:day:1', load);

      expect(first, 'data');
      expect(second, 'data');
      expect(calls, 1);
    });

    test('getOrLoad bersamaan menunggu satu future', () async {
      var calls = 0;
      final completer = Completer<String>();

      Future<String> load() {
        calls++;
        return completer.future;
      }

      final results = Future.wait([
        manager.getOrLoad('calendar:day:2', load),
        manager.getOrLoad('calendar:day:2', load),
      ]);
      completer.complete('data');

      expect(await results, ['data', 'data']);
      expect(calls, 1);
    });

    test('getOrLoad gagal tidak menyimpan cache', () async {
      await expectLater(
        manager.getOrLoad<String>('calendar:day:3', () async {
          throw StateError('gagal');
        }),
        throwsStateError,
      );

      expect(manager.get<String>('calendar:day:3'), isNull);
    });

    test(
      'ignoreCache tetap menghitung ulang tapi ikut single-flight',
      () async {
        var calls = 0;

        Future<String> load() async {
          calls++;
          return 'data-$calls';
        }

        await manager.getOrLoad('prayer:schedule:1', load, ignoreCache: true);
        final second = await manager.getOrLoad(
          'prayer:schedule:1',
          load,
          ignoreCache: true,
        );

        expect(second, 'data-2');
        expect(calls, 2);
      },
    );

    test('clearPrefix hanya membuang key dengan prefix tersebut', () {
      manager.put('calendar:day:1', 'a');
      manager.put('quran:metadata', 'b');

      manager.clearPrefix('calendar:');

      expect(manager.get<String>('calendar:day:1'), isNull);
      expect(manager.get<String>('quran:metadata'), 'b');
    });

    test('remove dan clear membuang entry', () {
      manager.put('calendar:day:1', 'a');
      manager.put('calendar:day:2', 'b');

      manager.remove('calendar:day:1');
      expect(manager.get<String>('calendar:day:1'), isNull);

      manager.clear();
      expect(manager.get<String>('calendar:day:2'), isNull);
    });
  });

  test('QuranCacheManager memakai TTL default satu jam', () {
    final quran = QuranCacheManager();
    quran.put('quran:metadata', 'meta', now: now);

    expect(quran.get<String>('quran:metadata', now: now), 'meta');
    expect(
      quran.get<String>(
        'quran:metadata',
        now: now.add(const Duration(minutes: 59)),
      ),
      'meta',
    );
    expect(
      quran.get<String>(
        'quran:metadata',
        now: now.add(const Duration(hours: 1)),
      ),
      isNull,
    );
  });

  group('clear during an in-flight load', () {
    test('hasil load yang dimulai sebelum clear tidak disimpan', () async {
      final manager = QurafyInMemoryCacheManager();
      final completer = Completer<String>();

      final pending = manager.getOrLoad<String>(
        'analytics:monthly:1:2026',
        () => completer.future,
      );

      manager.clear();
      completer.complete('data-user-lama');

      await pending;
      expect(manager.get<String>('analytics:monthly:1:2026'), isNull);
    });
  });
}
