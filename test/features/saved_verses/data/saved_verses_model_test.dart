import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/saved_verses/data/models/requests/create_bookmark_request_model.dart';
import 'package:qurafy_app/features/saved_verses/data/models/requests/toggle_favorite_request_model.dart';
import 'package:qurafy_app/features/saved_verses/data/models/requests/update_bookmark_note_request_model.dart';
import 'package:qurafy_app/features/saved_verses/data/models/saved_verse_model.dart';
import 'package:qurafy_app/features/saved_verses/domain/entities/saved_verse.dart';
import 'package:qurafy_app/features/saved_verses/domain/usecases/create_bookmark_use_case.dart';
import 'package:qurafy_app/features/saved_verses/domain/usecases/toggle_favorite_use_case.dart';
import 'package:qurafy_app/features/saved_verses/domain/usecases/update_bookmark_note_use_case.dart';

void main() {
  group('SavedVerses Models & Contract Parsing', () {
    test('parses SavedVerseModel from exact API contract JSON', () {
      final json = {
        'id': 'a3b8c9d0-1111-2222-3333-444455556666',
        'surahNumber': 2,
        'verseNumber': 286,
        'verseKey': '2:286',
        'pageNumber': 49,
        'juzNumber': 3,
        'surahName': 'Al-Baqarah',
        'type': 'bookmark',
        'note': 'Pengingat utama saat merasa lelah.',
        'textUthmani': 'لَا يُكَلِّفُ ٱللَّهُ نَفْسًا إِلَّا وُسْعَهَا...',
        'textIndopak': 'لَا يُكَلِّفُ اللهُ نَفْسًا اِلَّا وُسْعَهَا...',
        'textImlaei': 'لا يكلف الله نفسا إلا وسعها...',
        'translationId': 'Allah tidak membebani seseorang...',
        'translationEn': 'Allah does not charge a soul...',
        'transliteration': 'lā yukallifullāhu...',
        'createdAt': '2026-09-17T08:30:00Z',
        'updatedAt': '2026-09-17T08:30:00Z',
      };

      final model = SavedVerseModel.fromJson(json);

      expect(model.id, 'a3b8c9d0-1111-2222-3333-444455556666');
      expect(model.surahNumber, 2);
      expect(model.verseNumber, 286);
      expect(model.type, SavedVerseType.bookmark);
      expect(model.note, 'Pengingat utama saat merasa lelah.');
      expect(model.translationId, 'Allah tidak membebani seseorang...');
    });

    test('parses ToggleFavoriteResultModel from API contract response', () {
      final json = {
        'id': 'b4c9d0e1-2222-3333-4444-555566667777',
        'isFavorite': true,
        'surahNumber': 13,
        'verseNumber': 28,
      };

      final model = ToggleFavoriteResultModel.fromJson(json);

      expect(model.id, 'b4c9d0e1-2222-3333-4444-555566667777');
      expect(model.isFavorite, isTrue);
      expect(model.surahNumber, 13);
      expect(model.verseNumber, 28);
    });

    test('parses SurahSavedStatusModel from status API response', () {
      final json = {
        'surahNumber': 2,
        'favorites': [28, 255, 286],
        'bookmarked': [286],
      };

      final model = SurahSavedStatusModel.fromJson(json);

      expect(model.surahNumber, 2);
      expect(model.favorites, [28, 255, 286]);
      expect(model.bookmarked, [286]);
    });

    test('Request DTOs serialization from domain params', () {
      const toggleParams = ToggleFavoriteParams(
        surahNumber: 2,
        verseNumber: 255,
      );
      final toggleDto = ToggleFavoriteRequestModel.fromDomain(toggleParams);
      expect(toggleDto.toJson(), {'surahNumber': 2, 'verseNumber': 255});

      const createBookmarkParams = CreateBookmarkParams(
        surahNumber: 2,
        verseNumber: 286,
        note: 'Refleksi harian',
      );
      final createDto = CreateBookmarkRequestModel.fromDomain(
        createBookmarkParams,
      );
      expect(createDto.toJson(), {
        'surahNumber': 2,
        'verseNumber': 286,
        'note': 'Refleksi harian',
      });

      const updateParams = UpdateBookmarkNoteParams(
        id: '123',
        note: 'Catatan baru',
      );
      final updateDto = UpdateBookmarkNoteRequestModel.fromDomain(updateParams);
      expect(updateDto.toJson(), {'note': 'Catatan baru'});
    });
  });
}
