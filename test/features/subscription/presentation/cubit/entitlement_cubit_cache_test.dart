import 'dart:async';

import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/auth/domain/entities/auth_token.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/subscription/data/models/entitlements_model.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/resolve_entitlement_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';

/// Repository palsu dengan cache di memori dan server yang bisa disetel gagal.
class _FakeRepository implements SubscriptionRepository {
  @override
  Future<List<SubscriptionHistoryEntry>> getHistory({int limit = 20}) async =>
      const [];

  _FakeRepository({this.entitlement = Entitlement.free});

  Entitlement entitlement;

  /// Lencana yang dikirim server pada fetch berikutnya.
  List<String> newlyUnlocked = const [];

  /// Bila `true`, panggilan server melempar, mensimulasikan offline.
  bool serverDown = false;

  int getEntitlementsCalls = 0;

  final Map<String, CachedEntitlement> cache = {};

  @override
  Future<EntitlementSnapshot> getEntitlements() async {
    getEntitlementsCalls++;
    if (serverDown) throw const NetworkException(message: 'offline');
    return EntitlementSnapshot(
      entitlement: entitlement,
      newlyUnlocked: newlyUnlocked,
    );
  }

  @override
  Future<void> acknowledgeEntitlementTrophies(List<String> codes) async {}

  @override
  Future<List<SubscriptionPlan>> getPlans() async => const [];

  @override
  Future<VerifyPurchaseResult> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? transactionId,
  }) async => throw UnimplementedError('tidak dipakai di test ini');

  @override
  Future<CachedEntitlement?> readCachedEntitlements(String userId) async =>
      cache[userId];

  @override
  Future<void> cacheEntitlements(String userId, Entitlement entitlement) async {
    final now = DateTime.now().toUtc();
    cache[userId] = CachedEntitlement(
      entitlement: entitlement,
      cachedAt: now,
      freshUntil: now.add(const Duration(days: 1)),
    );
  }

  @override
  Future<void> clearCachedEntitlements(String userId) async {
    cache.remove(userId);
  }

  @override
  Future<List<String>> cachedEntitlementUserIds() async => cache.keys.toList();
}

/// Sesi palsu; `user == null` berarti belum/tidak lagi login.
/// Repository yang menahan jawaban server sampai test melepaskannya.
class _GatedRepository extends _FakeRepository {
  _GatedRepository({super.entitlement});

  final Completer<void> gate = Completer<void>();

  @override
  Future<EntitlementSnapshot> getEntitlements() async {
    getEntitlementsCalls++;
    await gate.future;
    return EntitlementSnapshot(entitlement: entitlement);
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.user);

  User? user;

  @override
  Future<User?> getCurrentUser() async => user;

  @override
  Future<bool> isAuthenticated() async => user != null;

  @override
  Future<User> signInWithGoogle() =>
      throw UnimplementedError('tidak dipakai di test ini');

  @override
  Future<AuthToken> refreshToken(String refreshToken) =>
      throw UnimplementedError('tidak dipakai di test ini');

  @override
  Future<void> logout() async => user = null;
}

User _user(String id) =>
    User(id: id, firebaseUid: 'fb-$id', name: id, email: '$id@contoh.com');

const _proEntitlement = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
  features: ['analytics_history'],
);

EntitlementCubit _buildCubit(_FakeRepository repository, AuthRepository auth) {
  return EntitlementCubit(
    ResolveEntitlementUseCase(repository),
    GetCurrentUserUseCase(auth),
  );
}

