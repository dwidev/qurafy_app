import '../../domain/entities/verse_page.dart';
import 'verse_model.dart';

class VersePageModel extends VersePage {
  const VersePageModel({
    required super.verses,
    required super.currentPage,
    required super.totalPages,
  });

  factory VersePageModel.fromJson(Map<String, dynamic> json) {
    final versesRaw = json['data'] as List<dynamic>? ?? [];
    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};

    final currentPage = pagination['page'] as int? ?? 1;
    final totalPages = pagination['totalPages'] as int? ?? 1;

    return VersePageModel(
      verses: versesRaw
          .whereType<Map<String, dynamic>>()
          .map((verse) => VerseModel.fromJson(verse))
          .toList(),
      currentPage: currentPage,
      totalPages: totalPages,
    );
  }
}
