import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/usecases/calculate_zakat_use_case.dart';
import '../../domain/usecases/get_gold_price_per_gram_use_case.dart';
import 'zakat_event.dart';
import 'zakat_state.dart';

/// Menyimpan isian kalkulator zakat dan menghitung ulang setiap kali isian
/// berubah.
@injectable
class ZakatBloc extends Bloc<ZakatEvent, ZakatState> {
  final CalculateZakatUseCase _calculateZakat;
  final GetGoldPricePerGramUseCase _getGoldPricePerGram;

  ZakatBloc(this._calculateZakat, this._getGoldPricePerGram)
    : super(const ZakatState()) {
    on<ZakatAmountChanged>(_onAmountChanged);
    on<ZakatGoldPriceChanged>(_onGoldPriceChanged);
    on<ZakatGoldPriceRequested>(_onGoldPriceRequested);
  }

  void _onAmountChanged(ZakatAmountChanged event, Emitter<ZakatState> emit) {
    _recalculate(emit, state.copyWith(amount: event.amount));
  }

  void _onGoldPriceChanged(
    ZakatGoldPriceChanged event,
    Emitter<ZakatState> emit,
  ) {
    _recalculate(
      emit,
      state.copyWith(
        goldPricePerGram: event.goldPricePerGram,
        clearGoldPriceFetchError: true,
      ),
    );
  }

  Future<void> _onGoldPriceRequested(
    ZakatGoldPriceRequested event,
    Emitter<ZakatState> emit,
  ) async {
    emit(
      state.copyWith(isFetchingGoldPrice: true, clearGoldPriceFetchError: true),
    );

    final result = await _getGoldPricePerGram(
      GetGoldPriceParams(forceRefresh: event.forceRefresh),
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          isFetchingGoldPrice: false,
          hasGoldPriceFetchError: true,
        ),
      ),
      (goldPrice) => _recalculate(
        emit,
        state.copyWith(
          isFetchingGoldPrice: false,
          goldPricePerGram: goldPrice.pricePerGram,
          clearGoldPriceFetchError: true,
        ),
      ),
    );
  }

  void _recalculate(Emitter<ZakatState> emit, ZakatState next) {
    if (next.amount <= 0 || next.goldPricePerGram <= 0) {
      emit(next.copyWith(clearCalculation: true, clearError: true));
      return;
    }

    final result = _calculateZakat(
      CalculateZakatParams(
        amount: next.amount,
        goldPricePerGram: next.goldPricePerGram,
      ),
    );

    result.fold(
      (failure) => emit(
        next.copyWith(
          clearCalculation: true,
          errorMessage: failure.message,
          errorCode: failure.code,
        ),
      ),
      (calculation) =>
          emit(next.copyWith(calculation: calculation, clearError: true)),
    );
  }
}
