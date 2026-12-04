import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failures.dart';
import '../../domain/entities/inspiration_category.dart';
import '../../domain/usecases/get_inspiration_category_use_case.dart';

abstract class InspirationDetailState extends Equatable {
  const InspirationDetailState();

  @override
  List<Object?> get props => [];
}

class InspirationDetailLoading extends InspirationDetailState {
  const InspirationDetailLoading();
}

class InspirationDetailLoaded extends InspirationDetailState {
  final InspirationCategoryDetail detail;

  const InspirationDetailLoaded(this.detail);

  @override
  List<Object?> get props => [detail];
}

class InspirationDetailError extends InspirationDetailState {
  final String message;
  final String? code;

  /// Kategori tidak ada (404) — halaman menampilkan keadaan kosong, bukan
  /// tombol coba lagi yang sia-sia.
  final bool notFound;

  const InspirationDetailError(
    this.message, {
    this.code,
    this.notFound = false,
  });

  @override
  List<Object?> get props => [message, code, notFound];
}

@injectable
class InspirationDetailCubit extends Cubit<InspirationDetailState> {
  final GetInspirationCategoryUseCase _getCategory;

  InspirationDetailCubit(this._getCategory)
    : super(const InspirationDetailLoading());

  Future<void> load({required String slug, required String lang}) async {
    emit(const InspirationDetailLoading());
    final result = await _getCategory(
      GetInspirationCategoryParams(slug: slug, lang: lang),
    );
    result.fold(
      (failure) => emit(
        InspirationDetailError(
          failure.message,
          code: failure.code,
          notFound: failure is ServerFailure && failure.statusCode == 404,
        ),
      ),
      (detail) => emit(InspirationDetailLoaded(detail)),
    );
  }
}
