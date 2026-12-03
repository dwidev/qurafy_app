import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/qf_reciter_audio_avatar.dart';

void main() {
  testWidgets('QfReciterAudioAvatar merender avatar dan memicu onTap', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: Scaffold(
          body: QfReciterAudioAvatar(
            reciterId: 8,
            isPlaying: true,
            size: 36.0,
            onTap: () {
              tapped = true;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(QfReciterAudioAvatar), findsOneWidget);

    await tester.tap(find.byType(QfReciterAudioAvatar));
    await tester.pump();

    expect(tapped, isTrue);
  });
}
