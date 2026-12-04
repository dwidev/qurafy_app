import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/inspiration_category.dart';
import '../repositories/inspiration_repository.dart';

class GetInspirationCategoriesParams extends Equatable {
  /// Kode bahasa app (`id`/`en`), diambil page dari LocaleCubit.
  final String lang;

  const GetInspirationCategoriesParams({required this.lang});

  @override
  List<Object?> get props => [lang];
}

@injectable
class GetInspirationCategoriesUseCase
    extends UseCase<List<InspirationCategory>, GetInspirationCategoriesParams> {
  final InspirationRepository _repository;

  const GetInspirationCategoriesUseCase(this._repository);

  @override
  Future<List<InspirationCategory>> processCall(
    GetInspirationCategoriesParams params,
  ) => _repository.getCategories(lang: params.lang);
}
