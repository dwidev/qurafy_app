import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/usecases/get_reading_sessions_use_case.dart';
import 'reading_sessions_state.dart';

/// Memuat riwayat sesi baca untuk satu jadwal personal atau satu porsi grup.
///
/// Dimiliki sheet "Riwayat Sesi Membaca", bukan halaman. Dengan begitu sheet
/// yang sama bisa dibuka dari Home, layar Rencana, maupun Detail grup tanpa
/// bergantung pada BLoC halaman mana pun.
@injectable
class ReadingSessionsCubit extends Cubit<ReadingSessionsState> {
  final GetReadingSessionsUseCase _getSessions;

  ReadingSessionsCubit(this._getSessions)
    : super(const ReadingSessionsInitial());

  Future<void> load(GetReadingSessionsParams params) async {
    emit(const ReadingSessionsLoading());

    final result = await _getSessions(params);
    if (isClosed) return;

    result.fold(
      (_) => emit(const ReadingSessionsFailed()),
      (sessions) => emit(
        ReadingSessionsLoaded(
          [...sessions]..sort((a, b) => a.startedAt.compareTo(b.startedAt)),
        ),
      ),
    );
  }
}
