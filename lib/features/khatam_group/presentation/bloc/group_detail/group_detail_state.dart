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

  /// Giliran pemanggil paling awal pada/selanjutnya (§3.20.3 `mySlot`), atau
  /// `null` bila tak ada. Dipelihara sebagai penanda giliran aktif; **bukan**
  /// sumber tumpukan kartu "Giliranku" (itu [mySlots] + [readMySlots]).
  final KhatamRelaySlot? mySlot;

  /// SELURUH giliran pemanggil yang belum tuntas (`date <= hari ini`), **urut
  /// tanggal menaik** (§3.20.3 `mySlots` — paling terlambat lebih dulu).
  ///
  /// Ini sumber tumpukan kartu "Giliranku": entri pertama = paling mendesak.
  /// `[]` bila tak ada giliran menunggak.
  final List<KhatamRelaySlot> mySlots;

  /// Kartu "Giliranku" yang **sudah dibaca selama layar ini hidup** — ditahan
  /// agar tetap tampil dengan penanda "Selesai dibaca" walau server sudah
  /// mengeluarkannya dari [mySlots] (§3.20.3 mengecualikan porsi `done`).
  ///
  /// Digabung dengan [mySlots] (union by id, [mySlots] menang) sebagai sumber
  /// tumpukan; dibersihkan saat slot itu kembali muncul di [mySlots].
  final List<KhatamRelaySlot> readMySlots;

  /// Id kartu "Giliranku" yang **baru saja** selesai dibaca (transisi ke `done`).
  /// Dipakai tumpukan kartu untuk menggeser kartu itu **halus ke belakang** —
  /// hanya saat nilainya berubah, sehingga perubahan state lain (mis. simpan
  /// sesi baca sepotong) tak menggerakkan kartu. `null` = belum ada.
  final String? justCompletedSlotId;

  /// Daftar porsi terbuka untuk bilah "Bagian terbuka" — **100% dari §3.20.4**
  /// (`GET /relay-slots?status=open`, `page` 1-based). Bertambah lewat paginasi
  /// saat bilah digeser sampai ujung.
  ///
  /// **Bukan** cuplikan `Detail.openRelaySlots` (§3.20.3): kontrak melarang
  /// mencampurnya (urutan berbeda → item bisa terlewat/dobel).
  final List<KhatamRelaySlot> openRelaySlots;

  /// Total porsi terbuka — badge jumlah (dari `openRelayCount` §3.20.3).
  final int openRelayCount;

  /// Tampil/sembunyinya tombol **"Susun ulang"** (§3.20.3 `canRegenerateRelay`)
  /// — diambil langsung dari server, bukan dihitung klien. `true` hanya bila
  /// pemanggil host, grup sudah berjalan, dan ada porsi terbuka di hari
  /// mendatang; jadi tombol selalu aman ditekan (bukan no-op).
  final bool canRegenerateRelay;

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

  /// Sedang membangun ulang papan giliran (§3.20.6b). Dipakai menonaktifkan
  /// tombol + menampilkan indikator selama permintaan berjalan.
  final bool isRegenerating;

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
    this.readMySlots = const [],
    this.justCompletedSlotId,
    this.openRelaySlots = const [],
    this.openRelayCount = 0,
    this.canRegenerateRelay = false,
    this.openRelayPage = 0,
    this.openRelayHasNextPage = false,
    this.isLoadingOpenSlots = false,
    this.isLoadingMoreOpenSlots = false,
    this.bersamaToday,
    this.bersamaAggregate,
    this.visibilityOn = true,
    this.isActionInProgress = false,
    this.isRegenerating = false,
    this.message,
    this.error,
    this.errorCode,
    this.deleted = false,
  });

  bool get isHost => group?.isHost ?? false;

  /// Sumber tumpukan kartu "Giliranku": [mySlots] (belum tuntas, dari server)
  /// digabung [readMySlots] (sudah dibaca sesi ini), **union by id** — entri
  /// [mySlots] menang bila id sama — lalu urut tanggal menaik supaya kartu
  /// terlama/terlambat tampil lebih dulu, konsisten dengan urutan `mySlots`.
  List<KhatamRelaySlot> get myTurnDeckSlots {
    final byId = <String, KhatamRelaySlot>{};
    for (final slot in readMySlots) {
      byId[slot.id] = slot;
    }
    for (final slot in mySlots) {
      byId[slot.id] = slot;
    }
    final merged = byId.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return merged;
  }

  /// `true` bila tumpukan punya kartu **dan** semuanya sudah selesai dibaca
  /// (`done`). Porsi `missed`/`scheduled`/`taken` membuat ini `false` — masih
  /// ada yang perlu dibaca, jadi dek tetap tampil.
  bool get allMyTurnsRead {
    final slots = myTurnDeckSlots;
    return slots.isNotEmpty && slots.every((slot) => slot.isDone);
  }

  GroupDetailState copyWith({
    bool? isLoading,
    KhatamGroup? group,
    List<KhatamGroupMember>? members,
    List<KhatamRelaySlot>? relaySlots,
    KhatamRelaySlot? mySlot,
    List<KhatamRelaySlot>? mySlots,
    List<KhatamRelaySlot>? readMySlots,
    String? justCompletedSlotId,
    List<KhatamRelaySlot>? openRelaySlots,
    int? openRelayCount,
    bool? canRegenerateRelay,
    int? openRelayPage,
    bool? openRelayHasNextPage,
    bool? isLoadingOpenSlots,
    bool? isLoadingMoreOpenSlots,
    KhatamBersamaToday? bersamaToday,
    KhatamBersamaAggregate? bersamaAggregate,
    bool? visibilityOn,
    bool? isActionInProgress,
    bool? isRegenerating,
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
      readMySlots: readMySlots ?? this.readMySlots,
      justCompletedSlotId: justCompletedSlotId ?? this.justCompletedSlotId,
      openRelaySlots: openRelaySlots ?? this.openRelaySlots,
      openRelayCount: openRelayCount ?? this.openRelayCount,
      canRegenerateRelay: canRegenerateRelay ?? this.canRegenerateRelay,
      openRelayPage: openRelayPage ?? this.openRelayPage,
      openRelayHasNextPage: openRelayHasNextPage ?? this.openRelayHasNextPage,
      isLoadingOpenSlots: isLoadingOpenSlots ?? this.isLoadingOpenSlots,
      isLoadingMoreOpenSlots:
          isLoadingMoreOpenSlots ?? this.isLoadingMoreOpenSlots,
      bersamaToday: bersamaToday ?? this.bersamaToday,
      bersamaAggregate: bersamaAggregate ?? this.bersamaAggregate,
      visibilityOn: visibilityOn ?? this.visibilityOn,
      isActionInProgress: isActionInProgress ?? this.isActionInProgress,
      isRegenerating: isRegenerating ?? this.isRegenerating,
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
    readMySlots,
    justCompletedSlotId,
    openRelaySlots,
    openRelayCount,
    canRegenerateRelay,
    openRelayPage,
    openRelayHasNextPage,
    isLoadingOpenSlots,
    isLoadingMoreOpenSlots,
    bersamaToday,
    bersamaAggregate,
    visibilityOn,
    isActionInProgress,
    isRegenerating,
    message,
    error,
    errorCode,
    deleted,
  ];
}
