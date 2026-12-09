import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qurafy_app/core/services/notification_permission_service.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QurafyPreferenceStore> _store(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return QurafyPreferenceStore(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('asks only when the status is undetermined (denied)', () async {
    final store = await _store({});
    var requested = 0;

    final shown = await NotificationPermissionService.requestIfNeeded(
      isMobile: true,
      store: store,
      readStatus: () async => PermissionStatus.denied,
      requestPermission: () async {
        requested++;
        return PermissionStatus.granted;
      },
    );

    expect(shown, isTrue);
    expect(requested, 1);
    expect(store.read<bool>(NotificationPermissionService.askedKey), isTrue);
  });

  test('does not ask when permission is already answered', () async {
    for (final status in [
      PermissionStatus.granted,
      PermissionStatus.limited,
      PermissionStatus.provisional,
      PermissionStatus.restricted,
      PermissionStatus.permanentlyDenied,
    ]) {
      final store = await _store({});
      var requested = 0;

      final shown = await NotificationPermissionService.requestIfNeeded(
        isMobile: true,
        store: store,
        readStatus: () async => status,
        requestPermission: () async {
          requested++;
          return PermissionStatus.granted;
        },
      );

      expect(shown, isFalse, reason: '$status should not ask');
      expect(requested, 0, reason: '$status should not ask');
      expect(store.read<bool>(NotificationPermissionService.askedKey), isTrue);
    }
  });

  test('does not ask twice across launches', () async {
    final store = await _store({NotificationPermissionService.askedKey: true});
    var requested = 0;

    final shown = await NotificationPermissionService.requestIfNeeded(
      isMobile: true,
      store: store,
      readStatus: () async => PermissionStatus.denied,
      requestPermission: () async {
        requested++;
        return PermissionStatus.denied;
      },
    );

    expect(shown, isFalse);
    expect(requested, 0);
  });

  test('does nothing on unsupported platforms', () async {
    final store = await _store({});
    var read = 0;

    final shown = await NotificationPermissionService.requestIfNeeded(
      isMobile: false,
      store: store,
      readStatus: () async {
        read++;
        return PermissionStatus.denied;
      },
      requestPermission: () async => PermissionStatus.denied,
    );

    expect(shown, isFalse);
    expect(read, 0);
  });

  test(
    'requestStatusWith returns final status and marks asked on mobile',
    () async {
      final store = await _store({});
      var requested = 0;

      final status = await NotificationPermissionService.requestStatusWith(
        isMobile: true,
        store: store,
        readStatus: () async => PermissionStatus.denied,
        requestPermission: () async {
          requested++;
          return PermissionStatus.granted;
        },
      );

      expect(status, PermissionStatus.granted);
      expect(requested, 1);
      expect(NotificationPermissionService.hasBeenAsked(store), isTrue);
    },
  );

  test('requestStatusWith does not prompt when already granted or permanentlyDenied', () async {
    for (final current in [
      PermissionStatus.granted,
      PermissionStatus.provisional,
      PermissionStatus.limited,
      PermissionStatus.permanentlyDenied,
      PermissionStatus.restricted,
    ]) {
      final store = await _store({});
      var requested = 0;

      final status = await NotificationPermissionService.requestStatusWith(
        isMobile: true,
        store: store,
        readStatus: () async => current,
        requestPermission: () async {
          requested++;
          return PermissionStatus.granted;
        },
      );

      expect(status, current);
      expect(requested, 0, reason: '$current should not open system dialog');
    }
  });

  group('openSystemSettings', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('memanggil kanal notifikasi aplikasi', () async {
      const channel = MethodChannel('app.qurafy.quran/notification_settings');
      final calls = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final opened = await NotificationPermissionService.openSystemSettings();

      expect(opened, isTrue);
      expect(calls, ['openNotificationSettings']);
    });
  });
}
