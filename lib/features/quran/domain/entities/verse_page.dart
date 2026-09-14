import 'package:equatable/equatable.dart';

import 'verse.dart';

class VersePage extends Equatable {
  final List<Verse> verses;
  final int currentPage;
  final int totalPages;

  const VersePage({
    required this.verses,
    required this.currentPage,
    required this.totalPages,
  });

  bool get hasNextPage => currentPage < totalPages;

  @override
  List<Object?> get props => [verses, currentPage, totalPages];
}
