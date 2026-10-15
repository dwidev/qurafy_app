import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_relay_slot.dart';
import '../../../domain/repositories/khatam_group_repository.dart';

/// Keadaan papan giliran penuh.
class GroupRotationBoardState extends Equatable {
  final bool isLoading;
  final bool isLoadingMore;
  final List<KhatamRelaySlot> slots;
  final int page;
  final int totalPages;
  final bool hasNextPage;

  /// Filter status yang aktif.
  final String status;

  /// Tanggal lompatan aktif (`YYYY-MM-DD`), bila ada.
  final String? date;

  /// `true` = hanya giliran pemanggil (`mine` §3.20.4).
  final bool mine;

  /// Urutan aktif: `oldest` (terlama → terbaru) | `newest` (terbaru → terlama).
  final String sort;

  /// Ringkasan agregat seluruh grup (§3.20.4 `summary`) — header papan
  /// ("20 bagian · 20 selesai") memakainya; `null` bila belum tersedia.
  final RelaySlotSummary? summary;

  /// Sedang membangun ulang papan giliran (§3.20.6b). Dipakai menonaktifkan
  /// tombol + menampilkan indikator selama permintaan berjalan.
  final bool isRegenerating;

  /// Pesan sekali-pakai (mis. giliran diambil).
  final String? message;

  /// Pesan galat.
  final String? error;

  /// Kode error register.
  final String? errorCode;

  const GroupRotationBoardState({
    this.isLoading = true,
    this.isLoadingMore = false,
    this.slots = const [],
    this.page = 1,
    this.totalPages = 1,
    this.hasNextPage = false,
    this.status = 'all',
    this.date,
    this.mine = false,
    this.sort = 'oldest',
    this.summary,
    this.isRegenerating = false,
    this.message,
    this.error,
    this.errorCode,
  });

  GroupRotationBoardState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    List<KhatamRelaySlot>? slots,
    int? page,
    int? totalPages,
    bool? hasNextPage,
    String? status,
    String? date,
    bool clearDate = false,
    bool? mine,
    String? sort,
    RelaySlotSummary? summary,
    bool? isRegenerating,
    String? message,
    String? error,
    String? errorCode,
    bool clearMessage = false,
    bool clearError = false,
  }) {
    return GroupRotationBoardState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      slots: slots ?? this.slots,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      status: status ?? this.status,
      date: clearDate ? null : (date ?? this.date),
      mine: mine ?? this.mine,
      sort: sort ?? this.sort,
      summary: summary ?? this.summary,
      isRegenerating: isRegenerating ?? this.isRegenerating,
      message: clearMessage ? null : (message ?? this.message),
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  /// Ada bagian terbuka ([KhatamRelaySlot.isOpenForRelay]) pada papan yang
  /// sudah dimuat — syarat menampilkan tombol "Susun ulang". Tanpa bagian
  /// terbuka, menyusun ulang papan tak punya efek.
  bool get hasOpenRelaySlots => slots.any((s) => s.isOpenForRelay);

  @override
  List<Object?> get props => [
    isLoading,
    isLoadingMore,
    slots,
    page,
    totalPages,
    hasNextPage,
    status,
    date,
    mine,
    sort,
    summary,
    isRegenerating,
    message,
    error,
    errorCode,
  ];
}
