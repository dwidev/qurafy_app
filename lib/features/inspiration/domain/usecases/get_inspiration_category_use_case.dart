import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/inspiration_category.dart';
import '../repositories/inspiration_repository.dart';

class GetInspirationCategoryParams extends Equatable {
  final String slug;
  final String lang;

  const GetInspirationCategoryParams({required this.slug, required this.lang});

  @override
  List<Object?> get props => [slug, lang];
}

@injectable
class GetInspirationCategoryUseCase
    extends UseCase<InspirationCategoryDetail, GetInspirationCategoryParams> {
  final InspirationRepository _repository;

  const GetInspirationCategoryUseCase(this._repository);

  @override
  Future<InspirationCategoryDetail> processCall(
    GetInspirationCategoryParams params,
  ) => _repository.getCategory(slug: params.slug, lang: params.lang);
}
