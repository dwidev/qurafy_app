import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_recitations_use_case.dart';

import 'reciters_state.dart';

@injectable
class RecitersCubit extends Cubit<RecitersState> {
  final GetRecitationsUseCase _getRecitations;

  RecitersCubit(this._getRecitations) : super(const RecitersInitial());

  /// Preferensi bacaan hanya menawarkan qari ber-audio per ayat.
  Future<void> loadReciters({String language = 'id'}) async {
    emit(const RecitersLoading());
    final result = await _getRecitations(
      GetRecitationsParams(language: language, hasAyahAudio: true),
    );
    result.fold(
      (failure) => emit(RecitersError(failure.message, code: failure.code)),
      (reciters) => emit(RecitersLoaded(reciters)),
    );
  }
}
