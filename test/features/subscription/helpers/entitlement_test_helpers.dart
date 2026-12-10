import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/auth/domain/entities/auth_token.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/subscription/data/datasources/entitlement_local_data_source.dart';
import 'package:qurafy_app/features/subscription/domain/entities/verify_purchase_result.dart';
import 'package:qurafy_app/features/subscription/data/models/cached_entitlements.dart';
import 'package:qurafy_app/features/subscription/data/models/entitlements_model.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/resolve_entitlement_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';

/// Cache entitlement in-memory untuk test.
///
/// Test widget tidak butuh `SharedPreferences`: mereka hanya menguji perilaku
/// gating. Slot di sini mengikuti kontrak data source asli sehingga test yang
/// memang ingin menguji jalur cache bisa mengisinya lebih dulu.
class InMemoryEntitlementLocalDataSource implements EntitlementLocalDataSource {
  final Map<String, CachedEntitlements> _cache = {};

  @override
  Future<CachedEntitlements?> getCached(String userId) async => _cache[userId];

  @override
  Future<void> save(String userId, EntitlementsModel entitlements) async {
    _cache[userId] = CachedEntitlements(
      entitlements: entitlements,
      cachedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<void> clear(String userId) async {
    _cache.remove(userId);
  }

  @override
  Future<List<String>> cachedUserIds() async => _cache.keys.toList();
}

/// Sesi palsu: satu pengguna tetap yang dianggap sedang login.
///
/// `EntitlementCubit` membaca identitas dari sesi tersimpan, jadi test perlu
/// menyediakan `GetCurrentUserUseCase` yang menjawab.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user});

  User? user;

  @override
  Future<User?> getCurrentUser() async => user;

  @override
  Future<bool> isAuthenticated() async => user != null;

  @override
  Future<User> signInWithGoogle() async =>
      user ?? (throw UnimplementedError('tidak dipakai di test ini'));

  @override
  Future<AuthToken> refreshToken(String refreshToken) =>
      throw UnimplementedError('tidak dipakai di test ini');

  @override
  Future<void> logout() async => user = null;
}

User testUser(String id) => User(
  id: id,
  firebaseUid: 'firebase-$id',
  name: 'Pengguna $id',
  email: '$id@example.com',
);

/// Membangun [EntitlementCubit] dengan use case asli di atas [repository].
///
/// [getEntitlements] bisa diisi mock bila test ingin mengendalikan jawaban
/// server secara langsung; cache tetap memakai [repository]. [session]
/// menentukan siapa yang dianggap sedang login, dan bisa diubah di tengah test
/// untuk mensimulasikan ganti akun.
EntitlementCubit buildEntitlementCubit(
  SubscriptionRepository repository, {
  FakeAuthRepository? session,
  String currentUserId = 'user-1',
}) {
  return EntitlementCubit(
    ResolveEntitlementUseCase(repository),
    GetCurrentUserUseCase(
      session ?? FakeAuthRepository(user: testUser(currentUserId)),
    ),
  );
}

/// Snapshot Pro tanpa `expiresAt` — masa aktif dianggap tak terbatas.
const proEntitlement = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
  features: ['analytics_history', 'weekly_recap', 'unlimited_pause'],
);

const freeEntitlement = Entitlement();

/// Repository palsu untuk test widget: cache di memori, server bisa disetel.
class FakeEntitlementRepository implements SubscriptionRepository {
  @override
  Future<List<SubscriptionHistoryEntry>> getHistory({int limit = 20}) async =>
      const [];

  FakeEntitlementRepository({this.entitlement = freeEntitlement});

  Entitlement entitlement;

  /// Lencana yang dikirim server pada fetch berikutnya.
  List<String> newlyUnlocked = const [];

  /// Bila `true`, panggilan server melempar, mensimulasikan offline.
  bool serverDown = false;

  int getEntitlementsCalls = 0;

  final List<List<String>> acknowledgedCodes = [];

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
  Future<void> acknowledgeEntitlementTrophies(List<String> codes) async {
    acknowledgedCodes.add(codes);
  }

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
