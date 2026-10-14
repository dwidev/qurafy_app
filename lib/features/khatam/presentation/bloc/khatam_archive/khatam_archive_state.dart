import 'package:equatable/equatable.dart';

import '../../../domain/entities/khatam_archive.dart';
import '../../../domain/entities/khatam_archive_detail.dart';
import '../../../domain/entities/khatam_archive_share_summary.dart';

abstract class KhatamArchiveState extends Equatable {
  const KhatamArchiveState();

  @override
  List<Object?> get props => [];
}

class KhatamArchiveInitial extends KhatamArchiveState {
  const KhatamArchiveInitial();
}

class KhatamArchiveLoading extends KhatamArchiveState {
  const KhatamArchiveLoading();
}

class KhatamArchiveLoaded extends KhatamArchiveState {
  const KhatamArchiveLoaded({
    required this.archives,
    required this.currentPage,
    required this.hasNextPage,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.listError,
    this.listErrorOnNextPage = false,
    this.detail,
    this.isLoadingDetail = false,
    this.detailError,
    this.detailNotFound = false,
    this.isExporting = false,
    this.exportedCsv,
    this.exportError,
    this.exportProRequired = false,
    this.isSharing = false,
    this.shareSummary,
    this.shareError,
    this.shareProRequired = false,
  });

  final List<KhatamArchive> archives;
  final int currentPage;
  final bool hasNextPage;
  final bool isRefreshing;
  final bool isLoadingMore;
  final String? listError;
  final bool listErrorOnNextPage;
  final KhatamArchiveDetail? detail;
  final bool isLoadingDetail;
  final String? detailError;
  final bool detailNotFound;
  final bool isExporting;
  final List<int>? exportedCsv;
  final String? exportError;
  final bool exportProRequired;
  final bool isSharing;
  final KhatamArchiveShareSummary? shareSummary;
  final String? shareError;
  final bool shareProRequired;

  KhatamArchiveLoaded copyWith({
    List<KhatamArchive>? archives,
    int? currentPage,
    bool? hasNextPage,
    bool? isRefreshing,
    bool? isLoadingMore,
    String? listError,
    bool clearListError = false,
    bool? listErrorOnNextPage,
    KhatamArchiveDetail? detail,
    bool? isLoadingDetail,
    String? detailError,
    bool clearDetail = false,
    bool clearDetailError = false,
    bool? detailNotFound,
    bool? isExporting,
    List<int>? exportedCsv,
    bool clearExportedCsv = false,
    String? exportError,
    bool clearExportError = false,
    bool? exportProRequired,
    bool? isSharing,
    KhatamArchiveShareSummary? shareSummary,
    bool clearShareSummary = false,
    String? shareError,
    bool clearShareError = false,
    bool? shareProRequired,
  }) {
    return KhatamArchiveLoaded(
      archives: archives ?? this.archives,
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      listError: clearListError ? null : (listError ?? this.listError),
      listErrorOnNextPage: clearListError
          ? false
          : (listErrorOnNextPage ?? this.listErrorOnNextPage),
      detail: clearDetail ? null : (detail ?? this.detail),
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      detailError: clearDetailError ? null : (detailError ?? this.detailError),
      detailNotFound: detailNotFound ?? this.detailNotFound,
      isExporting: isExporting ?? this.isExporting,
      exportedCsv: clearExportedCsv ? null : (exportedCsv ?? this.exportedCsv),
      exportError: clearExportError ? null : (exportError ?? this.exportError),
      exportProRequired: exportProRequired ?? this.exportProRequired,
      isSharing: isSharing ?? this.isSharing,
      shareSummary: clearShareSummary
          ? null
          : (shareSummary ?? this.shareSummary),
      shareError: clearShareError ? null : (shareError ?? this.shareError),
      shareProRequired: shareProRequired ?? this.shareProRequired,
    );
  }

  @override
  List<Object?> get props => [
    archives,
    currentPage,
    hasNextPage,
    isRefreshing,
    isLoadingMore,
    listError,
    listErrorOnNextPage,
    detail,
    isLoadingDetail,
    detailError,
    detailNotFound,
    isExporting,
    exportedCsv,
    exportError,
    exportProRequired,
    isSharing,
    shareSummary,
    shareError,
    shareProRequired,
  ];
}

class KhatamArchiveError extends KhatamArchiveState {
  const KhatamArchiveError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
