import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/localization/localized_copy.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/domain/usecases/get_current_user_use_case.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/usecases/resolve_entitlement_use_case.dart';
import 'entitlement_state.dart';

/// Sumber kebenaran status Pro/Free selama aplikasi berjalan.
///
/// Model kerjanya **stale-while-revalidate**: cache dipakai untuk menampilkan
/// sesuatu seketika dan sebagai fallback offline, tetapi tidak pernah menjadi
/// jawaban final saat aplikasi di depan. Status langganan bisa berubah tanpa
/// aksi pengguna (perpanjangan otomatis, refund), jadi server tetap ditanya.
///
/// Kapan server dipanggil:
/// - [start] — login / cold start: cache ditampilkan dulu, lalu server ditanya.
/// - [refreshIfStale] — app kembali ke depan: server ditanya paling sering
///   sekali per [resumeRefreshInterval].
/// - [refreshNow] — sinkronisasi paksa, dipakai saat server menolak aksi Pro
///   (`422`) atau pengguna meminta penyegaran eksplisit.
/// - [clear] — logout: hapus cache pengguna lalu kembali ke `Initial`.
///
/// Identitas pengguna **tidak** disimpan sebagai field cubit. Cubit bisa
/// dibuat ulang (hot restart, provider baru) sementara sesi pengguna tetap
/// sama, jadi setiap operasi membaca `userId` dari sesi tersimpan
/// (`GetCurrentUserUseCase` → cache profil). Dengan begitu tidak ada jendela
/// di mana cubit "lupa" siapa penggunanya lalu diam-diam menampilkan Gratis.
@injectable
class EntitlementCubit extends Cubit<EntitlementState> {
  final ResolveEntitlementUseCase _resolveEntitlement;
  final GetCurrentUserUseCase _getCurrentUser;

  /// Jeda minimum antar-refresh saat app kembali ke depan.
  ///
  /// Cukup pendek supaya perpanjangan otomatis atau refund terlihat pada
  /// resume berikutnya, cukup panjang untuk menahan `resumed` beruntun (pindah
  /// aplikasi, buka notifikasi) agar tidak menjadi badai request.
  static const Duration resumeRefreshInterval = Duration(seconds: 30);

  /// Kapan terakhir kali server **dicoba** dihubungi pada sesi cubit ini.
  ///
  /// Sengaja mencatat percobaan, bukan keberhasilan: perangkat yang offline
  /// akan gagal berulang kali, dan jeda harus dihitung dari percobaan terakhir
  /// supaya `resumed` tidak menjadi badai request.
  DateTime? _lastFetchAttemptAt;

  /// Permintaan refresh yang sedang berjalan (start/refreshIfStale/refreshNow
  /// berbagi satu pipeline).
  Future<void>? _inFlight;

  /// Panggilan [start] yang masih berjalan.
  ///
  /// Splash, listener login, dan gerbang promo bisa memulainya hampir
  /// bersamaan. Satu request sudah cukup: panggilan berikutnya menumpang pada
  /// future yang sama, lalu field ini dikosongkan supaya `start` berikutnya
  /// (mis. setelah ganti akun) tetap memuat ulang.
  Future<void>? _startInFlight;

  /// Nomor urut permintaan. Hasil dengan nomor lebih lama dibuang, sehingga
  /// respons lambat (mis. berisi Free sebelum pembelian) tidak bisa menimpa
  /// hasil terbaru (Pro sesudah verifikasi).
  int _requestSeq = 0;

  /// Kode lencana baru yang perlu ditampilkan, di luar state entitlement.
  ///
  /// Sengaja bukan field state: menambahkan kode tidak boleh menaikkan derajat
  /// state (cache/stale tetap cache/stale) karena cache hanya untuk paint dan
  /// server tetap penentu konfirmasi.
  final StreamController<List<String>> _newlyUnlockedController =
      StreamController<List<String>>.broadcast();

