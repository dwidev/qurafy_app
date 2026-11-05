import '../../domain/entities/habit.dart';

/// Label tampilan untuk [HabitCategory] (kosmetik, jadi tinggal di presentation).
///
/// Sentence-case, singkat, tanpa istilah Inggris yang tidak perlu.
extension HabitCategoryLabel on HabitCategory {
  String get label => switch (this) {
    HabitCategory.prayer => 'Sholat',
    HabitCategory.ibadah => 'Ibadah',
    HabitCategory.quran => 'Qur\'an',
    HabitCategory.selfCare => 'Kesehatan',
    HabitCategory.learning => 'Belajar',
    HabitCategory.other => 'Lainnya',
  };
}
