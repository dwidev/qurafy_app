import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/mushaf_page.dart';
import '../../../domain/usecases/get_mushaf_page_use_case.dart';
import 'mushaf_page_state.dart';

/// Cubit yang mengelola state halaman mushaf per halaman (1–604).
///
/// Menyimpan cache in-memory halaman yang sudah dimuat dan preload halaman
/// tetangga (±1) saat berpindah halaman agar swipe terasa instan.
@injectable
class MushafPageCubit extends Cubit<MushafPageState> {
  final GetMushafPageUseCase _getMushafPage;
  final Map<String, MushafPage> _cache = {};
  int _currentPage = 1;
  int _currentRecitationId = 7;
  int _minPage = 1;
  int _maxPage = 604;

  MushafPageCubit(this._getMushafPage) : super(const MushafPageInitial());

  int get currentPage => _currentPage;

  /// Batas halaman yang boleh dipreload. Dipakai reader khatam supaya tidak
  /// memuat halaman sebelum titik mulai atau setelah halaman akhir target.
  void setPageBounds(int minPage, int maxPage) {
    _minPage = minPage.clamp(1, 604);
    _maxPage = maxPage.clamp(_minPage, 604);
  }

  String _cacheKey(int page, int recitationId) => '$page:$recitationId';

  /// Muat halaman mushaf tertentu. Jika sudah ada di cache, langsung emit.
  ///
  /// Kunci cache memuat `recitationId` supaya audio + segmen timing qari yang
  /// dipilih tidak tertukar dengan qari lain.
  Future<void> loadPage(int page, {int? recitationId}) async {
    _currentPage = page;
    _currentRecitationId = recitationId ?? _currentRecitationId;
    final key = _cacheKey(page, _currentRecitationId);

    final cached = _cache[key];
    if (cached != null) {
      emit(MushafPageLoaded(cached));
      _preloadAdjacent(page);
      return;
    }

    emit(const MushafPageLoading());
    final result = await _getMushafPage(
      GetMushafPageParams(page: page, recitationId: _currentRecitationId),
    );
    result.fold((failure) => emit(MushafPageError(failure)), (data) {
      _cache[key] = data;
      if (_currentPage == page) {
        emit(MushafPageLoaded(data));
      }
      _preloadAdjacent(page);
    });
  }

  /// Ambil data halaman dari cache tanpa emit state (untuk PageView builder).
  MushafPage? getCachedPage(int page) =>
      _cache[_cacheKey(page, _currentRecitationId)];

  /// Preload halaman sebelum dan sesudah halaman aktif, hanya dalam rentang
  /// yang diizinkan [_minPage]..[_maxPage].
  void _preloadAdjacent(int page) {
    for (final neighbor in [page - 1, page + 1]) {
      if (neighbor >= _minPage &&
          neighbor <= _maxPage &&
          !_cache.containsKey(_cacheKey(neighbor, _currentRecitationId))) {
        _getMushafPage(
          GetMushafPageParams(
            page: neighbor,
            recitationId: _currentRecitationId,
          ),
        ).then((result) {
          result.fold(
            (_) {},
            (data) => _cache[_cacheKey(neighbor, _currentRecitationId)] = data,
          );
        });
      }
    }
  }
}
