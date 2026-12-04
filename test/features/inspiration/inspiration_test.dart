import 'package:flutter_test/flutter_test.dart';

import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/inspiration/data/datasources/inspiration_remote_data_source.dart';
import 'package:qurafy_app/features/inspiration/data/repositories/inspiration_repository_impl.dart';
import 'package:qurafy_app/features/inspiration/domain/entities/inspiration_category.dart';
import 'package:qurafy_app/features/inspiration/domain/usecases/get_inspiration_categories_use_case.dart';
import 'package:qurafy_app/features/inspiration/domain/usecases/get_inspiration_category_use_case.dart';
import 'package:qurafy_app/features/inspiration/presentation/cubit/inspiration_categories_cubit.dart';
import 'package:qurafy_app/features/inspiration/presentation/cubit/inspiration_detail_cubit.dart';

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
}
