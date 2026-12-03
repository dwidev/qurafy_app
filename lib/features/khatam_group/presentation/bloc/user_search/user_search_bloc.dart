import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/group_user.dart';
import '../../../domain/usecases/search_group_users_use_case.dart';

/// Event layar pencarian pengguna (undang manual).
abstract class UserSearchEvent extends Equatable {
  const UserSearchEvent();

  @override
  List<Object?> get props => [];
}

/// Ketik kueri pencarian (debounce di BLoC).
class SearchUsers extends UserSearchEvent {
  final String query;

  const SearchUsers(this.query);

  @override
  List<Object?> get props => [query];
}

/// Kueri dihapus — kembali ke ajakan mengetik.
class ClearUserSearch extends UserSearchEvent {
  const ClearUserSearch();
}

/// Keadaan pencarian pengguna.
enum UserSearchStatus { idle, loading, loaded, empty, error }

class UserSearchState extends Equatable {
  final UserSearchStatus status;
  final String query;
  final List<GroupUser> results;
  final String? error;

  /// Kode error stabil untuk pemetaan copy di UI.
  final String? errorCode;

  const UserSearchState({
    this.status = UserSearchStatus.idle,
    this.query = '',
    this.results = const [],
    this.error,
    this.errorCode,
  });

  @override
  List<Object?> get props => [status, query, results, error, errorCode];
}

/// BLoC pencarian pengguna dengan debounce.
@injectable
class UserSearchBloc extends Bloc<UserSearchEvent, UserSearchState> {
  static const Duration _debounce = Duration(milliseconds: 350);

  final SearchGroupUsersUseCase _searchUsers;
  final Set<String> excludeIds;

  /// Nomor urut kueri terakhir yang dikirim. Dipakai untuk membuang respons
  /// yang datang terlambat (out-of-order): jaringan bisa membuat kueri lama
  /// selesai setelah kueri baru, dan tanpa penjaga ini hasil basi akan menimpa
  /// hasil terbaru.
  int _requestSeq = 0;

  /// [excludeIds] adalah **runtime param** — bukan dependency GetIt. Anotasi
  /// `@ignoreParam` mencegah injectable me-resolve tipe `Set<String>` dari
  /// container, yang akan melempar "not registered" saat
  /// `GetIt.I<UserSearchBloc>()` dipanggil tanpa argumen.
  UserSearchBloc(this._searchUsers, {@ignoreParam this.excludeIds = const {}})
    : super(const UserSearchState()) {
    on<SearchUsers>(_onSearch);
    on<ClearUserSearch>(_onClear);
  }

  /// Menangani ketikan pengguna dengan jeda debounce.
  ///
  /// Handler ini **async** dan menunggu jeda di dalamnya, sehingga `emit` tetap
  /// sah: handler belum "selesai" selama kita menunggu. Pola "Timer memanggil
  /// emit" yang lama salah — handler-nya sudah selesai saat timer menembak,
  /// dan bloc menolak emit setelah handler selesai ("emit was called after an
  /// event handler completed normally").
  Future<void> _onSearch(
    SearchUsers event,
    Emitter<UserSearchState> emit,
  ) async {
    final query = event.query.trim();
    final seq = ++_requestSeq;

    // Kueri kosong → ajakan mengetik, bukan seluruh direktori.
    if (query.isEmpty) {
      emit(const UserSearchState(status: UserSearchStatus.idle));
      return;
    }

    emit(UserSearchState(status: UserSearchStatus.loading, query: query));

    // Tunggu jeda debounce. Emitter tetap hidup selama await ini.
    await Future<void>.delayed(_debounce);

    // Ketikan baru datang / state lain menang selagi menunggu: buang.
    if (emit.isDone || seq != _requestSeq) return;

    final result = await _searchUsers(
      SearchGroupUsersParams(query: query, excludeIds: excludeIds),
    );

    // Respons bisa datang setelah handler dibatalkan (event baru/close) —
    // jangan menimpa state terbaru dengan hasil basi.
    if (emit.isDone || seq != _requestSeq) return;

    result.fold(
      (failure) => emit(
        UserSearchState(
          status: UserSearchStatus.error,
          query: query,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (users) => emit(
        UserSearchState(
          status: users.isEmpty
              ? UserSearchStatus.empty
              : UserSearchStatus.loaded,
          query: query,
          results: users,
        ),
      ),
    );
  }

  void _onClear(ClearUserSearch event, Emitter<UserSearchState> emit) {
    _requestSeq++; // batalkan respons yang mungkin masih menggantung
    emit(const UserSearchState(status: UserSearchStatus.idle));
  }
}
