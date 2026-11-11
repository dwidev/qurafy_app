import 'package:equatable/equatable.dart';

import '../../domain/entities/zakat_calculation.dart';

class ZakatState extends Equatable {
  final int amount;
  final int goldPricePerGram;

  /// `null` selama isian belum lengkap atau tidak valid.
  final ZakatCalculation? calculation;

  /// Pesan galat isian manual; `null` bila isian valid.
  final String? errorMessage;

  final bool isFetchingGoldPrice;

  /// Pesan galat saat mengambil harga emas otomatis.
  final String? goldPriceFetchError;

  const ZakatState({
    this.amount = 0,
    this.goldPricePerGram = 0,
    this.calculation,
    this.errorMessage,
    this.isFetchingGoldPrice = false,
    this.goldPriceFetchError,
  });

  ZakatState copyWith({
    int? amount,
    int? goldPricePerGram,
    ZakatCalculation? calculation,
    String? errorMessage,
    bool? isFetchingGoldPrice,
    String? goldPriceFetchError,
    bool clearCalculation = false,
    bool clearError = false,
    bool clearGoldPriceFetchError = false,
  }) {
    return ZakatState(
      amount: amount ?? this.amount,
      goldPricePerGram: goldPricePerGram ?? this.goldPricePerGram,
      calculation: clearCalculation ? null : calculation ?? this.calculation,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isFetchingGoldPrice: isFetchingGoldPrice ?? this.isFetchingGoldPrice,
      goldPriceFetchError: clearGoldPriceFetchError
          ? null
          : goldPriceFetchError ?? this.goldPriceFetchError,
    );
  }

  @override
  List<Object?> get props => [
    amount,
    goldPricePerGram,
    calculation,
    errorMessage,
    isFetchingGoldPrice,
    goldPriceFetchError,
  ];
}
