import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/inspiration_category.dart';
import '../../domain/usecases/get_inspiration_categories_use_case.dart';

abstract class InspirationCategoriesState extends Equatable {
  const InspirationCategoriesState();

  @override
  List<Object?> get props => [];
}

class InspirationCategoriesLoading extends InspirationCategoriesState {
  const InspirationCategoriesLoading();
}

class InspirationCategoriesLoaded extends InspirationCategoriesState {
  final List<InspirationCategory> categories;

  const InspirationCategoriesLoaded(this.categories);

  @override
  List<Object?> get props => [categories];
}

class InspirationCategoriesError extends InspirationCategoriesState {
  final String message;
  final String? code;

  const InspirationCategoriesError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}

@injectable
class InspirationCategoriesCubit extends Cubit<InspirationCategoriesState> {
  final GetInspirationCategoriesUseCase _getCategories;

  InspirationCategoriesCubit(this._getCategories)
    : super(const InspirationCategoriesLoading());

  Future<void> load(String lang) async {
    emit(const InspirationCategoriesLoading());
    final result = await _getCategories(
      GetInspirationCategoriesParams(lang: lang),
    );
    result.fold(
      (failure) =>
          emit(InspirationCategoriesError(failure.message, code: failure.code)),
      (categories) => emit(InspirationCategoriesLoaded(categories)),
    );
  }
}
