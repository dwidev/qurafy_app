import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/services/entitlement_background_handler.dart';
import 'package:qurafy_app/core/services/entitlement_dirty_flag.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QurafyPreferenceStore> _store() async =>
    QurafyPreferenceStore(await SharedPreferences.getInstance());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('handler latar menulis penanda entitlement saja', () async {
    await entitlementBackgroundHandler(
      const RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'grace', 'eventId': 'evt-7'},
      ),
    );

    final store = await _store();
    expect(EntitlementDirtyFlag.isSet(store), isTrue);
    expect(store.read<String>(EntitlementDirtyFlag.reasonKey), 'grace');
    expect(store.read<String>(EntitlementDirtyFlag.eventIdKey), 'evt-7');
    expect(store.read<int>(EntitlementDirtyFlag.atKey), isNotNull);
  });

  test('handler latar mengabaikan pesan bukan entitlement', () async {
    await entitlementBackgroundHandler(
      const RemoteMessage(data: {'kind': 'daily', 'reminderLogId': 'log-1'}),
    );

    final store = await _store();
    expect(EntitlementDirtyFlag.isSet(store), isFalse);
  });

  test('resume mengonsumsi penanda sekali lalu membersihkannya', () async {
    final store = await _store();
    await EntitlementDirtyFlag.mark(
      store,
      reason: 'expired',
      eventId: 'evt-8',
      at: 123,
    );

    var refreshes = 0;
    final consumed = await EntitlementDirtyFlag.consume(
      store,
      () async => refreshes++,
    );

    expect(consumed, isTrue);
    expect(refreshes, 1);
    expect(EntitlementDirtyFlag.isSet(store), isFalse);
    expect(store.read<String>(EntitlementDirtyFlag.reasonKey), isNull);
    expect(store.read<String>(EntitlementDirtyFlag.eventIdKey), isNull);
    expect(store.read<int>(EntitlementDirtyFlag.atKey), isNull);

    final again = await EntitlementDirtyFlag.consume(
      store,
      () async => refreshes++,
    );
    expect(again, isFalse);
    expect(refreshes, 1);
  });
}
