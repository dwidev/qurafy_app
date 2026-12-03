import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_native_confirm_dialog.dart';

void main() {
  testWidgets('shows dialog and returns true when confirmed', (tester) async {
    bool? dialogResult;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                dialogResult = await QfNativeConfirmDialog.show(
                  context: context,
                  title: 'Batalkan Target?',
                  message: 'Rencana khatam akan dibatalkan.',
                  confirmLabel: 'Ya, Batalkan',
                  cancelLabel: 'Kembali',
                  isDestructive: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Batalkan Target?'), findsOneWidget);
    expect(find.text('Rencana khatam akan dibatalkan.'), findsOneWidget);

    await tester.tap(find.text('Ya, Batalkan'));
    await tester.pumpAndSettle();

    expect(dialogResult, isTrue);
  });
}
