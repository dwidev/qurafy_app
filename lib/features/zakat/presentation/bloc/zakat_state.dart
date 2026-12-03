import 'package:equatable/equatable.dart';

import '../../domain/entities/zakat_calculation.dart';

class ZakatState extends Equatable {
  final int amount;
  final int goldPricePerGram;

  /// `null` selama isian belum lengkap atau tidak valid.
  final ZakatCalculation? calculation;

  /// Pesan galat isian manual; `null` bila isian valid.
  final String? errorMessage;

  /// Kode galat isian manual, dipakai UI untuk memilih pesan terlokalisasi.
  final String? errorCode;

  final bool isFetchingGoldPrice;

  /// Menandai kegagalan mengambil harga emas otomatis agar pesan bisa dilokalkan di UI.
  final bool hasGoldPriceFetchError;

  const ZakatState({
    this.amount = 0,
    this.goldPricePerGram = 0,
    this.calculation,
    this.errorMessage,
    this.errorCode,
    this.isFetchingGoldPrice = false,
    this.hasGoldPriceFetchError = false,
  });

  ZakatState copyWith({
    int? amount,
    int? goldPricePerGram,
    ZakatCalculation? calculation,
    String? errorMessage,
    String? errorCode,
    bool? isFetchingGoldPrice,
    bool? hasGoldPriceFetchError,
    bool clearCalculation = false,
    bool clearError = false,
    bool clearGoldPriceFetchError = false,
  }) {
    return ZakatState(
      amount: amount ?? this.amount,
      goldPricePerGram: goldPricePerGram ?? this.goldPricePerGram,
      calculation: clearCalculation ? null : calculation ?? this.calculation,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
      isFetchingGoldPrice: isFetchingGoldPrice ?? this.isFetchingGoldPrice,
      hasGoldPriceFetchError: clearGoldPriceFetchError
          ? false
          : hasGoldPriceFetchError ?? this.hasGoldPriceFetchError,
    );
  }

  @override
  List<Object?> get props => [
    amount,
    goldPricePerGram,
    calculation,
    errorMessage,
    errorCode,
    isFetchingGoldPrice,
    hasGoldPriceFetchError,
  ];
}
