import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/monitoring/alice_service.dart'
    show navigatorKey;
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/manage_subscription_page.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../../helpers/test_locale_cubit.dart';
import '../../helpers/entitlement_test_helpers.dart';

class MockPurchaseCubit extends Mock implements PurchaseCubit {}

void main() {
  late MockPurchaseCubit purchaseCubit;
  late EntitlementCubit entitlementCubit;

  setUp(() {
    purchaseCubit = MockPurchaseCubit();
    when(() => purchaseCubit.close()).thenAnswer((_) async {});
    when(() => purchaseCubit.state).thenReturn(const PurchaseState());
    when(() => purchaseCubit.restore()).thenAnswer((_) async {});
    entitlementCubit = buildEntitlementCubit(FakeEntitlementRepository());

    getIt.registerFactory<PurchaseCubit>(() => purchaseCubit);
    addTearDown(() {
      if (getIt.isRegistered<PurchaseCubit>()) {
        getIt.unregister<PurchaseCubit>();
      }
    });
  });

  Future<void> pumpPage(WidgetTester tester, {Entitlement? entitlement}) async {
    if (entitlement != null) {
      entitlementCubit = buildEntitlementCubit(
        FakeEntitlementRepository(entitlement: entitlement),
      );
      await entitlementCubit.start(language: 'id');
    }

    tester.view.physicalSize = const Size(800.0, 1600.0);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
          BlocProvider<LocaleCubit>.value(value: buildTestLocaleCubit()),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: QurafyTheme.light,
          home: const ManageSubscriptionPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submitCode(WidgetTester tester, String code) async {
    await tester.tap(find.text('Tukarkan kode'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), code);
    await tester.tap(find.text('Gunakan kode'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('restore manual tetap jalan walau hasPurchases false', (
    tester,
  ) async {
    await pumpPage(tester, entitlement: const Entitlement(hasPurchases: false));

    await tester.tap(find.text('Pulihkan pembelian'));
    await tester.pump();

    verify(() => purchaseCubit.restore()).called(1);
  });

  testWidgets('lifetime without expiry shows permanent status, no auto-renew', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entitlement: const Entitlement(
        tier: SubscriptionTier.pro,
        status: SubscriptionStatus.active,
      ),
    );

    expect(find.text('Aktif permanen'), findsOneWidget);
    expect(find.textContaining('Diperpanjang otomatis'), findsNothing);
    expect(find.textContaining('Berakhir pada'), findsNothing);
  });

  testWidgets('a time-limited subscription still shows its renewal date', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entitlement: Entitlement(
        tier: SubscriptionTier.pro,
        status: SubscriptionStatus.active,
        expiresAt: DateTime.utc(2027, 1, 1),
      ),
    );

    expect(find.textContaining('Diperpanjang otomatis'), findsOneWidget);
    expect(find.text('Aktif permanen'), findsNothing);
  });

  testWidgets('submitting a code does not trigger a purchase restore', (
    tester,
  ) async {
    await pumpPage(tester);
    await submitCode(tester, 'QURAFY2026');

    verifyNever(() => purchaseCubit.restore());
  });

  testWidgets('submitting a code never shows the restoring status', (
    tester,
  ) async {
    await pumpPage(tester);
    await submitCode(tester, 'QURAFY2026');

    expect(find.text('Menyinkronkan dari server...'), findsNothing);
    expect(find.text('Pulihkan pembelian'), findsOneWidget);
  });

  testWidgets('submitting a code confirms redemption is coming soon', (
    tester,
  ) async {
    await pumpPage(tester);
    await submitCode(tester, 'QURAFY2026');

    expect(
      find.text('Penukaran kode "QURAFY2026" di aplikasi segera hadir.'),
      findsOneWidget,
    );
  });
}
