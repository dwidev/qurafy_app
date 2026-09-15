import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_recitations_use_case.dart';

import 'reciters_state.dart';

@injectable
class RecitersCubit extends Cubit<RecitersState> {
  final GetRecitationsUseCase _getRecitations;

  RecitersCubit(this._getRecitations) : super(const RecitersInitial());

  Future<void> loadReciters({String language = 'id'}) async {
    emit(const RecitersLoading());
    final result = await _getRecitations(language);
    result.fold(
      (failure) => emit(RecitersError(failure.message)),
      (reciters) => emit(RecitersLoaded(reciters)),
    );
  }
}
