import 'package:injectable/injectable.dart';

import '../../../../core/data/quran_data.dart';
import '../../domain/entities/juz.dart';
import '../../domain/entities/quran_metadata.dart';
import '../../domain/entities/reciter.dart';
import '../../domain/entities/schedule_verses.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';
import '../../domain/entities/verse_page.dart';
import '../../domain/repositories/quran_repository.dart';
import '../datasources/quran_remote_data_source.dart';

@LazySingleton(as: QuranRepository)
class QuranRepositoryImpl implements QuranRepository {
  final QuranRemoteDataSource _remoteDataSource;

  const QuranRepositoryImpl(this._remoteDataSource);

  @override
  Future<QuranMetadata> getMetadata() async {
    return _remoteDataSource.getMetadata();
  }

  @override
  Future<List<Surah>> getChapters() async {
    try {
      final remoteChapters = await _remoteDataSource.getChapters();
      if (remoteChapters.isNotEmpty) {
        return remoteChapters;
      }
      return _fallbackLocalSurahs();
    } catch (_) {
      // Fallback ke data offline jika koneksi gagal
      return _fallbackLocalSurahs();
    }
  }

  @override
  Future<List<Reciter>> getRecitations({String language = 'id'}) {
    return _remoteDataSource.getRecitations(language: language);
  }

  @override
  Future<VersePage> getChapterVerses(
    int chapterNumber, {
    required int page,
    int? recitationId,
  }) {
    return _remoteDataSource.getChapterVerses(
      chapterNumber,
      page: page,
      recitationId: recitationId,
    );
  }

  @override
  Future<List<Verse>> getJuzVerses(int juzNumber, {int? recitationId}) {
    return _remoteDataSource.getJuzVerses(
      juzNumber,
      recitationId: recitationId,
    );
  }

  @override
  Future<ScheduleVerses> getScheduleVerses(
    String scheduleId, {
    int? recitationId,
  }) {
    return _remoteDataSource.getScheduleVerses(
      scheduleId,
      recitationId: recitationId,
    );
  }

  @override
  Future<List<Juz>> getJuzList() async {
    return List.generate(
      30,
      (index) => Juz(id: index + 1, juzNumber: index + 1, versesCount: 0),
    );
  }

  List<Surah> _fallbackLocalSurahs() {
    return quranSurahs
        .map(
          (m) => Surah(
            number: m.number,
            name: m.name,
            arabicName: m.arabicName,
            translation: m.translation,
            totalVerses: m.totalVerses,
            revelation: m.revelation,
          ),
        )
        .toList();
  }
}
