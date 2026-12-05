import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/localization/localized_copy.dart';
import '../../../../../core/network/error/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../domain/usecases/export_khatam_archives_use_case.dart';
import '../../../domain/usecases/get_khatam_archive_share_summary_use_case.dart';
import '../../../domain/usecases/get_khatam_archive_use_case.dart';
import '../../../domain/usecases/get_khatam_archives_use_case.dart';
import '../../utils/khatam_error_message.dart';
import 'khatam_archive_event.dart';
import 'khatam_archive_state.dart';

@injectable
class KhatamArchiveBloc extends Bloc<KhatamArchiveEvent, KhatamArchiveState> {
  KhatamArchiveBloc(
    this._getArchives,
    this._getArchive,
    this._exportArchives,
    this._getShareSummary,
  ) : super(const KhatamArchiveInitial()) {
    on<LoadKhatamArchivesEvent>(_onLoadArchives);
    on<LoadMoreKhatamArchivesEvent>(_onLoadMoreArchives);
    on<RetryKhatamArchivesEvent>((event, emit) {
      add(LoadKhatamArchivesEvent(language: _language));
    });
    on<RetryMoreKhatamArchivesEvent>(_onRetryMoreArchives);
    on<LoadKhatamArchiveDetailEvent>(_onLoadDetail);
    on<RetryKhatamArchiveDetailEvent>((event, emit) {
      final planId = _lastDetailPlanId;
      if (planId != null) {
        add(LoadKhatamArchiveDetailEvent(planId, language: _language));
      }
    });
    on<ExportKhatamArchivesEvent>(_onExport);
    on<ShareKhatamArchiveEvent>(_onShare);
    on<ClearKhatamArchiveActionEvent>(_onClearAction);
  }

  final GetKhatamArchivesUseCase _getArchives;
  final GetKhatamArchiveUseCase _getArchive;
  final ExportKhatamArchivesUseCase _exportArchives;
  final GetKhatamArchiveShareSummaryUseCase _getShareSummary;
  String? _lastDetailPlanId;
  String _language = 'id';
  bool _loadingNextPage = false;
  bool _exportInProgress = false;
  bool _shareInProgress = false;

  Future<void> _onLoadArchives(
    LoadKhatamArchivesEvent event,
    Emitter<KhatamArchiveState> emit,
  ) async {
    _language = event.language;
    final current = state;
    if (!event.refresh && current is KhatamArchiveLoaded) {
      emit(current.copyWith(isRefreshing: false, clearListError: true));
    } else if (event.refresh && current is KhatamArchiveLoaded) {
      emit(current.copyWith(isRefreshing: true, clearListError: true));
    } else {
      emit(const KhatamArchiveLoading());
    }

    final result = await _getArchives(const GetKhatamArchivesParams());
    final l10n = await localizationsFor(event.language);
    result.fold(
      (failure) {
        if (current is KhatamArchiveLoaded) {
          emit(
            current.copyWith(
              isRefreshing: false,
              listError: localizeKhatamFailure(l10n, failure),
              listErrorOnNextPage: false,
            ),
          );
        } else {
          emit(KhatamArchiveError(localizeKhatamFailure(l10n, failure)));
        }
      },
      (pagination) => emit(
        KhatamArchiveLoaded(
          archives: pagination.archives,
          currentPage: pagination.page,
          hasNextPage: pagination.hasNextPage,
        ),
      ),
    );
  }

  void _onRetryMoreArchives(
    RetryMoreKhatamArchivesEvent event,
    Emitter<KhatamArchiveState> emit,
  ) {
    final current = state;
    if (current is KhatamArchiveLoaded) {
      emit(current.copyWith(clearListError: true));
      add(LoadMoreKhatamArchivesEvent(language: _language));
    }
  }

  Future<void> _onLoadMoreArchives(
    LoadMoreKhatamArchivesEvent event,
    Emitter<KhatamArchiveState> emit,
  ) async {
    _language = event.language;
    final current = state;
    if (current is! KhatamArchiveLoaded ||
        !current.hasNextPage ||
        current.isLoadingMore ||
        _loadingNextPage) {
      return;
    }

    _loadingNextPage = true;
    emit(current.copyWith(isLoadingMore: true, clearListError: true));
    final nextPage = current.currentPage + 1;
    final result = await _getArchives(
      GetKhatamArchivesParams(page: nextPage, limit: 10),
    );
    final l10n = await localizationsFor(event.language);
    result.fold(
      (failure) => emit(
        current.copyWith(
          isLoadingMore: false,
          listError: localizeKhatamFailure(l10n, failure),
          listErrorOnNextPage: true,
        ),
      ),
      (pagination) {
        final seen = current.archives.map((archive) => archive.planId).toSet();
        final nextArchives = pagination.archives
            .where((archive) => seen.add(archive.planId))
            .toList();
        emit(
          current.copyWith(
            archives: [...current.archives, ...nextArchives],
            currentPage: pagination.page,
            hasNextPage: pagination.hasNextPage,
            isLoadingMore: false,
          ),
        );
      },
    );
    _loadingNextPage = false;
  }

