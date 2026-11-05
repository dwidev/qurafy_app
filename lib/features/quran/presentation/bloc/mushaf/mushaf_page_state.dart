import 'package:equatable/equatable.dart';

import '../../../domain/entities/mushaf_page.dart';
import '../../../../../core/network/error/failures.dart';

sealed class MushafPageState extends Equatable {
  const MushafPageState();

  @override
  List<Object?> get props => [];
}

final class MushafPageInitial extends MushafPageState {
  const MushafPageInitial();
}

final class MushafPageLoading extends MushafPageState {
  const MushafPageLoading();
}

final class MushafPageLoaded extends MushafPageState {
  final MushafPage page;

  const MushafPageLoaded(this.page);

  @override
  List<Object?> get props => [page];
}

final class MushafPageError extends MushafPageState {
  final Failure failure;

  const MushafPageError(this.failure);

  @override
  List<Object?> get props => [failure];
}
