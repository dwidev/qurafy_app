import 'package:equatable/equatable.dart';

import 'saved_verse.dart';

class SavedVersesPagination extends Equatable {
  final List<SavedVerse> verses;
  final int page;
  final int limit;
  final int totalItems;
  final int totalPages;
  final bool hasNextPage;

  const SavedVersesPagination({
    required this.verses,
    required this.page,
    required this.limit,
    required this.totalItems,
    required this.totalPages,
    required this.hasNextPage,
  });

  @override
  List<Object?> get props => [
    verses,
    page,
    limit,
    totalItems,
    totalPages,
    hasNextPage,
  ];
}
