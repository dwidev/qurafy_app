import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/timezone_interceptor.dart';

void main() {
  late DateTime now;
  late int calls;
  late String? nextZone;

  setUp(() {
    now = DateTime(2026, 1, 1, 12);
    calls = 0;
    nextZone = 'Asia/Jakarta';
    TimezoneInterceptor.clock = () => now;
    TimezoneInterceptor.platformResolver = () async {
      calls++;
      final zone = nextZone;
      if (zone == null) throw Exception('platform tidak menjawab');
      return zone;
    };
  });

  test('cache hit: platform hanya dibaca sekali', () async {
    expect(await TimezoneInterceptor.resolveClientTimezone(), 'Asia/Jakarta');
    expect(await TimezoneInterceptor.resolveClientTimezone(), 'Asia/Jakarta');

    expect(calls, 1);
  });

  test('request berbarengan berbagi satu pembacaan platform', () async {
    await Future.wait([
      TimezoneInterceptor.resolveClientTimezone(),
      TimezoneInterceptor.resolveClientTimezone(),
      TimezoneInterceptor.resolveClientTimezone(),
    ]);

    expect(calls, 1);
  });

  test('cache kedaluwarsa setelah 12 jam dibaca ulang', () async {
    await TimezoneInterceptor.resolveClientTimezone();
    nextZone = 'Europe/Amsterdam';

    now = now.add(const Duration(hours: 11));
    expect(
      await TimezoneInterceptor.resolveClientTimezone(),
      'Asia/Jakarta',
      reason: 'belum lewat batas umur',
    );

    now = now.add(const Duration(hours: 2));
    expect(
      await TimezoneInterceptor.resolveClientTimezone(),
      'Europe/Amsterdam',
    );
    expect(calls, 2);
  });

  test('invalidate() memaksa pembacaan ulang', () async {
    await TimezoneInterceptor.resolveClientTimezone();
    nextZone = 'Europe/London';

    TimezoneInterceptor.invalidate();

    expect(await TimezoneInterceptor.resolveClientTimezone(), 'Europe/London');
    expect(calls, 2);
  });

  test('platform gagal → Asia/Jakarta', () async {
    nextZone = null;

    expect(await TimezoneInterceptor.resolveClientTimezone(), 'Asia/Jakarta');
  });

  test('kegagalan platform tidak permanen setelah invalidate', () async {
    nextZone = null;
    await TimezoneInterceptor.resolveClientTimezone();

    nextZone = 'America/New_York';
    TimezoneInterceptor.invalidate();

    expect(
      await TimezoneInterceptor.resolveClientTimezone(),
      'America/New_York',
    );
  });
}
