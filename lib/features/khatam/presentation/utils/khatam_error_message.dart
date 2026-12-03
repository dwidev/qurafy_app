import '../../../../core/network/error/failures.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Menerjemahkan kegagalan Khatam ke kalimat sesuai bahasa aktif.
///
/// Kegagalan yang datang dari API sudah membawa pesan terlokalisasi, jadi
/// pesannya dipertahankan. Kegagalan klien dipetakan lewat [Failure.code];
/// kode yang tidak dikenal jatuh ke pesan aslinya, lalu ke [errorGeneric].
String localizeKhatamFailure(AppLocalizations l10n, Failure failure) {
  if (failure is ServerFailure && failure.statusCode != null) {
    return failure.message;
  }

  return switch (failure.code) {
    'KHATAM_NAME_REQUIRED' => l10n.khatamCreateNameRequired,
    'KHATAM_DATE_REQUIRED' => l10n.khatamErrorDateRequired,
    'KHATAM_PLAN_NOT_FOUND' => l10n.khatamErrorPlanNotFound,
    'KHATAM_PAUSE_END_DATE_PAST' => l10n.khatamErrorPauseEndDatePast,
    'KHATAM_PAUSE_REASON_REQUIRED' => l10n.khatamErrorPauseReasonRequired,
    'KHATAM_PAUSE_NOTE_TOO_LONG' => l10n.khatamErrorPauseNoteTooLong,
    'KHATAM_TARGET_DATE_REQUIRED' => l10n.khatamErrorTargetDateRequired,
    'KHATAM_PAGE_OUT_OF_RANGE' => l10n.khatamErrorPageOutOfRange,
    'KHATAM_SESSION_TOO_SHORT' => l10n.khatamSaveMinOneMinute,
    'KHATAM_COMPLETE_SESSION_TOO_SHORT' => l10n.khatamCompleteMinOneMinute,
    'NETWORK_ERROR' => l10n.errorNetwork,
    'UNAUTHORIZED' => l10n.errorSessionExpired,
    'CACHE_ERROR' || 'UNEXPECTED_ERROR' => l10n.errorGeneric,
    _ =>
      failure.message.trim().isNotEmpty ? failure.message : l10n.errorGeneric,
  };
}
