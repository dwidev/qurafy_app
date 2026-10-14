import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/usecases/get_entitlements_use_case.dart';
import 'entitlement_state.dart';

@injectable
class EntitlementCubit extends Cubit<EntitlementState> {
  final GetEntitlementsUseCase _getEntitlements;

  EntitlementCubit(this._getEntitlements) : super(const EntitlementInitial());

  Entitlement get current {
    final s = state;
    if (s is EntitlementLoaded) return s.entitlement;
    if (s is EntitlementError) return s.fallback;
    return Entitlement.free;
  }

  Future<void> refresh() async {
    final s = state;
    if (s is EntitlementLoaded) {
      emit(EntitlementLoading());
    } else if (s is! EntitlementInitial) {
      emit(const EntitlementLoading());
    } else {
      emit(const EntitlementLoading());
    }

    final result = await _getEntitlements(const NoParams());
    result.fold(
      (failure) => emit(EntitlementError(failure.message)),
      (entitlement) => emit(EntitlementLoaded(entitlement)),
    );
  }

  void reset() => emit(const EntitlementInitial());
}
