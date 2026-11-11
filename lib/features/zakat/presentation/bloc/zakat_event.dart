import 'package:equatable/equatable.dart';

abstract class ZakatEvent extends Equatable {
  const ZakatEvent();

  @override
  List<Object?> get props => [];
}

class ZakatAmountChanged extends ZakatEvent {
  /// Rupiah. Nol saat isian kosong.
  final int amount;

  const ZakatAmountChanged(this.amount);

  @override
  List<Object?> get props => [amount];
}

class ZakatGoldPriceChanged extends ZakatEvent {
  /// Harga emas per gram dalam rupiah. Nol saat isian kosong.
  final int goldPricePerGram;

  const ZakatGoldPriceChanged(this.goldPricePerGram);

  @override
  List<Object?> get props => [goldPricePerGram];
}

class ZakatGoldPriceRequested extends ZakatEvent {
  /// Lewati cache dan ambil harga terbaru dari jaringan.
  final bool forceRefresh;

  const ZakatGoldPriceRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}
