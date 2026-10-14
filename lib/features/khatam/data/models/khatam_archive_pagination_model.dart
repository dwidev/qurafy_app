import '../../domain/entities/khatam_archive_pagination.dart';
import 'khatam_archive_model.dart';

class KhatamArchivePaginationModel extends KhatamArchivePagination {
  const KhatamArchivePaginationModel({
    required super.archives,
    required super.page,
    required super.limit,
    required super.totalItems,
    required super.totalPages,
    required super.hasNextPage,
  });

  factory KhatamArchivePaginationModel.fromJson(Map<String, dynamic> json) {
    final rawArchives = json['data'] as List<dynamic>;
    final pagination = json['pagination'] as Map<String, dynamic>;

    return KhatamArchivePaginationModel(
      archives: rawArchives
          .map(
            (archive) =>
                KhatamArchiveModel.fromJson(archive as Map<String, dynamic>),
          )
          .toList(growable: false),
      page: pagination['page'] as int,
      limit: pagination['limit'] as int,
      totalItems: pagination['totalItems'] as int,
      totalPages: pagination['totalPages'] as int,
      hasNextPage: pagination['hasNextPage'] as bool,
    );
  }
}
