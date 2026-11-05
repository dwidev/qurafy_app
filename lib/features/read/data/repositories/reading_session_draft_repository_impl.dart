import 'package:injectable/injectable.dart';

import '../../../../core/reader/reading_session_draft.dart';
import '../../../../core/reader/reading_session_draft_repository.dart';
import '../datasources/reading_session_draft_local_data_source.dart';

/// Implementasi persist/recovery draft sesi baca di atas SharedPreferences.
///
/// Data source menyimpan bentuk serialized-nya; impl ini hanya meneruskan
/// kontrak [ReadingSessionDraftRepository] tanpa logika tambahan.
@LazySingleton(as: ReadingSessionDraftRepository)
class ReadingSessionDraftRepositoryImpl
    implements ReadingSessionDraftRepository {
  final ReadingSessionDraftLocalDataSource _local;

  const ReadingSessionDraftRepositoryImpl(this._local);

  @override
  Future<void> save(ReadingSessionDraft draft) => _local.save(draft);

  @override
  Future<ReadingSessionDraft?> load() => _local.load();

  @override
  Future<void> clear() => _local.clear();
}
