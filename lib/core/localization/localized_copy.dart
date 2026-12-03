import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';
import '../di/injection.dart';
import 'locale_cubit.dart';

/// Salinan terlokalisasi untuk kode non-widget (service, presenter, scheduler).
///
/// Widget memakai `context.l10n`; kode yang berjalan tanpa `BuildContext`
/// membaca bahasa aktif dari [LocaleCubit] lalu memuat ARB yang sesuai.
Future<AppLocalizations> localizedCopy() {
  final language = getIt<LocaleCubit>().state;
  return AppLocalizations.delegate.load(Locale(language.code));
}
