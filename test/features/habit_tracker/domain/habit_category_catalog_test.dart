import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/domain/habit_category_catalog.dart';

void main() {
  test(
    'katalog kategori punya 10+ pilihan dan semua dipetakan ke kategori server',
    () {
      expect(habitCategoryCatalog.length, greaterThan(10));

      final categories = <HabitCategory>{};
      for (final option in habitCategoryCatalog) {
        expect(option.label, isNotEmpty);
        expect(option.iconKey, isNotEmpty);
        expect(
          categories.add(option.category),
          isTrue,
          reason: 'kategori duplikat: ${option.category}',
        );
        expect(
          option.category,
          isNot(HabitCategory.prayer),
          reason: 'server menolak category prayer (§12.2)',
        );
      }
    },
  );
}
