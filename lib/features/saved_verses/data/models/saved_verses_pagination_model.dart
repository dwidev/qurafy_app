import '../../domain/entities/saved_verses_pagination.dart';
import 'saved_verse_model.dart';

class SavedVersesPaginationModel extends SavedVersesPagination {
  const SavedVersesPaginationModel({
    required super.verses,
    required super.page,
    required super.limit,
    required super.totalItems,
    required super.totalPages,
    required super.hasNextPage,
  });

  factory SavedVersesPaginationModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] as List<dynamic>? ?? [];
    final verses = rawData
        .map((e) => SavedVerseModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};

    return SavedVersesPaginationModel(
      verses: verses,
      page: pagination['page'] as int? ?? 1,
      limit: pagination['limit'] as int? ?? 20,
      totalItems: pagination['totalItems'] as int? ?? verses.length,
      totalPages: pagination['totalPages'] as int? ?? 1,
      hasNextPage: pagination['hasNextPage'] as bool? ?? false,
    );
  }
}
