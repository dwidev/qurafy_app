import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/entitlement.dart';
import '../repositories/subscription_repository.dart';

/// Menentukan status entitlement pengguna: dari cache bila masih segar, atau
/// dari server bila cache basi/belum ada.
///
/// Seluruh aturan "kapan cache dipakai, kapan server ditanya" hidup di sini
/// supaya lapisan presentasi tidak perlu tahu asal datanya, dan tidak pernah
/// menyentuh repository. Pemanggil cukup menerima [EntitlementOutcome] lalu
/// menampilkannya.
///
/// Urutannya penting:
/// 1. Buang cache milik akun selain [ResolveEntitlementParams.userId]. Satu
///    perangkat hanya punya satu sesi, tetapi logout tidak selalu tuntas —
///    `AuthRepository.logout` bisa gagal di tengah atau aplikasi ditutup paksa.
///    Sisa cache akun sebelumnya tidak boleh terbaca akun baru, karena itu
///    membuat akun Gratis mewarisi tier Pro dan mengirim aksi yang ditolak
///    server (`422`).
/// 2. Dengan [ResolveEntitlementParams.force], cache dilewati sepenuhnya dan
///    server selalu ditanya — dipakai saat klien punya alasan kuat untuk tidak
///    mempercayai cache-nya.
/// 3. Tanpa `force`, cache yang masih segar adalah jawaban final; server tidak
///    dipanggil.
/// 4. Selain itu server ditanya, dan hasilnya ditulis ke cache.
@injectable
class ResolveEntitlementUseCase
    extends UseCase<EntitlementOutcome, ResolveEntitlementParams> {
  final SubscriptionRepository _repository;

  const ResolveEntitlementUseCase(this._repository);

  /// Menentukan hasil resolusi untuk [params].
  ///
  /// Bila `force` aktif, jalur ini tidak menyentuh cache sama sekali: server
  /// akan menimpa nilainya, jadi membaca cache hanya menambah kerja dan
  /// menunda jawaban. Konsekuensinya kegagalan server tidak membawa snapshot
  /// apa pun; pemanggil yang mempertahankan nilai terakhirnya.
  ///
  /// Tanpa `force`, cache akun lain dibuang lebih dulu, lalu cache milik
  /// pengguna ini dipakai sebagai jawaban final bila masih segar. Selain itu
  /// server ditanya.
  @override
  Future<EntitlementOutcome> processCall(
    ResolveEntitlementParams params,
  ) async {
    final userId = params.userId;

    if (params.force) return _fetchFromServer(userId, null);

    await _dropForeignCaches(userId);

    final cached = await _readCache(userId);
    if (cached != null && cached.isFresh()) {
      return EntitlementOutcome(entitlement: cached.entitlement);
    }

    return _fetchFromServer(userId, cached);
  }

  /// Membaca snapshot cache milik [userId] tanpa memanggil server.
  ///
  /// Dipakai pemanggil yang ingin menampilkan sesuatu segera (cold start),
  /// lalu tetap meminta kepastian ke server. `null` berarti belum ada cache.
  Future<CachedEntitlement?> readCached(String userId) async {
    await _dropForeignCaches(userId);
    return _readCache(userId);
  }

  /// Menghapus cache milik [userId], dipakai saat logout.
  ///
  /// Kegagalan sengaja tidak dilaporkan: logout tidak boleh terhalang hanya
  /// karena penyimpanan bermasalah, dan resolusi berikutnya akan membuang sisa
  /// cache akun lain sebelum membaca.
  Future<void> clearCache(String userId) async {
    try {
      await _repository.clearCachedEntitlements(userId);
    } catch (_) {}
  }

  /// Memanggil server lalu menulis hasilnya ke cache.
  ///
  /// Kegagalan mengembalikan snapshot cache terakhir bila ada — menurunkan
  /// pengguna Pro ke Gratis hanya karena satu request gagal adalah regresi —
  /// atau hasil tanpa entitlement bila belum ada data sama sekali.
  Future<EntitlementOutcome> _fetchFromServer(
    String userId,
    CachedEntitlement? cached,
  ) async {
    try {
      final snapshot = await _repository.getEntitlements();
      final entitlement = snapshot.entitlement;
      await _cache(userId, entitlement);
      return EntitlementOutcome(
        entitlement: entitlement,
        newlyUnlocked: snapshot.newlyUnlocked,
      );
    } catch (error) {
      final message = _messageOf(error);
      final code = _codeOf(error);
      if (cached != null) {
        return EntitlementOutcome(
          entitlement: cached.entitlement,
          isStale: true,
          message: message,
          code: code,
        );
      }
      return EntitlementOutcome.failure(message, code: code);
    }
  }

  /// Kegagalan menulis cache tidak menggagalkan hasil: data server sudah benar,
  /// dan paling buruk cache lama terpakai sekali lagi.
  Future<void> _cache(String userId, Entitlement entitlement) async {
    try {
      await _repository.cacheEntitlements(userId, entitlement);
    } catch (_) {}
  }

  /// Membuang cache milik semua akun selain [keep]. Kegagalan menghapus satu
  /// entri tidak menghentikan sisanya.
  Future<void> _dropForeignCaches(String keep) async {
    try {
      final userIds = await _repository.cachedEntitlementUserIds();
      for (final userId in userIds) {
        if (userId == keep) continue;
        await _repository.clearCachedEntitlements(userId);
      }
    } catch (_) {}
  }

  /// Cache milik [userId], atau `null` bila belum ada. Kegagalan dibaca sebagai
  /// "tidak ada cache": tampilan boleh kosong sebentar, tetapi tidak boleh
  /// gagal diam-diam menjadi Pro.
  Future<CachedEntitlement?> _readCache(String userId) async {
    try {
      return await _repository.readCachedEntitlements(userId);
    } catch (_) {
      return null;
    }
  }

  /// Pesan yang aman ditampilkan: pesan exception sudah terlokalisasi oleh
  /// interceptor API; error lain tidak punya copy untuk pengguna.
  static String _messageOf(Object error) {
    if (error is ServerException) return error.message;
    if (error is UnauthorizedException) return error.message;
    if (error is NetworkException) return error.message;
    if (error is CacheException) return error.message;
    return '';
  }

  static String? _codeOf(Object error) {
    if (error is ServerException) return error.code;
    if (error is UnauthorizedException) return error.code;
    if (error is NetworkException) return error.code;
    if (error is CacheException) return error.code;
    return 'UNEXPECTED_ERROR';
  }
}

