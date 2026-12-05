import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/chips/qf_pill.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';
import 'package:qurafy_app/features/habit_tracker/presentation/pages/habit_form_page.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  testWidgets('jadwal lama di luar daftar tetap terpilih saat edit', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedTestApp(
        const HabitFormPage(
          initial: Habit(
            id: 'habit-1',
            title: 'Dzikir',
            iconKey: 'heart',
            scheduleLabel: 'Pagi & petang',
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();

    final pills = tester.widgetList<QfPill>(find.byType(QfPill)).toList();
    expect(
      pills.any((p) => p.label == 'Pagi & petang' && p.isSelected),
      isTrue,
    );
    expect(pills.any((p) => p.label == 'Pagi' && p.isSelected), isFalse);
  });

  testWidgets('label bawaan terpilih tanpa memandang huruf besar-kecil', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedTestApp(
        const HabitFormPage(
          initial: Habit(
            id: 'habit-2',
            title: 'Tilawah',
            iconKey: 'bookOpen',
            scheduleLabel: 'setelah subuh',
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();

    final pills = tester.widgetList<QfPill>(find.byType(QfPill)).toList();
    expect(
      pills.where((p) => p.label == 'Setelah Subuh').single.isSelected,
      isTrue,
    );
    expect(
      pills.where((p) => p.label.toLowerCase() == 'setelah subuh'),
      hasLength(1),
    );
  });
}
