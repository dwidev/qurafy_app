import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';
import '../di/injection.dart';
import 'locale_cubit.dart';

/// Memuat ARB untuk [langCode] (`id`/`en`).
///
/// Dipakai lapisan presentasi (BLoC/Cubit) yang menerima bahasa dari pemanggil,
/// sehingga tidak membaca sumber bahasa sendiri.
Future<AppLocalizations> localizationsFor(String langCode) =>
    AppLocalizations.delegate.load(Locale(langCode));

/// Salinan terlokalisasi untuk kode non-widget (service, presenter, scheduler).
///
/// Widget memakai `context.l10n`; kode yang berjalan tanpa `BuildContext`
/// membaca bahasa aktif dari [LocaleCubit] lalu memuat ARB yang sesuai.
Future<AppLocalizations> localizedCopy() =>
    localizationsFor(getIt<LocaleCubit>().state.code);
