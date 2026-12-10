import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/subscription/data/datasources/verified_purchase_token_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late VerifiedPurchaseTokenStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = VerifiedPurchaseTokenStore(
      QurafyPreferenceStore(await SharedPreferences.getInstance()),
    );
  });

  test('keys are scoped per user', () async {
    await store.add('user-1', 'token-1');

    expect(store.read('user-1'), ['token-1']);
    expect(store.read('user-2'), isEmpty);
  });

  test('keeps only the last 20 tokens, newest last', () async {
    for (var i = 0; i < 25; i++) {
      await store.add('user-1', 'token-$i');
    }

    final tokens = store.read('user-1');
    expect(tokens, hasLength(VerifiedPurchaseTokenStore.maxTokens));
    expect(tokens.first, 'token-5');
    expect(tokens.last, 'token-24');
  });

  test('adding an existing token does not duplicate it', () async {
    await store.add('user-1', 'token-1');
    await store.add('user-1', 'token-2');
    await store.add('user-1', 'token-1');

    expect(store.read('user-1'), ['token-2', 'token-1']);
  });

  test('clear only forgets that user', () async {
    await store.add('user-1', 'token-1');
    await store.add('user-2', 'token-2');

    await store.clear('user-1');

    expect(store.read('user-1'), isEmpty);
    expect(store.read('user-2'), ['token-2']);
  });
}
