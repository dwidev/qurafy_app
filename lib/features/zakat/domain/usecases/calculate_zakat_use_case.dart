import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/failures.dart';
import '../entities/zakat_calculation.dart';

class CalculateZakatParams extends Equatable {
  final int amount;
  final int goldPricePerGram;

  const CalculateZakatParams({
    required this.amount,
    required this.goldPricePerGram,
  });

  @override
  List<Object?> get props => [amount, goldPricePerGram];
}

/// Hitung zakat maal: 2,5% dari harta yang sudah mencapai nisab 85 gram emas.
@injectable
class CalculateZakatUseCase {
  const CalculateZakatUseCase();

  Either<Failure, ZakatCalculation> call(CalculateZakatParams params) {
    if (params.amount <= 0) {
      return const Left(
        ValidationFailure(message: '', code: 'ZAKAT_AMOUNT_REQUIRED'),
      );
    }
    if (params.goldPricePerGram <= 0) {
      return const Left(
        ValidationFailure(message: '', code: 'ZAKAT_GOLD_PRICE_REQUIRED'),
      );
    }

    final nisab = params.goldPricePerGram * ZakatCalculation.nisabGoldGrams;
    final zakatAmount = params.amount >= nisab
        ? (params.amount / 40).round()
        : 0;

    return Right(
      ZakatCalculation(
        amount: params.amount,
        goldPricePerGram: params.goldPricePerGram,
        nisab: nisab,
        zakatAmount: zakatAmount,
      ),
    );
  }
}
