import 'package:injectable/injectable.dart';

import '../entities/mushaf_page.dart';
import '../repositories/quran_repository.dart';

/// Ambil halaman mushaf dari cache tanpa request jaringan.
///
/// Dipakai cubit untuk merender halaman tetangga yang sudah dipreload secara
/// sinkron. `null` berarti halaman belum ada di cache atau sudah basi.
@injectable
class GetCachedMushafPageUseCase {
  final QuranRepository _repository;

  const GetCachedMushafPageUseCase(this._repository);

  MushafPage? call(int page, {int? recitationId}) {
    return _repository.peekMushafPage(page, recitationId: recitationId);
  }
}