  Completer<void>? _trophyPresentation;

  Stream<List<String>> get newlyUnlockedCodes =>
      _newlyUnlockedController.stream;

  /// Batch kode lencana terakhir yang dipublikasikan pada sesi ini.
  ///
  /// Hanya di memori dan tidak pernah dipersist; [clear] mengosongkannya saat
  /// sesi berakhir, sama seperti stream di atas.
  List<String> get lastUnlockedCodes => List.unmodifiable(_lastUnlockedCodes);
  List<String> _lastUnlockedCodes = const [];

  /// Entitlement terakhir yang dikonfirmasi. Dipakai sebagai lantai: tier Pro
  /// tidak diturunkan oleh kegagalan request atau respons lama; hanya
  /// revoked/expired eksplisit dari server yang boleh menurunkannya.
  Entitlement? _lastConfirmed;

  /// Pemilik state yang sedang dipancarkan. Null hanya untuk [EntitlementInitial].
  String? _stateUserId;

  /// Pemilik state saat ini, untuk pemanggil yang perlu memastikan state itu
  /// milik pengguna aktif (mis. routing setelah login).
  String? get stateOwnerUserId => _stateUserId;

  /// `true` bila [state] aman dipakai untuk [userId].
  ///
  /// [EntitlementInitial] tidak membawa data akun, jadi selalu aman. State lain
  /// harus berasal dari pengguna yang sama; tanpa itu, state akun lama bisa
  /// dipakai untuk routing akun baru.
  bool isStateOwnedBy(String? userId) {
    if (userId == null) return false;
    if (state is EntitlementInitial) return true;
    return _stateUserId == userId;
  }

  /// Menyamakan pemilik state dengan pengguna aktif. Bila berbeda, seluruh
  /// turunan akun lama dibuang sebelum request untuk akun baru berjalan.
  void _syncOwner(String userId) {
    final previous = _stateUserId;
    if (previous != null && previous != userId) {
      _lastConfirmed = null;
      _lastUnlockedCodes = const [];
      _stateUserId = userId;
      if (!isClosed) emit(const EntitlementInitial());
      return;
    }
    _stateUserId = userId;
  }

  EntitlementCubit(this._resolveEntitlement, this._getCurrentUser)
    : super(const EntitlementInitial());

  Entitlement get current =>
      state.entitlementOrNull ?? _lastConfirmed ?? Entitlement.free;

  /// Menyiapkan status pengguna yang sedang login (login / cold start).
  ///
  /// Cache pengguna ditampilkan lebih dulu supaya layar tidak berkedip Gratis,
  /// lalu server selalu ditanya: status Pro bisa berubah tanpa aksi pengguna.
  Future<void> start({required String language}) =>
      _startInFlight ??= _start(language: language)
          .whenComplete(() => _startInFlight = null);

  Future<void> _start({required String language}) async {
    final userId = await _currentUserId();
    if (userId == null) return;

    _syncOwner(userId);

    if (state.entitlementOrNull == null && _lastConfirmed == null) {
      final cached = await _resolveEntitlement.readCached(userId);
      if (!isClosed && cached != null) {
        emit(
          EntitlementFromCache(
            cached.entitlement,
            freshUntil: cached.freshUntil,
          ),
        );
      }
    }

    await _refresh(language: language, force: true);
  }

  /// Menyegarkan status saat app kembali ke depan.
  ///
  /// Bila server baru saja ditanya dalam [resumeRefreshInterval], tidak ada yang
  /// dikerjakan — perpindahan aplikasi tidak boleh menjadi request berulang.
  /// Selain itu server selalu ditanya (`force`): cache yang masih "segar" tidak
  /// boleh menahan status Pro dari perpanjangan otomatis atau refund.
  Future<void> refreshIfStale({required String language}) async {
    if (!_resumeCheckDue()) return;
    await _refresh(language: language, force: true);
  }

