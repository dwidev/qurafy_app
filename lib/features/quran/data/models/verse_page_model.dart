import '../../domain/entities/verse_page.dart';
import 'verse_model.dart';

class VersePageModel extends VersePage {
  const VersePageModel({
    required super.verses,
    required super.currentPage,
    required super.totalPages,
  });

  factory VersePageModel.fromJson(Map<String, dynamic> json) {
    final verses = json['data']['verses'];
    final pagination = json['data']['pagination'];

    if (verses is! List<dynamic> || pagination is! Map<String, dynamic>) {
      throw const FormatException('Format halaman ayat tidak valid.');
    }

    final currentPage = pagination['current_page'];
    final totalPages = pagination['total_pages'];
    if (currentPage is! int || totalPages is! int) {
      throw const FormatException('Metadata pagination ayat tidak valid.');
    }

    return VersePageModel(
      verses: verses
          .map((verse) => VerseModel.fromJson(verse as Map<String, dynamic>))
          .toList(),
      currentPage: currentPage,
      totalPages: totalPages,
    );
  }
}
