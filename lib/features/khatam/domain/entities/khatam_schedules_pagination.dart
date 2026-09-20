import 'package:equatable/equatable.dart';

import 'khatam_schedule.dart';

class KhatamSchedulesPagination extends Equatable {
  final List<KhatamSchedule> schedules;
  final int page;
  final int limit;
  final int totalItems;
  final int totalPages;
  final bool hasNextPage;

  const KhatamSchedulesPagination({
    required this.schedules,
    required this.page,
    required this.limit,
    required this.totalItems,
    required this.totalPages,
    required this.hasNextPage,
  });

  const KhatamSchedulesPagination.empty()
    : schedules = const [],
      page = 1,
      limit = 10,
      totalItems = 0,
      totalPages = 0,
      hasNextPage = false;

  KhatamSchedulesPagination copyWith({
    List<KhatamSchedule>? schedules,
    int? page,
    int? limit,
    int? totalItems,
    int? totalPages,
    bool? hasNextPage,
  }) {
    return KhatamSchedulesPagination(
      schedules: schedules ?? this.schedules,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      totalItems: totalItems ?? this.totalItems,
      totalPages: totalPages ?? this.totalPages,
      hasNextPage: hasNextPage ?? this.hasNextPage,
    );
  }

  @override
  List<Object?> get props => [
    schedules,
    page,
    limit,
    totalItems,
    totalPages,
    hasNextPage,
  ];
}
