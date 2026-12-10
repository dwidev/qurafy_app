import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/auth/domain/usecases/logout_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/domain/services/khatam_widget_data_service.dart';
import 'package:qurafy_app/features/khatam_group/domain/services/khatam_group_widget_data_service.dart';
import 'package:qurafy_app/features/subscription/data/datasources/verified_purchase_token_store.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../subscription/helpers/entitlement_test_helpers.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

class MockKhatamRepository extends Mock implements KhatamRepository {}

class MockKhatamWidgetDataService extends Mock
    implements KhatamWidgetDataService {}

class MockKhatamGroupWidgetDataService extends Mock
    implements KhatamGroupWidgetDataService {}

void main() {
  late SharedPreferences prefs;
  late VerifiedPurchaseTokenStore tokenStore;
  late FakeAuthRepository session;
  late MockSubscriptionRepository subscription;
  late LogoutUseCase logout;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    tokenStore = VerifiedPurchaseTokenStore(QurafyPreferenceStore(prefs));
    session = FakeAuthRepository(user: testUser('user-1'));
    subscription = MockSubscriptionRepository();
    final khatam = MockKhatamRepository();
    final khatamWidget = MockKhatamWidgetDataService();
    final groupWidget = MockKhatamGroupWidgetDataService();

    when(() => khatamWidget.clear()).thenAnswer((_) async {});
    when(() => groupWidget.clear()).thenAnswer((_) async {});
    when(
      () => subscription.clearCachedEntitlements('user-1'),
    ).thenAnswer((_) async {});

    logout = LogoutUseCase(
      session,
      khatam,
      subscription,
      khatamWidget,
      groupWidget,
      tokenStore,
    );
  });

  test('logout clears the verified purchase tokens of that user', () async {
    await tokenStore.add('user-1', 'token-1');
    await tokenStore.add('user-2', 'token-2');

    await logout(const NoParams());

    expect(prefs.getStringList('verified_purchase_tokens_user-1'), isNull);
    // Token akun lain di perangkat ini tidak ikut terhapus.
    expect(prefs.getStringList('verified_purchase_tokens_user-2'), ['token-2']);
  });

  test('logout without a session still completes', () async {
    session.user = null;

    await logout(const NoParams());

    expect(session.user, isNull);
  });
}
