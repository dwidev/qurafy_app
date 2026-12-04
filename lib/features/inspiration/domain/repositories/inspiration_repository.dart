import '../entities/inspiration_category.dart';

/// Kontrak data Inspiration. Return `Future` murni; pemetaan kegagalan
/// dilakukan use case (pola yang sama dengan fitur Khatam Bareng).
abstract class InspirationRepository {
  /// `GET /inspiration/categories?lang=`.
  Future<List<InspirationCategory>> getCategories({required String lang});

  /// `GET /inspiration/categories/{slug}?lang=`.
  Future<InspirationCategoryDetail> getCategory({
    required String slug,
    required String lang,
  });
}
