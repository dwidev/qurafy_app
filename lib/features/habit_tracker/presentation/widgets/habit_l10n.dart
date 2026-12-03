import 'package:flutter/widgets.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/habit.dart';

/// Resolves localized display label for [HabitCategory] without coupling domain
/// entities to Flutter localization classes.
String localizedHabitCategoryLabel(
  BuildContext context,
  HabitCategory category,
) {
  final l10n = context.l10n;
  return switch (category) {
    HabitCategory.prayer => l10n.habitCatPrayer,
    HabitCategory.worship => l10n.habitCatWorship,
    HabitCategory.quran => l10n.habitCatQuran,
    HabitCategory.selfCare => l10n.habitCatSelfCare,
    HabitCategory.learning => l10n.habitCatLearning,
    HabitCategory.other => l10n.habitCatOther,
    HabitCategory.exercise => l10n.habitCatExercise,
    HabitCategory.health => l10n.habitCatHealth,
    HabitCategory.sleep => l10n.habitCatSleep,
    HabitCategory.family => l10n.habitCatFamily,
    HabitCategory.work => l10n.habitCatWork,
    HabitCategory.social => l10n.habitCatSocial,
    HabitCategory.morning => l10n.habitCatMorning,
    HabitCategory.night => l10n.habitCatNight,
    HabitCategory.food => l10n.habitCatFood,
    HabitCategory.finance => l10n.habitCatFinance,
    HabitCategory.hobby => l10n.habitCatHobby,
    HabitCategory.household => l10n.habitCatHousehold,
    HabitCategory.creativity => l10n.habitCatCreativity,
    HabitCategory.writing => l10n.habitCatWriting,
    HabitCategory.hygiene => l10n.habitCatHygiene,
    HabitCategory.reflection => l10n.habitCatReflection,
    HabitCategory.productivity => l10n.habitCatProductivity,
    HabitCategory.cooking => l10n.habitCatCooking,
    HabitCategory.language => l10n.habitCatLanguage,
  };
}

/// Resolves known Indonesian schedule labels stored in templates or records.
String localizedHabitScheduleLabel(BuildContext context, String raw) {
  final l10n = context.l10n;
  return switch (raw.trim().toLowerCase()) {
    'setelah subuh' => l10n.habitSchedAfterFajr,
    'pagi' => l10n.habitSchedMorning,
    'siang' => l10n.habitSchedNoon,
    'sore' => l10n.habitSchedAfternoon,
    'setelah maghrib' => l10n.habitSchedAfterMaghrib,
    'malam' => l10n.habitSchedNight,
    'pagi & petang' => l10n.habitTplDzikirSched,
    'sepertiga malam' => l10n.habitTplTahajudSched,
    'kapan saja' => l10n.habitTplAnytime,
    'sepanjang hari' => l10n.habitTplWaterSched,
    _ => raw,
  };
}

/// Resolves localized title for built-in [HabitTemplate] entries.
String localizedHabitTemplateTitle(BuildContext context, String rawTitle) {
  final l10n = context.l10n;
  return switch (rawTitle) {
    'Tilawah Al-Qur\'an' => l10n.habitTplQuranTitle,
    'Dzikir pagi & petang' => l10n.habitTplDzikirTitle,
    'Sholat Dhuha' => l10n.habitTplDhuhaTitle,
    'Sholat Tahajud' => l10n.habitTplTahajudTitle,
    'Sedekah harian' => l10n.habitTplSedekahTitle,
    'Olahraga 30 menit' => l10n.habitTplExerciseTitle,
    'Minum air putih' => l10n.habitTplWaterTitle,
    'Tidur sebelum jam 10' => l10n.habitTplSleepTitle,
    'Membaca buku' => l10n.habitTplReadBookTitle,
    _ => rawTitle,
  };
}
