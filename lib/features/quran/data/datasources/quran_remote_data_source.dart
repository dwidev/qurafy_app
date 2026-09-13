import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/quran_metadata_model.dart';
import '../models/schedule_verses_model.dart';
import '../models/surah_model.dart';
import '../models/verse_model.dart';

abstract class QuranRemoteDataSource {
  Future<QuranMetadataModel> getMetadata();
  Future<List<SurahModel>> getChapters();
  Future<List<VerseModel>> getChapterVerses(int chapterNumber);
  Future<List<VerseModel>> getJuzVerses(int juzNumber);
  Future<ScheduleVersesModel> getScheduleVerses(String scheduleId);
}

@LazySingleton(as: QuranRemoteDataSource)
class QuranRemoteDataSourceImpl implements QuranRemoteDataSource {
  final DioClient _client;

  const QuranRemoteDataSourceImpl(this._client);

  @override
  Future<QuranMetadataModel> getMetadata() async {
    final response = await _client.get(ApiEndpoints.quranMetadata);
    final raw = response.data;

    if (raw is Map<String, dynamic>) {
      final data = (raw['data'] is Map<String, dynamic>)
          ? raw['data'] as Map<String, dynamic>
          : raw;
      return QuranMetadataModel.fromJson(data);
    }

    throw const ServerException(
      message: 'Format master data Al-Qur\'an tidak valid.',
    );
  }

  @override
  Future<List<SurahModel>> getChapters() async {
    final response = await _client.get(ApiEndpoints.quranChapters);

    final raw = response.data;
    List<dynamic>? list;

    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) {
        list = data['chapters'] as List<dynamic>?;
      } else if (data is List<dynamic>) {
        list = data;
      } else {
        list =
            (raw['chapters'] as List<dynamic>?) ??
            (raw['items'] as List<dynamic>?);
      }
    } else if (raw is List) {
      list = raw;
    }

    if (list != null) {
      return list
          .map((e) => SurahModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw const ServerException(message: 'Format daftar surah tidak valid.');
  }

  @override
  Future<List<VerseModel>> getChapterVerses(int chapterNumber) async {
    final response = await _client.get(
      ApiEndpoints.quranChapterVerses(chapterNumber),
    );

    final raw = response.data;
    List<dynamic>? list;

    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) {
        list = data['verses'] as List<dynamic>?;
      } else if (data is List<dynamic>) {
        list = data;
      } else {
        list =
            (raw['verses'] as List<dynamic>?) ??
            (raw['items'] as List<dynamic>?);
      }
    } else if (raw is List) {
      list = raw;
    }

    if (list != null) {
      return list
          .map((e) => VerseModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw const ServerException(message: 'Format ayat surah tidak valid.');
  }

  @override
  Future<List<VerseModel>> getJuzVerses(int juzNumber) async {
    final response = await _client.get(ApiEndpoints.quranJuzVerses(juzNumber));

    final raw = response.data;
    List<dynamic>? list;

    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) {
        list = data['verses'] as List<dynamic>?;
      } else if (data is List<dynamic>) {
        list = data;
      } else {
        list =
            (raw['verses'] as List<dynamic>?) ??
            (raw['items'] as List<dynamic>?);
      }
    } else if (raw is List) {
      list = raw;
    }

    if (list != null) {
      return list
          .map((e) => VerseModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw const ServerException(message: 'Format ayat juz tidak valid.');
  }

  @override
  Future<ScheduleVersesModel> getScheduleVerses(String scheduleId) async {
    final response = await _client.get(
      ApiEndpoints.quranScheduleVerses(scheduleId),
    );

    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) {
        return ScheduleVersesModel.fromJson(data);
      } else if (data is List<dynamic>) {
        final verses = data
            .whereType<Map<String, dynamic>>()
            .map((e) => VerseModel.fromJson(e))
            .toList();
        return ScheduleVersesModel(
          scheduleId: scheduleId,
          totalVerses: verses.length,
          verses: verses,
        );
      } else if (raw.containsKey('verses')) {
        return ScheduleVersesModel.fromJson(raw);
      }
    } else if (raw is List) {
      final verses = raw
          .whereType<Map<String, dynamic>>()
          .map((e) => VerseModel.fromJson(e))
          .toList();
      return ScheduleVersesModel(
        scheduleId: scheduleId,
        totalVerses: verses.length,
        verses: verses,
      );
    }

    throw const ServerException(
      message: 'Format ayat target bacaan tidak valid.',
    );
  }
}
