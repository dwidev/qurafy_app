import 'package:equatable/equatable.dart';

import 'khatam_archive.dart';

class KhatamArchivePagination extends Equatable {
  const KhatamArchivePagination({
    required this.archives,
    required this.page,
    required this.limit,
    required this.totalItems,
    required this.totalPages,
    required this.hasNextPage,
  });

  final List<KhatamArchive> archives;
  final int page;
  final int limit;
  final int totalItems;
  final int totalPages;
  final bool hasNextPage;

  @override
  List<Object?> get props => [
    archives,
    page,
    limit,
    totalItems,
    totalPages,
    hasNextPage,
  ];
}
