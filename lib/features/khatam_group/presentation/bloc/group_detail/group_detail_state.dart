import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_bersama_today.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/entities/khatam_relay_slot.dart';

/// Keadaan layar Detail grup (Estafet).
///
/// Satu BLoC melayani Detail, lobby, pengaturan, dan privasi. Field
/// [bersamaToday]/[bersamaAggregate] disediakan agar bentuk state tetap
/// kompatibel dengan mode Bersama yang ditunda (selalu `null` di v1).
class GroupDetailState extends Equatable {
  final bool isLoading;
  final KhatamGroup? group;
  final List<KhatamGroupMember> members;

  /// Potongan giliran papan (dasar "Giliran berikutnya").
  final List<KhatamRelaySlot> relaySlots;

  /// Giliran pemanggil paling awal pada/setelah hari ini (§3.20.3 `mySlot`),
  /// atau `null` bila tak ada. Kartu utama "Giliranku" membacanya **langsung**,
  /// tanpa menyaring [relaySlots].
  ///
  /// Deprecated sebagai sumber kartu: kartu "Giliranku" kini membaca [mySlots]
  /// (tumpukan). Field ini dipertahankan untuk kompatibilitas selama transisi.
  final KhatamRelaySlot? mySlot;

  /// SELURUH giliran pemanggil yang belum tuntas (`date <= hari ini`), **urut
  /// tanggal menaik** (§3.20.3 `mySlots` — paling terlambat lebih dulu).
  ///
  /// Ini sumber tumpukan kartu "Giliranku": entri pertama = paling mendesak.
  /// `[]` bila tak ada giliran menunggak.
  final List<KhatamRelaySlot> mySlots;

  /// Daftar porsi terbuka untuk bilah "Bagian terbuka" — **100% dari §3.20.4**
  /// (`GET /relay-slots?status=open`, `page` 1-based). Bertambah lewat paginasi
  /// saat bilah digeser sampai ujung.
  ///
  /// **Bukan** cuplikan `Detail.openRelaySlots` (§3.20.3): kontrak melarang
  /// mencampurnya (urutan berbeda → item bisa terlewat/dobel).
  final List<KhatamRelaySlot> openRelaySlots;

  /// Total porsi terbuka — badge jumlah (dari `openRelayCount` §3.20.3).
  final int openRelayCount;

  /// Halaman terakhir §3.20.4 yang sudah dimuat (0 = belum ada; page 1-based).
  final int openRelayPage;

  /// Masih ada halaman porsi terbuka berikutnya di server.
  final bool openRelayHasNextPage;

  /// Halaman **pertama** sedang dimuat (isi bilah belum ada → spinner penuh).
  final bool isLoadingOpenSlots;

  /// Sedang memuat halaman porsi terbuka berikutnya (spinner di ujung bilah).
  final bool isLoadingMoreOpenSlots;

  final KhatamBersamaToday? bersamaToday;
  final KhatamBersamaAggregate? bersamaAggregate;

  /// Sakelar "Tampilkan kemajuanku ke grup". Mengikuti `hasConsent` pemanggil
  /// dari server; **bawaan `true`** (terlihat) selaras kontrak §3.20.0.
  final bool visibilityOn;

  /// Aksi yang sedang berjalan (start/take/rename/…).
  final bool isActionInProgress;

  /// Pesan sekali-pakai (mis. "Giliran diambil. Sekarang milikmu.").
  final String? message;

  /// Pesan galat. `null` berarti tidak ada galat.
  final String? error;

  /// Kode error register §3.20.17 untuk pemetaan copy.
  final String? errorCode;

  /// Grup baru saja dihapus permanen (§3.20.17) — layar harus keluar.
  final bool deleted;

  const GroupDetailState({
    this.isLoading = true,
    this.group,
    this.members = const [],
    this.relaySlots = const [],
    this.mySlot,
    this.mySlots = const [],
    this.openRelaySlots = const [],
    this.openRelayCount = 0,
    this.openRelayPage = 0,
    this.openRelayHasNextPage = false,
    this.isLoadingOpenSlots = false,
    this.isLoadingMoreOpenSlots = false,
    this.bersamaToday,
    this.bersamaAggregate,
    this.visibilityOn = true,
    this.isActionInProgress = false,
    this.message,
    this.error,
    this.errorCode,
    this.deleted = false,
  });

  bool get isHost => group?.isHost ?? false;

  GroupDetailState copyWith({
    bool? isLoading,
    KhatamGroup? group,
    List<KhatamGroupMember>? members,
    List<KhatamRelaySlot>? relaySlots,
    KhatamRelaySlot? mySlot,
    List<KhatamRelaySlot>? mySlots,
    List<KhatamRelaySlot>? openRelaySlots,
    int? openRelayCount,
    int? openRelayPage,
    bool? openRelayHasNextPage,
    bool? isLoadingOpenSlots,
    bool? isLoadingMoreOpenSlots,
    KhatamBersamaToday? bersamaToday,
    KhatamBersamaAggregate? bersamaAggregate,
    bool? visibilityOn,
    bool? isActionInProgress,
    String? message,
    String? error,
    String? errorCode,
    bool? deleted,
    bool clearMessage = false,
    bool clearError = false,
    bool clearMySlot = false,
  }) {
    return GroupDetailState(
      isLoading: isLoading ?? this.isLoading,
      group: group ?? this.group,
      members: members ?? this.members,
      relaySlots: relaySlots ?? this.relaySlots,
      mySlot: clearMySlot ? null : (mySlot ?? this.mySlot),
      mySlots: mySlots ?? this.mySlots,
      openRelaySlots: openRelaySlots ?? this.openRelaySlots,
      openRelayCount: openRelayCount ?? this.openRelayCount,
      openRelayPage: openRelayPage ?? this.openRelayPage,
      openRelayHasNextPage: openRelayHasNextPage ?? this.openRelayHasNextPage,
      isLoadingOpenSlots: isLoadingOpenSlots ?? this.isLoadingOpenSlots,
      isLoadingMoreOpenSlots:
          isLoadingMoreOpenSlots ?? this.isLoadingMoreOpenSlots,
      bersamaToday: bersamaToday ?? this.bersamaToday,
      bersamaAggregate: bersamaAggregate ?? this.bersamaAggregate,
      visibilityOn: visibilityOn ?? this.visibilityOn,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      message: clearMessage ? null : (message ?? this.message),
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      deleted: deleted ?? this.deleted,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    group,
    members,
    relaySlots,
    mySlot,
    mySlots,
    openRelaySlots,
    openRelayCount,
    openRelayPage,
    openRelayHasNextPage,
    isLoadingOpenSlots,
    isLoadingMoreOpenSlots,
    bersamaToday,
    bersamaAggregate,
    visibilityOn,
    isActionInProgress,
    message,
    error,
    errorCode,
    deleted,
  ];
}
