import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/mushaf_page_model.dart';
import '../models/chapter_audio_track_model.dart';
import '../models/quran_metadata_model.dart';
import '../models/reciter_model.dart';
import '../models/schedule_verses_model.dart';
import '../models/surah_model.dart';
import '../../../khatam_group/data/models/group_relay_slot_verses_model.dart';
import '../models/verse_model.dart';
import '../models/verse_page_model.dart';

abstract class QuranRemoteDataSource {
  Future<QuranMetadataModel> getMetadata();
  Future<List<SurahModel>> getChapters();
  Future<List<ReciterModel>> getRecitations({
    String language = 'id',
    bool? hasAyahAudio,
    bool? hasChapterAudio,
  });

  /// Semua track full-surah milik satu qari (§2.12).
  Future<List<ChapterAudioTrackModel>> getReciterChapters(int recitationId);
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
  Future<GroupRelaySlotVersesModel> getRelaySlotVerses(
    String groupId,
    String slotId, {
    int? recitationId,
  });
  Future<MushafPageModel> getMushafPage(int page, {int? recitationId});

  /// URL audio satu ayat untuk qari tertentu (`null` bila tidak tersedia).
  Future<String?> getAyahAudioUrl(int recitationId, String verseKey);
}

@LazySingleton(as: QuranRemoteDataSource)
class QuranRemoteDataSourceImpl implements QuranRemoteDataSource {
  final DioClient _client;

  const QuranRemoteDataSourceImpl(this._client);

  @override
  Future<QuranMetadataModel> getMetadata() async {
    final response = await _client.get(ApiEndpoints.quranMetadata);
    final raw = response.data as Map<String, dynamic>;
    return QuranMetadataModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<List<SurahModel>> getChapters() async {
    final response = await _client.get(ApiEndpoints.quranChapters);
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>;

    return data
        .map((e) => SurahModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<ReciterModel>> getRecitations({
    String language = 'id',
    bool? hasAyahAudio,
    bool? hasChapterAudio,
  }) async {
    final query = <String, dynamic>{'language': language};
    if (hasAyahAudio != null) query['hasAyahAudio'] = hasAyahAudio;
    if (hasChapterAudio != null) query['hasChapterAudio'] = hasChapterAudio;

    final response = await _client.get(
      ApiEndpoints.quranRecitations,
      queryParameters: query,
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>;

    return data
        .map((e) => ReciterModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<ChapterAudioTrackModel>> getReciterChapters(
    int recitationId,
  ) async {
    final response = await _client.get(
      ApiEndpoints.quranReciterChapters(recitationId),
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>? ?? const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(ChapterAudioTrackModel.fromJson)
        .toList();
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

    return VersePageModel.fromJson(response.data as Map<String, dynamic>);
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

    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>;

    return data
        .map((e) => VerseModel.fromJson(e as Map<String, dynamic>))
        .toList();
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

    final raw = response.data as Map<String, dynamic>;
    return ScheduleVersesModel.fromJson(raw['data'] as Map<String, dynamic>);
  }

  @override
  Future<GroupRelaySlotVersesModel> getRelaySlotVerses(
    String groupId,
    String slotId, {
    int? recitationId,
  }) async {
    final query = <String, dynamic>{};
    if (recitationId != null) {
      query['audio'] = recitationId;
    }

    final response = await _client.get(
      ApiEndpoints.quranGroupRelaySlotVerses(groupId, slotId),
      queryParameters: query.isNotEmpty ? query : null,
    );

    final raw = response.data as Map<String, dynamic>;
    return GroupRelaySlotVersesModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<String?> getAyahAudioUrl(int recitationId, String verseKey) async {
    final response = await _client.get(
      ApiEndpoints.quranAyahAudio(recitationId, verseKey),
    );

    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'];
    if (data is! List || data.isEmpty) return null;

    final first = data.first;
    if (first is! Map<String, dynamic>) return null;

    final audioUrl = first['audioUrl'] as String?;
    if (audioUrl != null && audioUrl.isNotEmpty) return audioUrl;

    final url = first['url'] as String?;
    if (url == null || url.isEmpty) return null;
    return url;
  }

  @override
  Future<MushafPageModel> getMushafPage(int page, {int? recitationId}) async {
    final query = <String, dynamic>{};
    if (recitationId != null) {
      query['audio'] = recitationId;
    }

    final response = await _client.get(
      ApiEndpoints.quranMushafPage(page),
      queryParameters: query.isNotEmpty ? query : null,
    );
    return MushafPageModel.fromJson(response.data as Map<String, dynamic>);
  }
}