/// Parameter resolusi: [userId] adalah pemilik cache yang dipertahankan.
class ResolveEntitlementParams extends Equatable {
  final String userId;

  /// `true` untuk melewati cache dan selalu menanyakan server. Dipakai saat
  /// klien tidak lagi mempercayai nilai yang tersimpan, misalnya setelah
  /// pengguna meminta penyegaran eksplisit dari layar langganan.
  final bool force;

  const ResolveEntitlementParams(this.userId, {this.force = false});

  @override
  List<Object?> get props => [userId, force];
}

/// Hasil akhir yang siap ditampilkan: entitlement plus penanda bila nilai itu
/// belum terkonfirmasi server.
class EntitlementOutcome extends Equatable {
  final Entitlement? entitlement;

  /// Lencana baru dari response server; kosong pada hasil cache/kegagalan.
  final List<String> newlyUnlocked;

  /// `true` bila [entitlement] berasal dari cache lama karena server gagal
  /// dihubungi.
  final bool isStale;

  /// Pesan kegagalan; hanya terisi bila [entitlement] null atau [isStale].
  final String? message;

  /// Kode kegagalan stabil, dipakai presentasi untuk memilih copy lokal.
  final String? code;

  const EntitlementOutcome({
    required this.entitlement,
    this.newlyUnlocked = const [],
    this.isStale = false,
    this.message,
    this.code,
  });

  /// Tidak ada data yang bisa ditampilkan.
  const EntitlementOutcome.failure(String this.message, {this.code})
    : entitlement = null,
      newlyUnlocked = const [],
      isStale = false;

  @override
  List<Object?> get props => [
    entitlement,
    newlyUnlocked,
    isStale,
    message,
    code,
  ];
}
