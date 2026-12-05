import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/localization/localized_copy.dart';
import '../../../../core/network/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../l10n/generated/app_localizations.dart';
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
  Future<void> load(String language) async {
    emit(const SubscriptionPlansLoading());

    final result = await _getPlans(const NoParams());
    final l10n = await localizationsFor(language);
    result.fold(
      (failure) => emit(SubscriptionPlansError(_failureMessage(l10n, failure))),
      (plans) => emit(SubscriptionPlansLoaded(plans)),
    );
  }

  String _failureMessage(AppLocalizations l10n, Failure failure) {
    if (failure.message.isNotEmpty) return failure.message;
    return switch (failure.code) {
      'NETWORK_ERROR' => l10n.errorNetwork,
      'CACHE_ERROR' => l10n.errorCache,
      'UNAUTHORIZED' => l10n.errorSessionExpired,
      _ => l10n.errorGeneric,
    };
  }
}
