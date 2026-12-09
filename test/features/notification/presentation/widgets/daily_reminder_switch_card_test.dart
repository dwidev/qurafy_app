import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/notification/presentation/widgets/daily_reminder_switch_card.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('switch pengingat harian tetap mengubah preferensi', (
    tester,
  ) async {
    bool? changed;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(
          body: DailyReminderSwitchCard(
            isActive: false,
            onChanged: (value) => changed = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(changed, isTrue);
    expect(find.textContaining('belum diizinkan'), findsNothing);
  });
}
