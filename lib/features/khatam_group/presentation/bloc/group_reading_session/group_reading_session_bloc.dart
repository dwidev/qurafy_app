import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/usecases/create_group_reading_session_use_case.dart';
import 'group_reading_session_event.dart';
import 'group_reading_session_state.dart';

/// BLoC penyimpanan sesi baca giliran Estafet.
///
/// Tidak memegang langganan realtime — pembaruan slot/progres kolektif setelah
/// simpan ditangani oleh `GroupDetailBloc` & `GroupAnalyticsBloc` lewat
/// [WatchGroupSessionCreatedUseCase]. BLoC ini hanya menjadi pintu penyimpanan
/// & status layar UI (mis. tombol Simpan di Reader).
@injectable
class GroupReadingSessionBloc
    extends Bloc<GroupReadingSessionEvent, GroupReadingSessionState> {
  final CreateGroupReadingSessionUseCase _createSession;

  GroupReadingSessionBloc(this._createSession)
    : super(const GroupReadingSessionInitial()) {
    on<SaveGroupReadingSessionEvent>(_onSave);
  }

  Future<void> _onSave(
    SaveGroupReadingSessionEvent event,
    Emitter<GroupReadingSessionState> emit,
  ) async {
    emit(const GroupReadingSessionSaving());
    final result = await _createSession(event.params);
    result.fold(
      (failure) =>
          emit(GroupReadingSessionError(failure.message, code: failure.code)),
      (result) => emit(GroupReadingSessionSaved(result)),
    );
  }
}
