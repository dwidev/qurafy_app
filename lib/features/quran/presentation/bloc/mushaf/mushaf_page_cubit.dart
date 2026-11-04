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
  final Map<int, MushafPage> _cache = {};
  int _currentPage = 1;

  MushafPageCubit(this._getMushafPage) : super(const MushafPageInitial());

  int get currentPage => _currentPage;

  /// Muat halaman mushaf tertentu. Jika sudah ada di cache, langsung emit.
  Future<void> loadPage(int page) async {
    _currentPage = page;

    final cached = _cache[page];
    if (cached != null) {
      emit(MushafPageLoaded(cached));
      _preloadAdjacent(page);
      return;
    }

    emit(const MushafPageLoading());
    final result = await _getMushafPage(GetMushafPageParams(page: page));
    result.fold((failure) => emit(MushafPageError(failure)), (data) {
      _cache[page] = data;
      if (_currentPage == page) {
        emit(MushafPageLoaded(data));
      }
      _preloadAdjacent(page);
    });
  }

  /// Ambil data halaman dari cache tanpa emit state (untuk PageView builder).
  MushafPage? getCachedPage(int page) => _cache[page];

  /// Preload halaman sebelum dan sesudah halaman aktif.
  void _preloadAdjacent(int page) {
    for (final neighbor in [page - 1, page + 1]) {
      if (neighbor >= 1 && neighbor <= 604 && !_cache.containsKey(neighbor)) {
        _getMushafPage(GetMushafPageParams(page: neighbor)).then((result) {
          result.fold((_) {}, (data) => _cache[neighbor] = data);
        });
      }
    }
  }
}
