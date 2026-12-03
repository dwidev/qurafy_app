import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/tafsir.dart';
import '../../domain/usecases/get_tafsir_use_case.dart';
import 'tafsir_event.dart';
import 'tafsir_state.dart';

/// Sumber tafsir satu ayat: memuat semuanya sekali, lalu berpindah sumber
/// tanpa request ulang.
@injectable
class TafsirBloc extends Bloc<TafsirEvent, TafsirState> {
  final GetTafsirUseCase _getTafsir;

  TafsirBloc(this._getTafsir) : super(const TafsirInitial()) {
    on<LoadTafsirEvent>(_onLoad);
    on<SelectTafsirSourceEvent>(_onSelect);
  }

  Future<void> _onLoad(LoadTafsirEvent event, Emitter<TafsirState> emit) async {
    emit(const TafsirLoading());

    final result = await _getTafsir(GetTafsirParams(verseKey: event.verseKey));

    result.fold(
      (failure) => emit(TafsirError(failure.message, code: failure.code)),
      (sources) => sources.isEmpty
          ? emit(const TafsirError('', isUnavailable: true))
          : emit(
              TafsirLoaded(
                sources: sources,
                selectedIndex: _defaultIndex(sources),
              ),
            ),
    );
  }

  /// Kemenag jadi pilihan pertama; kalau ayat itu tidak punya tafsir Kemenag,
  /// kembali ke sumber pertama yang dikirim server.
  int _defaultIndex(List<Tafsir> sources) {
    final index = sources.indexWhere((tafsir) => tafsir.source == 'kemenag');
    return index < 0 ? 0 : index;
  }

  void _onSelect(SelectTafsirSourceEvent event, Emitter<TafsirState> emit) {
    final current = state;
    if (current is! TafsirLoaded) return;
    if (event.index < 0 || event.index >= current.sources.length) return;

    emit(current.copyWith(selectedIndex: event.index));
  }
}