  /// Sinkronisasi paksa, mengabaikan TTL cache.
  ///
  /// Dipakai saat klien punya alasan kuat untuk tidak mempercayai cache-nya:
  /// pengguna meminta penyegaran eksplisit dari layar langganan. Aturan
  /// "lewati cache" tetap milik use case lewat `force`, sehingga cubit tidak
  /// pernah berbicara langsung ke repository.
  Future<void> refreshNow({required String language}) =>
      _refresh(language: language, force: true);

  /// Menerapkan entitlement dari jawaban `POST /verify`.
  ///
  /// Response verify adalah pernyataan server yang baru, jadi aman menjadi
  /// [EntitlementLoaded] tanpa GET susulan. Jeda resume tidak disentuh: GET
  /// saat app kembali ke depan tetap sumber kebenaran perubahan di luar app.
  Future<void> applyVerifiedEntitlement(Entitlement entitlement) async {
    final userId = await _currentUserId();
    if (isClosed) return;

    // Ganti akun tanpa clear(): lantai Pro akun lama tidak boleh terbawa.
    if (userId != null) {
      _syncOwner(userId);
    }

    _lastConfirmed = entitlement;
    emit(EntitlementLoaded(entitlement));
  }

  /// Menitipkan kode lencana yang baru terbuka ke satu jalur tampil di akar
  /// aplikasi (`EntitlementTrophyListener`), yang menampilkan lalu meng-ack
  /// setelah carousel ditutup.
  ///
  /// Verifikasi pembelian dan reconciler tidak boleh menampilkan overlay
  /// sendiri: bila mereka melakukannya, listener akar tidak pernah mengirim ack
  /// dan lencana muncul lagi pada sesi berikutnya. Entitlement yang dibawa
  /// adalah nilai yang sudah dikonfirmasi ([current]), bukan Pro karangan;
  /// status sebenarnya tetap menunggu jawaban server.
  void publishNewlyUnlocked(List<String> codes) {
    if (codes.isEmpty || isClosed) return;
    _lastUnlockedCodes = List.unmodifiable(codes);
    _newlyUnlockedController.add(codes);
  }

  /// Seperti [publishNewlyUnlocked], tetapi selesai setelah
  /// `EntitlementTrophyListener` menampilkan overlay lalu meng-ack.
  ///
  /// Dipakai alur pembelian yang ingin menunggu overlay Pro sebelum
  /// berpindah halaman. Overlay boleh terbuka selama pengguna mengedit atau
  /// membagikan kartu; [watchdog] **bukan** batas waktu interaksi, melainkan
  /// jaring pengaman terakhir bila dialog macet. Presenter yang menolak tampil
  /// (mis. tidak ada Navigator) langsung menyelesaikan lewat
  /// [completeNewlyUnlockedPresentation], bukan menunggu watchdog.
  Future<void> publishNewlyUnlockedAndWait(
    List<String> codes, {
    Duration watchdog = trophyPresentationWatchdog,
  }) {
    if (codes.isEmpty || isClosed) return Future.value();

    final completer = Completer<void>();
    _trophyPresentation = completer;
    _lastUnlockedCodes = List.unmodifiable(codes);
    _newlyUnlockedController.add(codes);
    return completer.future.timeout(watchdog, onTimeout: () {}).whenComplete(
      () {
        if (identical(_trophyPresentation, completer)) {
          _trophyPresentation = null;
        }
      },
    );
  }

  /// Dipanggil listener akar setelah overlay tampil dan ack terkirim.
  void completeNewlyUnlockedPresentation() {
    final completer = _trophyPresentation;
    if (completer != null && !completer.isCompleted) completer.complete();
  }

  /// Batas pengaman dialog macet — sengaja jauh lebih panjang daripada waktu
  /// yang wajar untuk mengedit/membagikan kartu trophy.
  static const trophyPresentationWatchdog = Duration(minutes: 10);

