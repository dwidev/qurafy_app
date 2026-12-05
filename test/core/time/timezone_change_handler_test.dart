import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/time/timezone_change_handler.dart';

void main() {
  group('TimezoneChangeHandler.syncOnResume', () {
    test('zona sama: callback tidak dipanggil', () async {
      var calls = 0;
      final handler = TimezoneChangeHandler(
        readPlatformZone: () async => 'Asia/Jakarta',
        installedZone: () => 'Asia/Jakarta',
        onZoneChanged: (_) async => calls++,
      );

      await handler.syncOnResume();

      expect(calls, 0);
    });

    test('zona berbeda: callback dipanggil sekali dengan zona baru', () async {
      final zones = <String>[];
      final handler = TimezoneChangeHandler(
        readPlatformZone: () async => 'Asia/Tokyo',
        installedZone: () => 'Asia/Jakarta',
        onZoneChanged: (zone) async => zones.add(zone),
      );

      await handler.syncOnResume();

      expect(zones, ['Asia/Tokyo']);
    });

    test('zona kosong: callback tidak dipanggil', () async {
      var calls = 0;
      final handler = TimezoneChangeHandler(
        readPlatformZone: () async => '',
        installedZone: () => 'Asia/Jakarta',
        onZoneChanged: (_) async => calls++,
      );

      await handler.syncOnResume();

      expect(calls, 0);
    });

    test(
      'pembacaan platform gagal: tidak melempar dan tidak reschedule',
      () async {
        var calls = 0;
        final handler = TimezoneChangeHandler(
          readPlatformZone: () async => throw Exception('platform error'),
          installedZone: () => 'Asia/Jakarta',
          onZoneChanged: (_) async => calls++,
        );

        await expectLater(handler.syncOnResume(), completes);
        expect(calls, 0);
      },
    );

    test(
      'zona tidak berubah pada sync berulang: callback tidak dipanggil',
      () async {
        var calls = 0;
        final handler = TimezoneChangeHandler(
          readPlatformZone: () async => 'Asia/Jakarta',
          installedZone: () => 'Asia/Jakarta',
          onZoneChanged: (_) async => calls++,
        );

        await handler.syncOnResume();
        await handler.syncOnResume();
        await handler.syncOnResume();

        expect(calls, 0);
      },
    );
  });
}