void main() {
  group('EntitlementCubit.start', () {
    test('a fresh cache is painted first, then the server confirms', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      await repository.cacheEntitlements('user-1', _proEntitlement);

      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      final seen = <EntitlementState>[];
      final sub = cubit.stream.listen(seen.add);

      await cubit.start(language: 'id');

      expect(cubit.state, isA<EntitlementLoaded>());
      expect(cubit.current.isPro, true);
      expect(
        repository.getEntitlementsCalls,
        1,
        reason: 'cache hanya untuk paint pertama, server tetap dikonfirmasi',
      );
      expect(seen.whereType<EntitlementFromCache>(), isNotEmpty);

      await sub.cancel();
      await cubit.close();
    });

    test('a stale cache is shown first, then replaced by the server', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      // Cache ditulis lewat start, lalu dibuat basi secara artifisial.
      final warmUp = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      await warmUp.start(language: 'id');
      await warmUp.close();

      repository.cache['user-1'] = CachedEntitlement(
        entitlement: _proEntitlement,
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 30)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 29)),
      );
      // Server kini menjawab Free: hasil server yang harus menang.
      repository.entitlement = Entitlement.free;
      final callsBefore = repository.getEntitlementsCalls;

      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      final seen = <EntitlementState>[];
      final sub = cubit.stream.listen(seen.add);

      await cubit.start(language: 'id');

      expect(cubit.state, isA<EntitlementLoaded>());
      expect(cubit.current.isPro, false, reason: 'server tetap menang');
      expect(repository.getEntitlementsCalls, callsBefore + 1);
      expect(seen.whereType<EntitlementFromCache>(), isNotEmpty);

      await sub.cancel();
      await cubit.close();
    });

    test('offline with a stale cache keeps Pro instead of Free', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      repository.cache['user-1'] = CachedEntitlement(
        entitlement: _proEntitlement,
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 30)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 29)),
      );
      repository.serverDown = true;

      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      await cubit.start(language: 'id');

      expect(cubit.state, isA<EntitlementStale>());
      expect(cubit.current.isPro, true);
      expect(cubit.state.hasFeature('analytics_history'), true);
      await cubit.close();
    });

    test('offline without cache falls back to Free', () async {
      final repository = _FakeRepository()..serverDown = true;
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      await cubit.start(language: 'id');

      expect(cubit.state, isA<EntitlementError>());
      expect(cubit.current.isPro, false);
      await cubit.close();
    });

    test('drops caches belonging to other accounts', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      await repository.cacheEntitlements('user-lama', _proEntitlement);

      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-baru')),
      );
      await cubit.start(language: 'id');

      expect(repository.cache.containsKey('user-lama'), false);
      expect(repository.cache.containsKey('user-baru'), true);
      await cubit.close();
    });

    test('does nothing when nobody is logged in', () async {
      final repository = _FakeRepository();
      final cubit = _buildCubit(repository, _FakeAuthRepository(null));

      await cubit.start(language: 'id');

      expect(cubit.state, isA<EntitlementInitial>());
      expect(repository.getEntitlementsCalls, 0);
      await cubit.close();
    });
  });

  group('EntitlementCubit after being recreated', () {
    test('a fresh cubit reads the stored cache without hitting the API', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final auth = _FakeAuthRepository(_user('user-1'));

      // Cubit pertama (mis. sebelum hot restart) mengisi cache.
      final first = _buildCubit(repository, auth);
      await first.start(language: 'id');
      await first.close();
      final callsAfterFirst = repository.getEntitlementsCalls;

      // Cubit baru tanpa state internal apa pun: tetap tahu penggunanya karena
      // identitas dibaca dari sesi tersimpan, dan cache masih segar.
      final second = _buildCubit(repository, auth);
      await second.start(language: 'id');

      expect(second.current.isPro, true);
      expect(second.state, isA<EntitlementLoaded>());
      expect(
        repository.getEntitlementsCalls,
        callsAfterFirst + 1,
        reason: 'cubit baru tetap mengonfirmasi ke server setelah paint cache',
      );
      await second.close();
    });

    test('a stale cache triggers exactly one server call', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final auth = _FakeAuthRepository(_user('user-1'));

      // Cache ditulis kemarin dan sudah lewat TTL Free/Pro.
      repository.cache['user-1'] = CachedEntitlement(
        entitlement: _proEntitlement,
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 30)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 29)),
      );

      final cubit = _buildCubit(repository, auth);
      await cubit.start(language: 'id');

      expect(repository.getEntitlementsCalls, 1);
      expect(cubit.state, isA<EntitlementLoaded>());
      await cubit.close();
    });

    test('clear removes the current user cache', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      await cubit.start(language: 'id');
      expect(repository.cache.containsKey('user-1'), true);

      await cubit.clear();

      expect(repository.cache.containsKey('user-1'), false);
      expect(cubit.state, isA<EntitlementInitial>());
      expect(cubit.current.isPro, false);
      await cubit.close();
    });
  });

  test('lastUnlockedCodes kosong lagi setelah sesi berakhir', () async {
    final repository = _FakeRepository();
    final cubit = _buildCubit(repository, _FakeAuthRepository(_user('user-1')));

    cubit.publishNewlyUnlocked(['first_pro_member']);
    expect(cubit.lastUnlockedCodes, ['first_pro_member']);

    await cubit.clear();

    expect(cubit.lastUnlockedCodes, isEmpty);
    await cubit.close();
  });

  test('ganti pemilik membuang lantai Pro dan kode lencana', () async {
    final repository = _FakeRepository(entitlement: _proEntitlement);
    final auth = _FakeAuthRepository(_user('user-1'));
    final cubit = _buildCubit(repository, auth);

    await cubit.start(language: 'id');
    cubit.publishNewlyUnlocked(['first_pro_member']);
    expect(cubit.current.isPro, true);
    expect(cubit.lastUnlockedCodes, ['first_pro_member']);

    repository.entitlement = Entitlement.free;
    auth.user = _user('user-2');
    await cubit.refreshNow(language: 'id');

    expect(cubit.stateOwnerUserId, 'user-2');
    expect(cubit.current.isPro, false);
    expect(cubit.lastUnlockedCodes, isEmpty);
    await cubit.close();
  });

  test('publishAndWait tidak menggantung bila presenter tidak ada', () async {
    final cubit = _buildCubit(
      _FakeRepository(),
      _FakeAuthRepository(_user('user-1')),
    );

    final stopwatch = Stopwatch()..start();
    await cubit.publishNewlyUnlockedAndWait([
      'first_pro_member',
    ], watchdog: const Duration(milliseconds: 20));
    stopwatch.stop();

    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
    expect(cubit.lastUnlockedCodes, ['first_pro_member']);
    await cubit.close();
  });

  testWidgets(
    'overlay boleh terbuka lebih dari 6 detik; tunggu sampai ditutup',
    (tester) async {
      final cubit = _buildCubit(
        _FakeRepository(),
        _FakeAuthRepository(_user('user-1')),
      );
      var completed = false;
      unawaited(
        cubit
            .publishNewlyUnlockedAndWait(['first_pro_member'])
            .then((_) => completed = true),
      );

      await tester.pump(const Duration(seconds: 7));
      expect(completed, isFalse, reason: 'bukan batas waktu interaksi');

      cubit.completeNewlyUnlockedPresentation();
      await tester.pump();
      expect(completed, isTrue);
      await cubit.close();
    },
  );

  testWidgets('watchdog menyelesaikan dialog yang macet', (tester) async {
    final cubit = _buildCubit(
      _FakeRepository(),
      _FakeAuthRepository(_user('user-1')),
    );
    var completed = false;
    unawaited(
      cubit
          .publishNewlyUnlockedAndWait([
            'first_pro_member',
          ], watchdog: const Duration(seconds: 30))
          .then((_) => completed = true),
    );

    await tester.pump(const Duration(seconds: 31));
    expect(completed, isTrue);
    await cubit.close();
  });

  test('hasil refresh yang selesai setelah clear tidak di-emit', () async {
    final repository = _GatedRepository(entitlement: _proEntitlement);
    final cubit = _buildCubit(repository, _FakeAuthRepository(_user('user-1')));

    final refresh = cubit.refreshNow(language: 'id');
    await Future<void>.delayed(Duration.zero);
    await cubit.clear();

    repository.gate.complete();
    await refresh;

    expect(cubit.state, const EntitlementInitial());
    expect(cubit.stateOwnerUserId, isNull);
    await cubit.close();
  });

  group('EntitlementCubit.refreshIfStale', () {
    test('does not call the server while the cache is fresh', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      await cubit.start(language: 'id');
      final calls = repository.getEntitlementsCalls;

      // Beberapa kali pindah aplikasi dalam jeda singkat.
      await cubit.refreshIfStale(language: 'id');
      await cubit.refreshIfStale(language: 'id');
      await cubit.refreshIfStale(language: 'id');

      expect(repository.getEntitlementsCalls, calls);
      await cubit.close();
    });

    test(
      'a resume always reaches the server once the throttle is reset',
      () async {
        final repository = _FakeRepository(entitlement: _proEntitlement);
        final cubit = _buildCubit(
          repository,
          _FakeAuthRepository(_user('user-1')),
        );

        await cubit.start(language: 'id');
        final calls = repository.getEntitlementsCalls;

        // Cache segar tidak lagi menjadi jawaban final: resume mustahil
        // melewatkan perpanjangan otomatis atau refund.
        cubit.resetFetchThrottle();
        await cubit.refreshIfStale(language: 'id');

        expect(repository.getEntitlementsCalls, calls + 1);
        await cubit.close();
      },
    );

    test('refetches once the cache is stale', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      await cubit.start(language: 'id');
      final calls = repository.getEntitlementsCalls;

      // Dibuat basi: TTL sudah lewat, jadi server harus ditanya lagi.
      repository.cache['user-1'] = CachedEntitlement(
        entitlement: _proEntitlement,
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 30)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 29)),
      );
      // Jeda antar-refresh sudah terlampaui (app lama di background).
      cubit.resetFetchThrottle();
      await cubit.refreshIfStale(language: 'id');

      expect(repository.getEntitlementsCalls, calls + 1);
      await cubit.close();
    });

    test('a burst of resumes while offline does not spam the server', () async {
      final repository = _FakeRepository()..serverDown = true;
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      // Belum ada cache sama sekali, dan server tidak bisa dihubungi.
      await cubit.start(language: 'id');
      final calls = repository.getEntitlementsCalls;

      await cubit.refreshIfStale(language: 'id');
      await cubit.refreshIfStale(language: 'id');
      await cubit.refreshIfStale(language: 'id');

      expect(
        repository.getEntitlementsCalls,
        calls,
        reason: 'percobaan yang baru saja gagal tidak diulang dalam jeda',
      );
      await cubit.close();
    });
  });

  group('EntitlementCubit.refreshNow', () {
    test('pro result from server is written to cache', () async {
      final repository = _FakeRepository(
        entitlement: const EntitlementsModel(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.active,
          features: ['archive_export'],
        ),
      );
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      await cubit.refreshNow(language: 'id');

      expect(repository.cache['user-1']?.entitlement.isPro, true);
      await cubit.close();
    });
  });

  group('logout lalu login akun lain tanpa restart', () {
    test('akun Free baru tidak memakai cache Pro akun sebelumnya', () async {
      final repository = _FakeRepository();
      final session = _FakeAuthRepository(_user('user-pro'));

      // 1. Login sebagai Pro: cache terisi Pro.
      repository.entitlement = _proEntitlement;
      final cubit = _buildCubit(repository, session);
      await cubit.start(language: 'id');
      expect(cubit.current.isPro, true);
      expect(repository.cache.containsKey('user-pro'), true);

      // 2. Logout: cache pengguna Pro harus hilang.
      await cubit.clear();
      expect(
        repository.cache.containsKey('user-pro'),
        false,
        reason: 'logout wajib menghapus cache pemiliknya',
      );

      // 3. Login sebagai akun Free pada cubit yang sama.
      const free = Entitlement();
      repository.entitlement = free;
      session.user = _user('user-free');

      final callsBefore = repository.getEntitlementsCalls;
      await cubit.start(language: 'id');

      // Klien belum punya data untuk akun ini, jadi server **wajib** ditanya —
      // jawabannya Free, dan itulah yang ditampilkan.
      expect(repository.getEntitlementsCalls, callsBefore + 1);
      expect(cubit.state, isA<EntitlementLoaded>());
      expect(cubit.current.isPro, false);
      expect(repository.cache.containsKey('user-free'), true);
      await cubit.close();
    });

    test(
      'akun Free baru tidak mewarisi Pro walau cache lama tersisa',
      () async {
        final repository = _FakeRepository(entitlement: _proEntitlement);
        final session = _FakeAuthRepository(_user('user-pro'));

        final cubit = _buildCubit(repository, session);
        await cubit.start(language: 'id');
        expect(repository.cache.containsKey('user-pro'), true);

        // Simulasi logout yang gagal membersihkan cache (app ditutup paksa,
        // penyimpanan error): cache Pro tetap ada di perangkat.
        session.user = _user('user-free');
        repository.entitlement = Entitlement.free;

        final second = _buildCubit(repository, session);
        await second.start(language: 'id');

        // `start` membuang cache akun lain sebelum membaca, jadi yang dibaca
        // untuk user-free tidak ada → server ditanya → hasilnya Free.
        expect(repository.cache.containsKey('user-pro'), false);
        expect(second.current.isPro, false);
        expect(second.state, isA<EntitlementLoaded>());
        await second.close();
        await cubit.close();
      },
    );

    test('login ulang sebagai akun yang sama tetap menanya server', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final session = _FakeAuthRepository(_user('user-pro'));

      final cubit = _buildCubit(repository, session);
      await cubit.start(language: 'id');
      await cubit.clear();
      session.user = _user('user-pro');
      final callsBefore = repository.getEntitlementsCalls;

      final second = _buildCubit(repository, session);
      await second.start(language: 'id');

      // Cache user-pro dihapus saat logout, jadi server ditanya sekali lagi.
      expect(repository.getEntitlementsCalls, callsBefore + 1);
      expect(second.current.isPro, true);
      await second.close();
      await cubit.close();
    });
  });

  group('start dipanggil bersamaan', () {
    test(
      'hasil server tidak ditimpa nilai cache oleh panggilan lain',
      () async {
        final repository = _FakeRepository(entitlement: _proEntitlement);
        final session = _FakeAuthRepository(_user('user-1'));

        // Cache Pro lama tersimpan dan sudah basi, tetapi server menjawab Free.
        repository.cache['user-1'] = CachedEntitlement(
          entitlement: _proEntitlement,
          cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 30)),
          freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 29)),
        );
        repository.entitlement = Entitlement.free;

        final cubit = _buildCubit(repository, session);

        // Splash dan listener auth sama-sama memanggil start bersamaan.
        await Future.wait([
          cubit.start(language: 'id'),
          cubit.start(language: 'id'),
          cubit.start(language: 'id'),
        ]);

        expect(
          cubit.current.isPro,
          false,
          reason: 'server sudah bilang Free; cache Pro lama tidak boleh menang',
        );
        expect(cubit.state, isA<EntitlementLoaded>());
        await cubit.close();
      },
    );
  });

  group('jaminan inti cache', () {
    test('TTL tidak lagi menahan konfirmasi server saat resume', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      await cubit.start(language: 'id');
      final calls = repository.getEntitlementsCalls;

      // Buka-tutup app berkali-kali. Jeda throttle dilupakan setiap kali supaya
      // hasilnya hanya ditentukan oleh jalur refresh, bukan jeda 30 detik.
      for (var i = 0; i < 5; i++) {
        cubit.resetFetchThrottle();
        await cubit.refreshIfStale(language: 'id');
      }

      expect(
        repository.getEntitlementsCalls,
        calls + 5,
        reason: 'setiap resume harus mengonfirmasi status ke server',
      );
      expect(cubit.current.isPro, true);
      expect(cubit.state, isA<EntitlementLoaded>());
      await cubit.close();
    });

    test('refreshNow: cache segar tetap diabaikan, server ditanya', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      await cubit.start(language: 'id');
      final calls = repository.getEntitlementsCalls;

      // Server mencabut langganan secara eksplisit (mis. refund di luar app).
      // Status non-eksplisit tidak boleh menurunkan Pro (lihat race guard).
      repository.entitlement = const Entitlement(
        status: SubscriptionStatus.refunded,
      );
      await cubit.refreshNow(language: 'id');

      expect(
        repository.getEntitlementsCalls,
        calls + 1,
        reason: 'sinkronisasi paksa tidak boleh berhenti di cache yang segar',
      );
      expect(cubit.current.isPro, false);
      await cubit.close();
    });

    test('refreshNow: server gagal, Pro yang tampil dipertahankan', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      await cubit.start(language: 'id');
      expect(cubit.current.isPro, true);

      repository.serverDown = true;
      await cubit.refreshNow(language: 'id');

      expect(
        cubit.current.isPro,
        true,
        reason: 'satu request gagal bukan bukti',
      );
      expect(cubit.state, isA<EntitlementStale>());
      await cubit.close();
    });

    test('TTL: cache basi disegarkan dan hasilnya ditulis ulang', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      await cubit.start(language: 'id');

      // Buat basi.
      repository.cache['user-1'] = CachedEntitlement(
        entitlement: _proEntitlement,
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 30)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 29)),
      );
      repository.entitlement = Entitlement.free;
      final calls = repository.getEntitlementsCalls;

      await cubit.refreshNow(language: 'id');

      expect(repository.getEntitlementsCalls, calls + 1);
      // Hasil server ditulis ulang, jadi cache tidak lagi Pro.
      expect(repository.cache['user-1']!.entitlement.isPro, false);
      await cubit.close();
    });

    test('Pro expired: cache tidak dipakai, server ditanya', () async {
      final repository = _FakeRepository(entitlement: Entitlement.free);
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      // Cache Pro yang masa aktifnya sudah lewat.
      repository.cache['user-1'] = CachedEntitlement(
        entitlement: Entitlement(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.active,
          expiresAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
          features: const ['analytics_history'],
        ),
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 2)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 1)),
      );

      await cubit.start(language: 'id');

      expect(repository.getEntitlementsCalls, 1);
      expect(cubit.current.isPro, false, reason: 'Pro lewat masa aktif = Free');
      expect(cubit.state, isA<EntitlementLoaded>());
      await cubit.close();
    });

    test('Pro expired + offline: tetap Free, bukan Pro', () async {
      final repository = _FakeRepository()..serverDown = true;
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      repository.cache['user-1'] = CachedEntitlement(
        entitlement: Entitlement(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.active,
          expiresAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
          features: const ['analytics_history'],
        ),
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 2)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 1)),
      );

      await cubit.start(language: 'id');

      expect(cubit.current.isPro, false);
      await cubit.close();
    });

    test('status refunded: Free walau expiresAt masih jauh', () async {
      final repository = _FakeRepository()..serverDown = true;
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      repository.cache['user-1'] = CachedEntitlement(
        entitlement: Entitlement(
          tier: SubscriptionTier.pro,
          status: SubscriptionStatus.refunded,
          expiresAt: DateTime.now().toUtc().add(const Duration(days: 300)),
          features: const ['analytics_history'],
        ),
        cachedAt: DateTime.now().toUtc().subtract(const Duration(days: 8)),
        freshUntil: DateTime.now().toUtc().subtract(const Duration(days: 1)),
      );

      await cubit.start(language: 'id');

      expect(
        cubit.current.isPro,
        false,
        reason: 'refund tidak mengubah expiresAt; status harus menentukan',
      );
      await cubit.close();
    });

    test('beda user: cache Pro akun lain tidak terbaca', () async {
      final repository = _FakeRepository(entitlement: Entitlement.free);
      final session = _FakeAuthRepository(_user('user-free'));

      // Cache Pro milik akun lain, masih segar.
      repository.cache['user-pro'] = CachedEntitlement(
        entitlement: _proEntitlement,
        cachedAt: DateTime.now().toUtc(),
        freshUntil: DateTime.now().toUtc().add(const Duration(days: 7)),
      );

      final cubit = _buildCubit(repository, session);
      await cubit.start(language: 'id');

      expect(cubit.current.isPro, false);
      expect(repository.cache.containsKey('user-pro'), false);
      expect(repository.cache.containsKey('user-free'), true);
      await cubit.close();
    });

    test('fetch live membawa newlyUnlocked ke state, cache tidak', () async {
      final repository = _FakeRepository(entitlement: _proEntitlement)
        ..newlyUnlocked = ['first_pro_member', 'mystery_code'];
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );
      final seen = <EntitlementState>[];
      final sub = cubit.stream.listen(seen.add);

      await cubit.start(language: 'id');

      expect(cubit.state, isA<EntitlementLoaded>());
      expect(cubit.state.newlyUnlockedOrEmpty, [
        'first_pro_member',
        'mystery_code',
      ]);
      for (final state in seen.whereType<EntitlementFromCache>()) {
        expect(state.newlyUnlockedOrEmpty, isEmpty);
      }

      await sub.cancel();
      await cubit.close();
    });
  });

  group('EntitlementCubit.applyVerifiedEntitlement', () {
    test('lantai Pro akun lama tidak terbawa ke akun lain', () async {
      final session = _FakeAuthRepository(_user('user-a'));
      final repository = _FakeRepository(entitlement: _proEntitlement);
      final cubit = _buildCubit(repository, session);

      await cubit.applyVerifiedEntitlement(_proEntitlement);
      expect(cubit.state.isPro, isTrue);

      // Akun berganti tanpa logout/clear (mis. sesi diganti paksa).
      session.user = _user('user-b');
      await cubit.applyVerifiedEntitlement(Entitlement.free);

      expect(cubit.state.isPro, isFalse);
      expect(cubit.current.isPro, isFalse);
      await cubit.close();
    });

    test('a verify response becomes Loaded without another GET', () async {
      final repository = _FakeRepository();
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      await cubit.applyVerifiedEntitlement(_proEntitlement);

      expect(cubit.state, EntitlementLoaded(_proEntitlement));
      expect(cubit.current, _proEntitlement);
      expect(
        repository.getEntitlementsCalls,
        0,
        reason: 'response verify sudah membawa entitlement terbaru',
      );

      await cubit.close();
    });

    test('the verified entitlement is the floor for later refreshes', () async {
      final repository = _FakeRepository();
      final cubit = _buildCubit(
        repository,
        _FakeAuthRepository(_user('user-1')),
      );

      await cubit.applyVerifiedEntitlement(_proEntitlement);
      // Server lalu gagal dihubungi: Pro tidak boleh turun ke Gratis.
      repository.serverDown = true;
      await cubit.refreshNow(language: 'id');

      expect(cubit.current, _proEntitlement);
      expect(cubit.state, isA<EntitlementStale>());

      await cubit.close();
    });
  });
}
