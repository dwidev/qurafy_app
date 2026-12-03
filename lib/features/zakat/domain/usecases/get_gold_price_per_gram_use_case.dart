import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/gold_price.dart';
import '../repositories/gold_price_repository.dart';

class GetGoldPriceParams extends Equatable {
  /// Lewati cache dan ambil harga terbaru dari jaringan.
  final bool forceRefresh;

  const GetGoldPriceParams({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

/// Konversi harga emas spot (rupiah per troy ounce) menjadi rupiah per gram.
@injectable
class GetGoldPricePerGramUseCase
    extends UseCase<GoldPrice, GetGoldPriceParams> {
  static const double _troyOunceGrams = 31.1034768;

  final GoldPriceRepository _repository;

  const GetGoldPricePerGramUseCase(this._repository);

  @override
  Future<GoldPrice> processCall(GetGoldPriceParams params) async {
    final idrPerOunce = await _repository.getIdrPerOunce(
      forceRefresh: params.forceRefresh,
    );
    final pricePerGram = idrPerOunce / _troyOunceGrams;
    if (pricePerGram <= 0) {
      throw const ServerException(
        message: '',
        code: 'ZAKAT_GOLD_PRICE_INVALID',
      );
    }
    return GoldPrice(pricePerGram: pricePerGram.round());
  }
}
