import 'package:flutter_test/flutter_test.dart';

import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/inspiration/data/datasources/inspiration_remote_data_source.dart';
import 'package:qurafy_app/features/inspiration/data/models/inspiration_models.dart';
import 'package:qurafy_app/features/inspiration/data/repositories/inspiration_repository_impl.dart';
import 'package:qurafy_app/features/inspiration/domain/entities/inspiration_category.dart';
import 'package:qurafy_app/features/inspiration/domain/usecases/get_inspiration_categories_use_case.dart';
import 'package:qurafy_app/features/inspiration/domain/usecases/get_inspiration_category_use_case.dart';
import 'package:qurafy_app/features/inspiration/presentation/cubit/inspiration_categories_cubit.dart';
import 'package:qurafy_app/features/inspiration/presentation/cubit/inspiration_detail_cubit.dart';
import 'package:qurafy_app/features/share_card/domain/entities/share_card_data.dart';

class _FakeRemote implements InspirationRemoteDataSource {
  int categoryCalls = 0;
  int detailCalls = 0;
  bool throwNotFound = false;
  List<InspirationCategory> categories = const [
    InspirationCategory(
      slug: 'patience',
      title: 'Sabar',
      description: 'Menahan diri.',
      quoteCount: 10,
    ),
  ];

  @override
  Future<List<InspirationCategory>> getCategories({
    required String lang,
  }) async {
    categoryCalls++;
    return categories;
  }

  @override
  Future<InspirationCategoryDetail> getCategory({
    required String slug,
    required String lang,
  }) async {
    detailCalls++;
    if (throwNotFound) {
      throw const ServerException(
        message: 'not found',
        code: 'INSPIRATION_CATEGORY_NOT_FOUND',
        statusCode: 404,
      );
    }
    return InspirationCategoryDetail(
      slug: slug,
      title: 'Sabar',
      description: 'Menahan diri.',
      verses: const [
        InspirationVerse(
          verseKey: '2:153',
          surahName: 'Al-Baqarah',
          surahNameArabic: 'البقرة',
          surahNumber: 2,
          verseNumber: 153,
          positionLabel: 'Juz 2',
          textUthmani: 'يَٰٓأَيُّهَا',
          translation: 'Wahai orang-orang yang beriman',
          reference: 'QS. Al-Baqarah: 153',
        ),
      ],
    );
  }
}

void main() {
  test('teks ayat dibersihkan dari markup dan PUA', () {
    const verse = InspirationVerse(
      verseKey: '2:153',
      surahName: 'Al-Baqarah',
      textUthmani: 'يَ<rule class=tajweed>ٰٓ</rule>أَيُّهَا\uE021',
      translation: 'Wahai <sup>1</sup> orang beriman',
    );

    expect(verse.displayText, 'يَٰٓأَيُّهَا');
    expect(verse.displayTranslation, 'Wahai orang beriman');
  });

  group('repository cache', () {
    test('kategori dan detail memakai cache per bahasa', () async {
      final remote = _FakeRemote();
      final repo = InspirationRepositoryImpl(
        remote,
        QurafyInMemoryCacheManager(),
      );

      await repo.getCategories(lang: 'id');
      await repo.getCategories(lang: 'id');
      expect(remote.categoryCalls, 1);

      await repo.getCategories(lang: 'en');
      expect(remote.categoryCalls, 2);

      await repo.getCategory(slug: 'patience', lang: 'id');
      await repo.getCategory(slug: 'patience', lang: 'id');
      expect(remote.detailCalls, 1);
    });
  });

  group('cubit', () {
    test('memuat kategori', () async {
      final remote = _FakeRemote();
      final cubit = InspirationCategoriesCubit(
        GetInspirationCategoriesUseCase(
          InspirationRepositoryImpl(remote, QurafyInMemoryCacheManager()),
        ),
      );

      await cubit.load('id');

      expect(cubit.state, isA<InspirationCategoriesLoaded>());
      expect(
        (cubit.state as InspirationCategoriesLoaded).categories.single.slug,
        'patience',
      );
    });

    test('detail kategori tidak ditemukan menjadi notFound', () async {
      final remote = _FakeRemote()..throwNotFound = true;
      final cubit = InspirationDetailCubit(
        GetInspirationCategoryUseCase(
          InspirationRepositoryImpl(remote, QurafyInMemoryCacheManager()),
        ),
      );

      await cubit.load(slug: 'missing', lang: 'id');

      final state = cubit.state as InspirationDetailError;
      expect(state.notFound, isTrue);
      expect(state.code, 'INSPIRATION_CATEGORY_NOT_FOUND');
    });

    test('memuat detail kategori', () async {
      final remote = _FakeRemote();
      final cubit = InspirationDetailCubit(
        GetInspirationCategoryUseCase(
          InspirationRepositoryImpl(remote, QurafyInMemoryCacheManager()),
        ),
      );

      await cubit.load(slug: 'patience', lang: 'id');

      final state = cubit.state as InspirationDetailLoaded;
      expect(state.detail.verses.single.chapterNumber, 2);
      expect(state.detail.verses.single.ayahNumber, 153);
    });
  });

  group('kartu share', () {
    // 3:89 di teks Uthmani memuat U+06DF (small high rounded zero) yang tidak
    // punya glif di font kartu share sehingga tampil sebagai dotted circle.
    const verse = InspirationVerse(
      verseKey: '3:89',
      surahName: 'Ali \u2018Imran',
      surahNumber: 3,
      textUthmani: '\u0625\u0650\u0644\u064e\u0651\u0627 \u0671\u0644\u064e\u0651\u0630\u0650\u064a\u0646\u064e\u06df',
      textImlaei: '\u0625\u0644\u064e\u0651\u0627 \u0671\u0644\u064e\u0651\u0630\u0650\u064a\u0646\u064e',
      textIndopak: '\u0627\u0650\u0644\u064e\u0651\u0627 \u0627\u0644\u064e\u0651\u0630\u0650\u064a\u06e1\u0646\u064e',
      translation: 'Kecuali orang-orang yang bertobat',
      reference: 'QS. Ali \u2018Imran 3:89',
    );

    test('memakai textImlaei sehingga bebas U+06DF', () {
      final data = ShareCardVerseData.fromVerse(
        surahName: verse.surahName,
        surahNameArabic: verse.surahNameArabic,
        surahNumber: '${verse.surahNumber}',
        verseLabel: '${verse.ayahNumber}',
        arabicText: verse.shareArabicText,
        arabicTextIndopak: verse.textIndopak,
        translation: verse.translation,
        positionLabel: verse.positionLabel,
      );

      expect(data.arabicText.contains('\u06DF'), isFalse);
      expect(data.arabicText, verse.textImlaei);
      expect(data.arabicTextIndopak, verse.textIndopak);
    });

    test('fallback ke Uthmani bersih bila textImlaei kosong', () {
      const tanpaImlaei = InspirationVerse(
        verseKey: '2:153',
        surahName: 'Al-Baqarah',
        textUthmani: '<rule class=x>\u064a\u064e\u0627</rule>',
      );

      expect(tanpaImlaei.shareArabicText, '\u064a\u064e\u0627');
    });

    test('model memetakan textImlaei dan textIndopak', () {
      final model = InspirationVerseModel.fromJson(const {
        'verseKey': '3:89',
        'surahName': 'Ali Imran',
        'textUthmani': 'uthmani',
        'textImlaei': 'imlaei',
        'textIndopak': 'indopak',
      });

      expect(model.textImlaei, 'imlaei');
      expect(model.textIndopak, 'indopak');
      expect(model.shareArabicText, 'imlaei');
    });
  });
}
