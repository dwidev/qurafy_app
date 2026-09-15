import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/quran_metadata_model.dart';
import '../models/reciter_model.dart';
import '../models/schedule_verses_model.dart';
import '../models/surah_model.dart';
import '../models/verse_model.dart';
import '../models/verse_page_model.dart';

abstract class QuranRemoteDataSource {
  Future<QuranMetadataModel> getMetadata();
  Future<List<SurahModel>> getChapters();
  Future<List<ReciterModel>> getRecitations({String language = 'id'});
  Future<VersePageModel> getChapterVerses(
    int chapterNumber, {
    required int page,
    int? recitationId,
  });
  Future<List<VerseModel>> getJuzVerses(int juzNumber, {int? recitationId});
  Future<ScheduleVersesModel> getScheduleVerses(
    String scheduleId, {
    int? recitationId,
  });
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
  Future<List<ReciterModel>> getRecitations({String language = 'id'}) async {
    final response = await _client.get(
      ApiEndpoints.quranRecitations,
      queryParameters: {'language': language},
    );

    final raw = response.data;
    List<dynamic>? list;

    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) {
        list = data['recitations'] as List<dynamic>?;
      } else if (data is List<dynamic>) {
        list = data;
      } else {
        list = raw['recitations'] as List<dynamic>?;
      }
    } else if (raw is List) {
      list = raw;
    }

    if (list != null) {
      return list
          .map((e) => ReciterModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw const ServerException(message: 'Format daftar qari tidak valid.');
  }

  @override
  Future<VersePageModel> getChapterVerses(
    int chapterNumber, {
    required int page,
    int? recitationId,
  }) async {
    final query = <String, dynamic>{'page': page, 'per_page': 20};
    if (recitationId != null) {
      query['audio'] = recitationId;
    }

    final response = await _client.get(
      ApiEndpoints.quranChapterVerses(chapterNumber),
      queryParameters: query,
    );

    if (response.data is Map<String, dynamic>) {
      return VersePageModel.fromJson(response.data as Map<String, dynamic>);
    }

    throw const ServerException(
      message: 'Format halaman ayat surah tidak valid.',
    );
  }

  @override
  Future<List<VerseModel>> getJuzVerses(
    int juzNumber, {
    int? recitationId,
  }) async {
    final query = <String, dynamic>{};
    if (recitationId != null) {
      query['audio'] = recitationId;
    }

    final response = await _client.get(
      ApiEndpoints.quranJuzVerses(juzNumber),
      queryParameters: query.isNotEmpty ? query : null,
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

    throw const ServerException(message: 'Format ayat juz tidak valid.');
  }

  @override
  Future<ScheduleVersesModel> getScheduleVerses(
    String scheduleId, {
    int? recitationId,
  }) async {
    final query = <String, dynamic>{};
    if (recitationId != null) {
      query['audio'] = recitationId;
    }

    final response = await _client.get(
      ApiEndpoints.quranScheduleVerses(scheduleId),
      queryParameters: query.isNotEmpty ? query : null,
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
