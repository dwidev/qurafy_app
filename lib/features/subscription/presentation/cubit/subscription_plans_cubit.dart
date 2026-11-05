import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/get_subscription_plans_use_case.dart';
import 'subscription_plans_state.dart';

@injectable
class SubscriptionPlansCubit extends Cubit<SubscriptionPlansState> {
  final GetSubscriptionPlansUseCase _getPlans;

  SubscriptionPlansCubit(this._getPlans)
    : super(const SubscriptionPlansInitial());

  /// Memuat katalog. Dipanggil sekali saat layar dibuka, lalu diulang lewat
  /// tombol coba lagi bila gagal.
  ///
  /// Kegagalan **tidak** jatuh ke katalog hardcode lama: katalog diam-diam
  /// basi lebih berbahaya daripada error yang terlihat, dan server adalah
  /// sumber kebenaran untuk nama, fitur, serta SKU.
  Future<void> load() async {
    emit(const SubscriptionPlansLoading());

    final result = await _getPlans(const NoParams());
    result.fold(
      (failure) => emit(SubscriptionPlansError(failure.message)),
      (plans) => emit(SubscriptionPlansLoaded(plans)),
    );
  }
}