  Future<void> _onLoadDetail(
    LoadKhatamArchiveDetailEvent event,
    Emitter<KhatamArchiveState> emit,
  ) async {
    _language = event.language;
    _lastDetailPlanId = event.planId;
    final current = state;
    final loaded = current is KhatamArchiveLoaded
        ? current
        : const KhatamArchiveLoaded(
            archives: [],
            currentPage: 1,
            hasNextPage: false,
          );
    emit(
      loaded.copyWith(
        isLoadingDetail: true,
        clearDetail: true,
        clearDetailError: true,
        detailNotFound: false,
      ),
    );

    final result = await _getArchive(event.planId);
    final l10n = await localizationsFor(event.language);
    result.fold(
      (failure) => emit(
        loaded.copyWith(
          isLoadingDetail: false,
          detailError: localizeKhatamFailure(l10n, failure),
          detailNotFound:
              failure is ServerFailure &&
              failure.statusCode == 404 &&
              failure.code == 'KHATAM_ARCHIVE_NOT_FOUND',
        ),
      ),
      (detail) => emit(loaded.copyWith(isLoadingDetail: false, detail: detail)),
    );
  }

  Future<void> _onExport(
    ExportKhatamArchivesEvent event,
    Emitter<KhatamArchiveState> emit,
  ) async {
    _language = event.language;
    if (_exportInProgress) return;
    _exportInProgress = true;
    final current = state;
    final loaded = current is KhatamArchiveLoaded
        ? current
        : const KhatamArchiveLoaded(
            archives: [],
            currentPage: 1,
            hasNextPage: false,
          );
    emit(
      loaded.copyWith(
        isExporting: true,
        clearExportError: true,
        clearExportedCsv: true,
        exportProRequired: false,
      ),
    );

    try {
      final result = await _exportArchives(const NoParams());
      final latest = state;
      if (emit.isDone || latest is! KhatamArchiveLoaded) return;
      final l10n = await localizationsFor(event.language);
      result.fold(
        (failure) => emit(
          latest.copyWith(
            isExporting: false,
            exportError: localizeKhatamFailure(l10n, failure),
            exportProRequired:
                failure is ServerFailure &&
                failure.statusCode == 422 &&
                failure.code == 'ARCHIVE_EXPORT_PRO_REQUIRED',
          ),
        ),
        (bytes) =>
            emit(latest.copyWith(isExporting: false, exportedCsv: bytes)),
      );
    } finally {
      _exportInProgress = false;
    }
  }

  Future<void> _onShare(
    ShareKhatamArchiveEvent event,
    Emitter<KhatamArchiveState> emit,
  ) async {
    _language = event.language;
    if (_shareInProgress) return;
    _shareInProgress = true;
    final current = state;
    final loaded = current is KhatamArchiveLoaded
        ? current
        : const KhatamArchiveLoaded(
            archives: [],
            currentPage: 1,
            hasNextPage: false,
          );
    emit(
      loaded.copyWith(
        isSharing: true,
        clearShareError: true,
        clearShareSummary: true,
        shareProRequired: false,
      ),
    );

    try {
      final result = await _getShareSummary(event.planId);
      final latest = state;
      if (emit.isDone || latest is! KhatamArchiveLoaded) return;
      final l10n = await localizationsFor(event.language);
      result.fold(
        (failure) => emit(
          latest.copyWith(
            isSharing: false,
            shareError: localizeKhatamFailure(l10n, failure),
            shareProRequired:
                failure is ServerFailure &&
                failure.statusCode == 422 &&
                failure.code == 'ARCHIVE_SHARE_PRO_REQUIRED',
          ),
        ),
        (summary) =>
            emit(latest.copyWith(isSharing: false, shareSummary: summary)),
      );
    } finally {
      _shareInProgress = false;
    }
  }

  void _onClearAction(
    ClearKhatamArchiveActionEvent event,
    Emitter<KhatamArchiveState> emit,
  ) {
    final current = state;
    if (current is KhatamArchiveLoaded) {
      emit(
        current.copyWith(
          clearExportedCsv: true,
          clearExportError: true,
          exportProRequired: false,
          clearShareSummary: true,
          clearShareError: true,
          shareProRequired: false,
        ),
      );
    }
  }
}