  @override
  Future<void> close() {
    final completer = _trophyPresentation;
    if (completer != null && !completer.isCompleted) completer.complete();
    _trophyPresentation = null;
    _newlyUnlockedController.close();
    return super.close();
  }

  /// Satu pipeline untuk semua refresh.
  ///
  /// Non-force menumpang future yang sedang berjalan (satu request cukup).
  /// Force selalu memulai request baru dan menaikkan nomor urut, sehingga
  /// hasil request lama yang belum selesai otomatis dibuang saat tiba.
  Future<void> _refresh({required String language, bool force = false}) {
    if (!force) {
      final running = _inFlight;
      if (running != null) return running;
    }

    final seq = ++_requestSeq;
    late final Future<void> tracked;
    tracked = _doRefresh(seq, language: language, force: force).whenComplete(
      () {
        if (identical(_inFlight, tracked)) _inFlight = null;
      },
    );
    _inFlight = tracked;
    return tracked;
  }

  Future<void> _doRefresh(
    int seq, {
    required String language,
    required bool force,
  }) async {
    final userId = await _currentUserId();
    if (userId == null) return;

    _syncOwner(userId);

    _lastFetchAttemptAt = DateTime.now().toUtc();
    final outcome = await _resolve(userId, force: force);
    if (!await _stillCurrent(seq, userId)) return;

    var next = await _stateOf(outcome, language);
    next = _guardDowngrade(next, outcome);
    if (!await _stillCurrent(seq, userId)) return;
    emit(next);
  }

  /// Hasil request hanya boleh dipakai bila belum dibatalkan (mis. `clear()`)
  /// dan masih milik pengguna yang memulainya. Request A yang selesai setelah
  /// logout/login B tidak boleh menimpa state B.
  Future<bool> _stillCurrent(int seq, String userId) async {
    if (isClosed || seq != _requestSeq) return false;
    return await _currentUserId() == userId;
  }

  /// Menahan penurunan tier Pro kecuali server menyatakan revoked/expired.
  ///
  /// Risiko yang dicegah: respons lama atau kegagalan jaringan menimpa status
  /// Pro yang sudah dikonfirmasi, membuat UI tiba-tiba Gratis sampai resume
  /// berikutnya.
  EntitlementState _guardDowngrade(
    EntitlementState next,
    EntitlementOutcome outcome,
  ) {
    final incoming = outcome.entitlement;
    final confirmed = _lastConfirmed;

    if (incoming != null && !outcome.isStale && incoming.isPro) {
      _lastConfirmed = incoming;
      return next;
    }

    if (confirmed == null) {
      if (incoming != null && !outcome.isStale) _lastConfirmed = incoming;
      return next;
    }

    final explicitRevocation =
        incoming != null &&
        !incoming.isPro &&
        const {
          SubscriptionStatus.expired,
          SubscriptionStatus.refunded,
          SubscriptionStatus.revoked,
        }.contains(incoming.status);

    if (explicitRevocation && !outcome.isStale) {
      _lastConfirmed = incoming;
      return next;
    }

    if (confirmed.isPro) {
      // Server gagal, respons kosong, atau tier free tanpa status eksplisit:
      // pertahankan Pro terakhir dan tandai belum terkonfirmasi.
      return EntitlementStale(confirmed, _staleMessage(outcome));
    }

    if (incoming != null && !outcome.isStale) _lastConfirmed = incoming;
    return next;
  }

  String _staleMessage(EntitlementOutcome outcome) => outcome.message ?? '';

  /// Melupakan jeda antar-refresh, dipakai saat pengguna baru login.
  void resetFetchThrottle() => _lastFetchAttemptAt = null;

