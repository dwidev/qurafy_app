import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/core/utils/obfuscated_account_id.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/subscription/data/datasources/verified_purchase_token_store.dart';
import 'package:qurafy_app/features/subscription/domain/entities/billing_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/owned_purchase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/verify_purchase_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/purchase_reconciler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/entitlement_test_helpers.dart';
import '../helpers/fake_billing_service.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

const _productId = 'qurafy_pro_monthly';

const _proEntitlement = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
);

BillingPurchase _purchase({
  BillingPurchaseStatus status = BillingPurchaseStatus.purchased,
  String token = 'token-1',
  String? transactionDate,
  String productId = _productId,
  String? obfuscatedAccountId,
}) => BillingPurchase(
  productId: productId,
  status: status,
  purchaseToken: token,
  purchaseId: 'order-1',
  transactionDate: transactionDate,
  obfuscatedAccountId: obfuscatedAccountId,
);

void main() {
  late FakeBillingService billing;
  late MockSubscriptionRepository repository;
  late SharedPreferences prefs;
  late VerifiedPurchaseTokenStore tokenStore;
  late FakeAuthRepository session;
  late List<PurchaseReconciler> reconcilers;
  late int applied;
  late int gets;
  late DateTime now;

  PurchaseReconciler newReconciler() {
    final reconciler = PurchaseReconciler(
      billing,
      VerifyPurchaseUseCase(repository),
      tokenStore,
      GetCurrentUserUseCase(session),
      coalesceWindow: Duration.zero,
      clock: () => now,
    );
    reconcilers.add(reconciler);
    return reconciler;
  }

  Future<void> start(PurchaseReconciler reconciler) => reconciler.start(
    applyEntitlement: (entitlement) async {
      applied++;
    },
  );

  void stubVerifySuccess({List<String> newlyUnlocked = const []}) {
    when(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenAnswer(
      (_) async => VerifyPurchaseResult(
        entitlement: _proEntitlement,
        newlyUnlocked: newlyUnlocked,
      ),
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    billing = FakeBillingService();
    repository = MockSubscriptionRepository();
    session = FakeAuthRepository(user: testUser('user-1'));
    tokenStore = VerifiedPurchaseTokenStore(QurafyPreferenceStore(prefs));
    reconcilers = [];
    applied = 0;
    gets = 0;
    now = DateTime(2026, 1, 1);

    when(() => repository.getEntitlements()).thenAnswer((_) async {
      gets++;
      return const EntitlementSnapshot(entitlement: _proEntitlement);
    });
  });

  tearDown(() async {
    for (final reconciler in reconcilers) {
      await reconciler.stop();
    }
    await billing.dispose();
  });

  test(
    'pembelian dukungan consumable diverifikasi lewat jalur yang sama',
    () async {
      stubVerifySuccess(newlyUnlocked: ['supporter_qurafy']);
      final reconciler = newReconciler();
      await start(reconciler);
      clearInteractions(repository);

      billing.emit(_purchase(productId: 'qurafy_support_19k'));
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: 'qurafy_support_19k',
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
      expect(applied, 1);
    },
  );

  test(
    'clear owned meng-consume walau token sudah verified, lalu hapus cache',
    () async {
      stubVerifySuccess();
      billing.consumeResult = false;
      final reconciler = newReconciler();
      await start(reconciler);

      billing.emit(_purchase(productId: 'qurafy_support_19k'));
      await pumpEventQueue();
      expect(billing.consumedTokens, ['token-1']);
      expect(tokenStore.read('user-1'), contains('token-1'));

      billing.consumeResult = true;
      billing.ownedPurchases = const [
        OwnedPurchase(
          productId: 'qurafy_support_19k',
          purchaseToken: 'token-1',
        ),
      ];

      await reconciler.clearOwnedSupportPurchases();

      expect(billing.consumedTokens, ['token-1', 'token-1']);
      expect(tokenStore.read('user-1'), isNot(contains('token-1')));
    },
  );

  test('owned support pending dilewati tanpa verify/consume', () async {
    billing.ownedPurchases = const [
      OwnedPurchase(
        productId: 'qurafy_support_299k',
        purchaseToken: 'token-pending',
        isPending: true,
      ),
    ];

    final reconciler = newReconciler();
    await start(reconciler);
    clearInteractions(repository);
    await reconciler.clearOwnedSupportPurchases();

    verifyNever(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    );
    expect(billing.consumedTokens, isEmpty);
  });

  test('event pending tidak memicu verify', () async {
    final reconciler = newReconciler();
    await start(reconciler);
    clearInteractions(repository);

    billing.emit(
      _purchase(
        status: BillingPurchaseStatus.pending,
        productId: 'qurafy_support_299k',
      ),
    );
    await pumpEventQueue();

    verifyNever(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    );
  });

  test('clear owned melewati produk langganan', () async {
    billing.ownedPurchases = const [
      OwnedPurchase(
        productId: 'qurafy_pro_monthly',
        purchaseToken: 'sub-token',
      ),
    ];

    final reconciler = newReconciler();
    await start(reconciler);
    await reconciler.clearOwnedSupportPurchases();

    expect(billing.consumedTokens, isEmpty);
    verifyNever(
      () => repository.verifyPurchase(
        productId: 'qurafy_pro_monthly',
        purchaseToken: 'sub-token',
        transactionId: any(named: 'transactionId'),
      ),
    );
  });

  test('dukungan support di-consume sekali setelah verify sukses', () async {
    stubVerifySuccess(newlyUnlocked: ['supporter_qurafy']);
    final reconciler = newReconciler();
    await start(reconciler);

    billing.emit(_purchase(productId: 'qurafy_support_19k'));
    await pumpEventQueue();

    expect(billing.consumedTokens, ['token-1']);
  });

  test('langganan tidak di-consume setelah verify', () async {
    stubVerifySuccess();
    final reconciler = newReconciler();
    await start(reconciler);

    billing.emit(_purchase());
    await pumpEventQueue();

    expect(billing.consumedTokens, isEmpty);
  });

  test('event sukses menunggu overlay lencana selesai', () async {
    stubVerifySuccess(newlyUnlocked: ['first_pro_member']);
    final reconciler = newReconciler();
    final presentation = Completer<void>();
    var publishes = 0;
    final events = <PurchaseVerificationEvent>[];
    final subscription = reconciler.verificationResults.listen(events.add);

    await reconciler.start(
      applyEntitlement: (_) async {
        applied++;
      },
      onNewlyUnlocked: (codes) {
        publishes++;
        return presentation.future;
      },
    );
    billing.emit(_purchase());
    await pumpEventQueue();

    expect(publishes, 1);
    expect(events.where((event) => event.isVerified), isEmpty);

    presentation.complete();
    await pumpEventQueue();

    expect(events.where((event) => event.isVerified), hasLength(1));
    expect(publishes, 1, reason: 'satu publish per pembelian');
    await subscription.cancel();
  });

  test('presenter menolak tampil: event sukses tidak menggantung', () async {
    stubVerifySuccess(newlyUnlocked: ['first_pro_member']);
    final reconciler = newReconciler();
    final events = <PurchaseVerificationEvent>[];
    final subscription = reconciler.verificationResults.listen(events.add);

    await reconciler.start(
      applyEntitlement: (_) async {
        applied++;
      },
      // Presenter false ditandai dengan future yang langsung selesai.
      onNewlyUnlocked: (_) async {},
    );
    billing.emit(_purchase());
    await pumpEventQueue();

    expect(events.where((event) => event.isVerified), hasLength(1));
    await subscription.cancel();
  });

  test('tanpa lencana, event sukses tidak menunggu presentasi', () async {
    stubVerifySuccess();
    final reconciler = newReconciler();
    final events = <PurchaseVerificationEvent>[];
    final subscription = reconciler.verificationResults.listen(events.add);

    await reconciler.start(
      applyEntitlement: (_) async {
        applied++;
      },
      onNewlyUnlocked: (_) => Completer<void>().future,
    );
    billing.emit(_purchase());
    await pumpEventQueue();

    expect(events.where((event) => event.isVerified), hasLength(1));
    await subscription.cancel();
  });

  test('restore dengan lencana menunggu presentasi sekali', () async {
    stubVerifySuccess(newlyUnlocked: ['first_pro_member']);
    billing.restoredPurchases = [
      _purchase(status: BillingPurchaseStatus.restored),
    ];
    var publishes = 0;
    final reconciler = newReconciler();
    final presentation = Completer<void>();
    final subscription = reconciler.verificationResults.listen((_) {});

    final starting = reconciler.start(
      applyEntitlement: (_) async {
        applied++;
      },
      onNewlyUnlocked: (_) {
        publishes++;
        return presentation.future;
      },
    );
    await pumpEventQueue();
    expect(publishes, 1);

    presentation.complete();
    await starting;
    await pumpEventQueue();
    expect(publishes, 1);
    await subscription.cancel();
  });

  test('a purchased event verifies without any paywall cubit open', () async {
    stubVerifySuccess();
    final reconciler = newReconciler();
    await start(reconciler);

    billing.emit(_purchase());
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
  });

  test('verify success applies the server entitlement, no extra GET', () async {
    stubVerifySuccess();
    final reconciler = newReconciler();
    await start(reconciler);

    billing.emit(_purchase());
    await pumpEventQueue();

    expect(applied, 1);
    expect(gets, 0);
    verifyNever(() => repository.getEntitlements());
  });

  test('hasPurchases false: start tidak memanggil restore', () async {
    var hasPurchases = false;
    final reconciler = newReconciler();
    await reconciler.start(
      applyEntitlement: (_) async {
        applied++;
      },
      shouldRestorePurchases: () => hasPurchases,
    );

    expect(billing.startCalled, isTrue);
    expect(billing.restoreCalls, 0);

    hasPurchases = true;
    now = now.add(PurchaseReconciler.resumeRefreshInterval);
    await reconciler.onResume();
    expect(billing.restoreCalls, 1);

    hasPurchases = false;
    now = now.add(PurchaseReconciler.resumeRefreshInterval);
    await reconciler.onResume();
    expect(billing.restoreCalls, 1);
  });

  test(
    'pembelian sesi berjalan tetap diverifikasi walau restore digate',
    () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      await reconciler.start(
        applyEntitlement: (_) async {
          applied++;
        },
        shouldRestorePurchases: () => false,
      );
      expect(billing.restoreCalls, 0);

      billing.emit(_purchase());
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
      expect(applied, 1);
    },
  );

  test('resume right after start does not restore twice', () async {
    final reconciler = newReconciler();
    await start(reconciler);

    expect(billing.startCalled, isTrue);
    expect(billing.restoreCalls, 1);

    await reconciler.onResume();
    expect(billing.restoreCalls, 1, reason: 'throttle 30 detik');

    now = now.add(PurchaseReconciler.resumeRefreshInterval);
    await reconciler.onResume();
    expect(billing.restoreCalls, 2);
  });

  test('two concurrent starts reconcile once', () async {
    final reconciler = newReconciler();
    await Future.wait([start(reconciler), start(reconciler)]);

    expect(billing.restoreCalls, 1);
  });

  test('restored purchases from reconciliation are verified', () async {
    stubVerifySuccess();
    billing.restoredPurchases = [
      _purchase(status: BillingPurchaseStatus.restored),
    ];

    await start(newReconciler());
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
    expect(applied, 1);
  });

  test(
    'restored milik akun lain dengan accountId beda tidak diverifikasi',
    () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      final events = <PurchaseVerificationEvent>[];
      final subscription = reconciler.verificationResults.listen(events.add);
      billing.restoredPurchases = [
        _purchase(
          status: BillingPurchaseStatus.restored,
          obfuscatedAccountId: obfuscatedAccountIdFor('akun-lain'),
        ),
      ];

      await start(reconciler);
      await pumpEventQueue();

      verifyNever(
        () => repository.verifyPurchase(
          productId: any(named: 'productId'),
          purchaseToken: any(named: 'purchaseToken'),
          transactionId: any(named: 'transactionId'),
        ),
      );
      expect(events.where((event) => event.isFailed), isEmpty);
      expect(applied, 0);
      await subscription.cancel();
    },
  );

  test('restored dengan accountId sama tetap diverifikasi', () async {
    stubVerifySuccess();
    final reconciler = newReconciler();
    billing.restoredPurchases = [
      _purchase(
        status: BillingPurchaseStatus.restored,
        obfuscatedAccountId: obfuscatedAccountIdFor('user-1'),
      ),
    ];

    await start(reconciler);
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);
    expect(applied, 1);
  });

  test(
    'restored tanpa accountId tetap diverifikasi (fallback server)',
    () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      billing.restoredPurchases = [
        _purchase(status: BillingPurchaseStatus.restored),
      ];

      await start(reconciler);
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
    },
  );

  test(
    'purchased sesi berjalan tetap diverifikasi walau accountId beda',
    () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      await start(reconciler);
      clearInteractions(repository);

      billing.emit(
        _purchase(obfuscatedAccountId: obfuscatedAccountIdFor('akun-lain')),
      );
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
      expect(applied, 1);
    },
  );

  test('a token is not verified twice concurrently', () async {
    final pending = Completer<VerifyPurchaseResult>();
    when(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenAnswer((_) => pending.future);

    await start(newReconciler());
    billing.emit(_purchase());
    billing.emit(_purchase());
    await pumpEventQueue();

    verify(
      () => repository.verifyPurchase(
        productId: _productId,
        purchaseToken: 'token-1',
        transactionId: 'order-1',
      ),
    ).called(1);

    pending.complete(const VerifyPurchaseResult(entitlement: _proEntitlement));
    await pumpEventQueue();
    expect(applied, 1);
  });

  test('after stop no purchase is verified until the next login', () async {
    stubVerifySuccess();
    final reconciler = newReconciler();
    await start(reconciler);
    await reconciler.stop();

    billing.emit(_purchase());
    await pumpEventQueue();

    verifyNever(
      () => repository.verifyPurchase(
        productId: any(named: 'productId'),
        purchaseToken: any(named: 'purchaseToken'),
        transactionId: any(named: 'transactionId'),
      ),
    );
  });

  test('resume before start is a no-op', () async {
    await newReconciler().onResume();

    expect(billing.restoreCalls, 0);
  });

  group('token persistence', () {
    test(
      'a verified token survives a restart and is not re-verified',
      () async {
        stubVerifySuccess();
        final first = newReconciler();
        await start(first);

        billing.emit(_purchase());
        await pumpEventQueue();
        expect(prefs.getStringList('verified_purchase_tokens_user-1'), [
          'token-1',
        ]);

        await first.stop();
        clearInteractions(repository);

        // "Restart": instance baru, sesi sama, toko masih memulihkan token yang
        // sama. Verifikasi dilewati sepenuhnya; tidak ada POST.
        billing.restoredPurchases = [
          _purchase(status: BillingPurchaseStatus.restored),
        ];
        await start(newReconciler());
        await pumpEventQueue();

        verifyNever(
          () => repository.verifyPurchase(
            productId: any(named: 'productId'),
            purchaseToken: any(named: 'purchaseToken'),
            transactionId: any(named: 'transactionId'),
          ),
        );
        expect(gets, 0);
      },
    );

    test(
      'a new token verifies once, then identical restore is skipped',
      () async {
        stubVerifySuccess();
        final reconciler = newReconciler();
        await start(reconciler);

        billing.emit(_purchase(token: 'token-2'));
        await pumpEventQueue();
        billing.emit(_purchase(token: 'token-2'));
        await pumpEventQueue();

        verify(
          () => repository.verifyPurchase(
            productId: _productId,
            purchaseToken: 'token-2',
            transactionId: 'order-1',
          ),
        ).called(1);

        await reconciler.stop();
        clearInteractions(repository);
        billing.restoredPurchases = [
          _purchase(status: BillingPurchaseStatus.restored, token: 'token-2'),
        ];
        await start(newReconciler());
        await pumpEventQueue();

        verifyNever(
          () => repository.verifyPurchase(
            productId: any(named: 'productId'),
            purchaseToken: any(named: 'purchaseToken'),
            transactionId: any(named: 'transactionId'),
          ),
        );
      },
    );

    test(
      'PURCHASE_ALREADY_LINKED: tanpa error, tanpa entitlement, tidak diulang',
      () async {
        when(
          () => repository.verifyPurchase(
            productId: any(named: 'productId'),
            purchaseToken: any(named: 'purchaseToken'),
            transactionId: any(named: 'transactionId'),
          ),
        ).thenThrow(
          const ServerException(
            message: 'Token milik akun lain',
            code: 'PURCHASE_ALREADY_LINKED',
            statusCode: 409,
          ),
        );

        final reconciler = newReconciler();
        final events = <PurchaseVerificationEvent>[];
        final subscription = reconciler.verificationResults.listen(events.add);
        await start(reconciler);
        clearInteractions(repository);

        billing.emit(_purchase());
        await pumpEventQueue();

        expect(events.where((event) => event.isFailed), isEmpty);
        expect(applied, 0);
        verify(
          () => repository.verifyPurchase(
            productId: _productId,
            purchaseToken: 'token-1',
            transactionId: 'order-1',
          ),
        ).called(1);

        // Restore berikutnya pada sesi yang sama tidak mengirim token itu lagi.
        clearInteractions(repository);
        billing.restoredPurchases = [
          _purchase(status: BillingPurchaseStatus.restored),
        ];
        now = now.add(PurchaseReconciler.resumeRefreshInterval);
        await reconciler.onResume();
        await pumpEventQueue();

        verifyNever(
          () => repository.verifyPurchase(
            productId: any(named: 'productId'),
            purchaseToken: any(named: 'purchaseToken'),
            transactionId: any(named: 'transactionId'),
          ),
        );
        expect(prefs.getStringList('verified_purchase_tokens_user-1'), isNull);
        await subscription.cancel();
      },
    );

    test('PURCHASE_ACCOUNT_MISMATCH: tanpa error, tanpa entitlement, tidak diulang', () async {
      when(
        () => repository.verifyPurchase(
          productId: any(named: 'productId'),
          purchaseToken: any(named: 'purchaseToken'),
          transactionId: any(named: 'transactionId'),
        ),
      ).thenThrow(
        const ServerException(
          message: 'Akun pembelian tidak cocok',
          code: 'PURCHASE_ACCOUNT_MISMATCH',
          statusCode: 409,
        ),
      );

      final reconciler = newReconciler();
      final events = <PurchaseVerificationEvent>[];
      final subscription = reconciler.verificationResults.listen(events.add);
      await start(reconciler);
      clearInteractions(repository);

      billing.emit(_purchase());
      await pumpEventQueue();

      expect(events.where((event) => event.isFailed), isEmpty);
      expect(applied, 0);
      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);

      clearInteractions(repository);
      billing.restoredPurchases = [
        _purchase(status: BillingPurchaseStatus.restored),
      ];
      now = now.add(PurchaseReconciler.resumeRefreshInterval);
      await reconciler.onResume();
      await pumpEventQueue();

      verifyNever(
        () => repository.verifyPurchase(
          productId: any(named: 'productId'),
          purchaseToken: any(named: 'purchaseToken'),
          transactionId: any(named: 'transactionId'),
        ),
      );
      await subscription.cancel();
    });

    test('setelah stop, token asing boleh diverifikasi lagi', () async {
      when(
        () => repository.verifyPurchase(
          productId: any(named: 'productId'),
          purchaseToken: any(named: 'purchaseToken'),
          transactionId: any(named: 'transactionId'),
        ),
      ).thenThrow(
        const ServerException(
          message: 'Token milik akun lain',
          code: 'PURCHASE_ALREADY_LINKED',
          statusCode: 409,
        ),
      );

      final reconciler = newReconciler();
      await start(reconciler);
      billing.emit(_purchase());
      await pumpEventQueue();

      await reconciler.stop();
      clearInteractions(repository);
      stubVerifySuccess();
      billing.restoredPurchases = const [];

      await reconciler.start(
        applyEntitlement: (_) async {
          applied++;
        },
      );
      await pumpEventQueue();
      billing.emit(_purchase());
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
      expect(applied, 1);
    });

    test('failed verify does not persist the token', () async {
      when(
        () => repository.verifyPurchase(
          productId: any(named: 'productId'),
          purchaseToken: any(named: 'purchaseToken'),
          transactionId: any(named: 'transactionId'),
        ),
      ).thenThrow(
        const ServerException(
          message: 'Receipt tidak valid',
          code: 'PURCHASE_RECEIPT_INVALID',
          statusCode: 422,
        ),
      );

      final reconciler = newReconciler();
      await start(reconciler);
      billing.emit(_purchase());
      await pumpEventQueue();

      expect(prefs.getStringList('verified_purchase_tokens_user-1'), isNull);
      expect(applied, 0);

      // Sesi berikutnya harus mencoba lagi, bukan melewati verifikasi.
      await reconciler.stop();
      clearInteractions(repository);
      stubVerifySuccess();
      billing.restoredPurchases = [
        _purchase(status: BillingPurchaseStatus.restored),
      ];
      await start(newReconciler());
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: any(named: 'productId'),
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
    });

    test('another user does not reuse the previous user tokens', () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      await start(reconciler);
      billing.emit(_purchase());
      await pumpEventQueue();
      await reconciler.stop();
      clearInteractions(repository);

      // Ganti akun tanpa logout penuh: reconciler harus memuat daftar akun
      // yang sedang login, bukan token akun sebelumnya.
      session.user = testUser('user-2');
      billing.restoredPurchases = [
        _purchase(status: BillingPurchaseStatus.restored),
      ];
      await start(newReconciler());
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
    });
  });
  group('pemilihan pembelian aktif terbaru', () {
    test('old and new token in one batch verify only the newest', () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      await start(reconciler);
      clearInteractions(repository);

      billing.emit(_purchase(token: 'token-old', transactionDate: '1000'));
      billing.emit(_purchase(token: 'token-new', transactionDate: '2000'));
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-new',
          transactionId: 'order-1',
        ),
      ).called(1);
      verifyNever(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-old',
          transactionId: 'order-1',
        ),
      );
    });

    test('a token older than the processed one is not verified', () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      await start(reconciler);
      clearInteractions(repository);

      billing.emit(_purchase(token: 'token-new', transactionDate: '2000'));
      await pumpEventQueue();
      billing.emit(_purchase(token: 'token-old', transactionDate: '1000'));
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-new',
          transactionId: 'order-1',
        ),
      ).called(1);
      verifyNever(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-old',
          transactionId: 'order-1',
        ),
      );
    });

    test('restore replay does not add another verify', () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      await start(reconciler);

      billing.restoredPurchases = [
        _purchase(status: BillingPurchaseStatus.restored, token: 'token-1'),
      ];
      await reconciler.onResume();
      await pumpEventQueue();
      expect(billing.restoreCalls, 1);

      now = now.add(PurchaseReconciler.resumeRefreshInterval);
      await reconciler.onResume();
      await pumpEventQueue();

      expect(billing.restoreCalls, 2);
      verify(
        () => repository.verifyPurchase(
          productId: _productId,
          purchaseToken: 'token-1',
          transactionId: 'order-1',
        ),
      ).called(1);
    });

    test('products are selected independently', () async {
      stubVerifySuccess();
      final reconciler = newReconciler();
      await start(reconciler);
      clearInteractions(repository);

      billing.emit(
        _purchase(
          productId: 'qurafy_pro_monthly',
          token: 'token-monthly',
          transactionDate: '1000',
        ),
      );
      billing.emit(
        _purchase(
          productId: 'qurafy_pro_yearly',
          token: 'token-yearly',
          transactionDate: '500',
        ),
      );
      await pumpEventQueue();

      verify(
        () => repository.verifyPurchase(
          productId: 'qurafy_pro_monthly',
          purchaseToken: 'token-monthly',
          transactionId: 'order-1',
        ),
      ).called(1);
      verify(
        () => repository.verifyPurchase(
          productId: 'qurafy_pro_yearly',
          purchaseToken: 'token-yearly',
          transactionId: 'order-1',
        ),
      ).called(1);
    });
  });
}
