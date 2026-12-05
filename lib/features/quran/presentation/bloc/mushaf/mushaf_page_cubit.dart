import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/localization/localized_copy.dart';
import '../../../../../core/network/error/failures.dart';
import '../../../domain/entities/mushaf_page.dart';
import '../../../domain/usecases/get_cached_mushaf_page_use_case.dart';
import '../../../domain/usecases/get_mushaf_page_use_case.dart';
import 'mushaf_page_state.dart';

/// Cubit halaman mushaf per halaman (1–604).
///
/// Tidak menyimpan cache sendiri: data berasal dari cache repository, dan
/// [getCachedPage] membaca cache itu secara sinkron untuk halaman tetangga.
@injectable
class MushafPageCubit extends Cubit<MushafPageState> {
  final GetMushafPageUseCase _getMushafPage;
  final GetCachedMushafPageUseCase _getCachedMushafPage;
  int _currentPage = 1;
  int _currentRecitationId = 7;
  int _minPage = 1;
  int _maxPage = 604;

  MushafPageCubit(this._getMushafPage, this._getCachedMushafPage)
    : super(const MushafPageInitial());

  int get currentPage => _currentPage;

  /// Batas halaman yang boleh dipreload. Dipakai reader khatam supaya tidak
  /// memuat halaman sebelum titik mulai atau setelah halaman akhir target.
  void setPageBounds(int minPage, int maxPage) {
    _minPage = minPage.clamp(1, 604);
    _maxPage = maxPage.clamp(_minPage, 604);
  }

  /// Muat halaman mushaf tertentu lalu emit hasilnya.
  ///
  /// `recitationId` memengaruhi audio + segmen timing qari; nilainya
  /// dipertahankan antar pemanggilan bila tidak diberikan.
  Future<void> loadPage(
    int page, {
    int? recitationId,
    required String language,
  }) async {
    _currentPage = page;
    _currentRecitationId = recitationId ?? _currentRecitationId;

    emit(const MushafPageLoading());
    _warmAdjacent(page);
    final result = await _getMushafPage(
      GetMushafPageParams(page: page, recitationId: _currentRecitationId),
    );
    await result.fold(
      (failure) async {
        final l10n = await localizationsFor(language);
        if (isClosed) return;
        final message = switch (failure.code) {
          'QURAN_PAGE_OUT_OF_RANGE' => l10n.quranPageOutOfRange,
          _ => failure.message.isNotEmpty ? failure.message : l10n.errorGeneric,
        };
        emit(
          MushafPageError(ServerFailure(message: message, code: failure.code)),
        );
      },
      (data) async {
        if (_currentPage == page) {
          emit(MushafPageLoaded(data));
        }
      },
    );
  }

  /// Halaman yang sudah ada di cache repository, untuk render sinkron
  /// halaman tetangga di `PageView`.
  MushafPage? getCachedPage(int page) =>
      _getCachedMushafPage(page, recitationId: _currentRecitationId);

  /// Memuat halaman ke cache tanpa mengubah halaman aktif. Dipakai pemutar
  /// audio agar halaman berikutnya siap disambung sebelum ayat terakhir
  /// halaman aktif selesai.
  Future<MushafPage?> preloadPage(int page) async {
    if (page < _minPage || page > _maxPage) return null;
    final result = await _getMushafPage(
      GetMushafPageParams(page: page, recitationId: _currentRecitationId),
    );
    return result.fold((_) => null, (data) => data);
  }

  /// Panaskan cache repository untuk halaman tetangga agar swipe berikutnya
  /// tidak menunggu jaringan. Dipanggil sebelum menunggu halaman aktif supaya
  /// request ketiganya berjalan paralel.
  void _warmAdjacent(int page) {
    for (final neighbor in [page - 1, page + 1]) {
      if (neighbor < _minPage || neighbor > _maxPage) continue;
      _getMushafPage(
        GetMushafPageParams(page: neighbor, recitationId: _currentRecitationId),
      );
    }
  }
}