  /// Logout / sesi berakhir: hapus cache pengguna dan kembalikan status awal.
  ///
  /// Harus dipanggil **sebelum** `AuthBloc` membersihkan sesi tersimpan,
  /// karena `userId` dibaca dari sana. Bila sudah terlanjur kosong, cache
  /// dibersihkan pada login berikutnya (lihat [start]).
  Future<void> clear() async {
    final userId = await _currentUserId();
    // Batalkan hasil semua request yang masih berjalan: request akun lama bisa
    // selesai setelah logout dan menimpa Initial/state akun baru.
    _requestSeq++;
    _inFlight = null;
    _startInFlight = null;
    _lastConfirmed = null;
    _stateUserId = null;
    _lastUnlockedCodes = const [];
    emit(const EntitlementInitial());
    _lastFetchAttemptAt = null;
    if (userId != null) await _resolveEntitlement.clearCache(userId);
  }

  /// `true` bila jeda [resumeRefreshInterval] sudah terlampaui sejak percobaan
  /// terakhir. Belum pernah mencoba dihitung sebagai "sudah waktunya".
  bool _resumeCheckDue() {
    final last = _lastFetchAttemptAt;
    if (last == null) return true;
    return DateTime.now().toUtc().difference(last) >= resumeRefreshInterval;
  }

  /// Memanggil use case dan mengembalikan hasilnya. Kegagalan use case dibaca
  /// sebagai "tidak ada data", bukan Pro.
  ///
  /// Pada [force], use case sengaja tidak membaca cache, jadi kegagalan server
  /// tidak membawa snapshot apa pun. Nilai yang sedang tampil dipakai sebagai
  /// gantinya: satu request gagal bukan bukti bahwa langganan sudah berakhir.
  Future<EntitlementOutcome> _resolve(
    String userId, {
    bool force = false,
  }) async {
    final result = await _resolveEntitlement(
      ResolveEntitlementParams(userId, force: force),
    );

    final outcome = result.getOrElse(
      (failure) =>
          EntitlementOutcome.failure(failure.message, code: failure.code),
    );
    if (!force || outcome.entitlement != null) return outcome;

    final previous = state.entitlementOrNull;
    if (previous == null) return outcome;

    return EntitlementOutcome(
      entitlement: previous,
      isStale: true,
      message: outcome.message,
    );
  }

  /// Menerjemahkan hasil use case menjadi state yang ditampilkan.
  ///
  /// Nilai server yang gagal dihubungi tetapi masih punya snapshot lama
  /// dilaporkan sebagai [EntitlementStale], bukan kegagalan: pengguna Pro tidak
  /// boleh turun ke Gratis hanya karena satu request gagal.
  Future<EntitlementState> _stateOf(
    EntitlementOutcome outcome,
    String language,
  ) async {
    final entitlement = outcome.entitlement;
    final message = await _localizedMessage(outcome, language);

    if (entitlement == null) {
      return EntitlementError(message);
    }

    if (outcome.isStale) {
      return EntitlementStale(entitlement, message);
    }

    return EntitlementLoaded(entitlement, newlyUnlocked: outcome.newlyUnlocked);
  }

  /// Pesan API yang sudah terlokalisasi dipakai apa adanya; kegagalan klien
  /// dipetakan ke copy ARB lewat kodenya.
  Future<String> _localizedMessage(
    EntitlementOutcome outcome,
    String language,
  ) async {
    final message = outcome.message;
    if (message != null && message.isNotEmpty) return message;

    final l10n = await localizationsFor(language);
    return _failureMessage(l10n, outcome.code);
  }

  String _failureMessage(AppLocalizations l10n, String? code) {
    return switch (code) {
      'NETWORK_ERROR' => l10n.errorNetwork,
      'CACHE_ERROR' => l10n.errorCache,
      'UNAUTHORIZED' => l10n.errorSessionExpired,
      _ => l10n.errorGeneric,
    };
  }

  /// `null` bila belum ada sesi tersimpan.
  Future<String?> _currentUserId() async {
    final result = await _getCurrentUser(const NoParams());
    final id = result.getOrElse((_) => null)?.id;
    return (id == null || id.isEmpty) ? null : id;
  }
}
