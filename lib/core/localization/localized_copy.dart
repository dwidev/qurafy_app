import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';

/// Memuat ARB untuk [langCode] (`id`/`en`).
///
/// Satu-satunya jalan bagi kode non-widget (service, presenter, scheduler)
/// untuk mendapat salinan terlokalisasi: bahasa selalu datang dari pemanggil,
/// tidak dibaca dari preferensi maupun GetIt di dalam scheduler.
Future<AppLocalizations> localizationsFor(String langCode) =>
    AppLocalizations.delegate.load(Locale(langCode));
