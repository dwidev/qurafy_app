import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/subscription/data/datasources/billing_service.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_product.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/purchase_state.dart';
import 'package:qurafy_app/features/subscription/presentation/pages/support_qurafy_page.dart';
import 'package:qurafy_app/features/subscription/presentation/purchase_reconciler.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../helpers/fake_billing_service.dart';

class MockPurchaseCubit extends Mock implements PurchaseCubit {}

class MockPurchaseReconciler extends Mock implements PurchaseReconciler {}

void main() {
  late FakeBillingService billing;
  late MockPurchaseCubit cubit;
  late MockPurchaseReconciler reconciler;
  late StreamController<PurchaseState> states;

  setUp(() {
    billing = FakeBillingService()
      ..supportProducts = const [
        BillingProduct(productId: 'qurafy_support_19k', price: 'Rp19.000'),
        BillingProduct(productId: 'qurafy_support_39k', price: 'Rp39.000'),
      ];
    cubit = MockPurchaseCubit();
    reconciler = MockPurchaseReconciler();
    when(() => reconciler.clearOwnedSupportPurchases())
        .thenAnswer((_) async {});
    states = StreamController<PurchaseState>.broadcast();
    when(() => cubit.state).thenReturn(const PurchaseState());
    when(() => cubit.stream).thenAnswer((_) => states.stream);
    when(() => cubit.close()).thenAnswer((_) async {});
    when(() => cubit.buyConsumable(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await states.close();
  });

  Future<void> pumpPage(WidgetTester tester, {bool push = false}) async {
    final page = SupportQurafyCheckoutPage(
      billing: billing,
      purchaseCubit: cubit,
      reconciler: reconciler,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.dark,
        home: push
            ? Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => page)),
                      child: const Text('BUKA_DUKUNGAN'),
                    ),
                  ),
                ),
              )
            : page,
      ),
    );
    if (push) {
      await tester.tap(find.text('BUKA_DUKUNGAN'));
      await tester.pumpAndSettle();
    } else {
      await tester.pumpAndSettle();
    }
  }

  testWidgets('halaman membersihkan owned support saat dibuka', (tester) async {
    await pumpPage(tester);

    verify(() => reconciler.clearOwnedSupportPurchases()).called(1);
  });

  testWidgets(
    'tier tampil dengan harga Play; tier tanpa detail disembunyikan',
    (tester) async {
      await pumpPage(tester);

      expect(find.text('Apresiasi'), findsOneWidget);
      expect(find.text('Sahabat'), findsOneWidget);
      expect(find.text('Rp19.000'), findsOneWidget);
      expect(find.text('Rp39.000'), findsOneWidget);
      // Tier ketiga tidak ada di katalog toko -> tidak dirender.
      expect(find.text('Penopang'), findsNothing);
    },
  );

  testWidgets('detail produk gagal dimuat -> semua tier disembunyikan', (
    tester,
  ) async {
    billing.supportProductsError = const BillingException('toko mati');

    await pumpPage(tester);

    expect(find.text('Apresiasi'), findsNothing);
    expect(find.text('Sahabat'), findsNothing);
  });

  testWidgets('menekan tier memanggil buyConsumable dengan SKU benar', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Apresiasi'));
    await tester.pump();

    verify(() => cubit.buyConsumable('qurafy_support_19k')).called(1);
  });

  testWidgets('sukses menampilkan terima kasih tanpa menutup halaman', (
    tester,
  ) async {
    await pumpPage(tester, push: true);

    states.add(const PurchaseState(status: PurchaseStatus.success));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Terima kasih telah mendukung Qurafy.'), findsOneWidget);
    expect(find.text('Pilih dukungan'), findsOneWidget);
  });

  testWidgets('setelah sukses, tier bisa dibeli lagi di halaman yang sama', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Apresiasi'));
    await tester.pump();
    states.add(const PurchaseState(status: PurchaseStatus.success));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pilih dukungan'), findsOneWidget);

    await tester.tap(find.text('Sahabat'));
    await tester.pump();

    verify(() => cubit.buyConsumable('qurafy_support_39k')).called(1);
    expect(find.text('Terima kasih telah mendukung Qurafy.'), findsOneWidget);
  });

  testWidgets('pembatalan Play tidak menampilkan error', (tester) async {
    await pumpPage(tester);

    states.add(const PurchaseState(status: PurchaseStatus.canceled));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Terjadi kesalahan. Coba lagi.'), findsNothing);
    expect(find.text('Pilih dukungan'), findsOneWidget);
  });

  testWidgets('gagal verify menampilkan error dan tetap di halaman', (
    tester,
  ) async {
    await pumpPage(tester);

    states.add(
      const PurchaseState(
        status: PurchaseStatus.error,
        message: 'Verifikasi gagal',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Verifikasi gagal'), findsOneWidget);
    expect(find.text('Pilih dukungan'), findsOneWidget);
  });

  testWidgets(
    'banner medali eksklusif memakai TrophyBadge bersama supporter_qurafy berdimensi 48x55 dan dapat diputar ulang',
    (tester) async {
      await pumpPage(tester);

      final supporter = milestoneTrophyByCode('supporter_qurafy')!;
      final badgeFinder = find.byType(TrophyBadge);
      expect(badgeFinder, findsOneWidget);

      final badge = tester.widget<TrophyBadge>(badgeFinder);
      expect(badge.target, supporter.target);
      expect(badge.tier, TrophyTier.legendary);
      expect(badge.achieved, isTrue);
      expect(badge.shape, TrophyShape.supporterGem);
      expect(badge.icon, LucideIcons.heartHandshake);
      expect(badge.size, 48.0);

      expect(
        find.descendant(
          of: badgeFinder,
          matching: find.byIcon(LucideIcons.heartHandshake),
        ),
        findsOneWidget,
      );

      final badgeSize = tester.getSize(badgeFinder);
      expect(badgeSize.width, 48.0);
      expect(badgeSize.height, 55.0);

      final spinTransformFinder = find.ancestor(
        of: badgeFinder,
        matching: find.byType(Transform),
      );
      expect(spinTransformFinder, findsAtLeastNWidgets(2));

      await tester.tap(badgeFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(TrophyBadge), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(ShaderMask), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
