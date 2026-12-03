import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/qf_mushaf_header.dart';
import 'package:qurafy_app/core/widgets/reader/qf_reciter_audio_avatar.dart';

Widget _buildMushafHeader({
  required bool isAudioPlaying,
  int? reciterId,
  VoidCallback? onAudioTap,
  VoidCallback? onTajweedInfoPressed,
}) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(
      body: QfMushafHeader(
        surahName: 'Al-Fatihah',
        surahNameArabic: 'الفاتحة',
        pageNumber: 1,
        juzNumber: 1,
        onBackPressed: () {},
        isAudioPlaying: isAudioPlaying,
        reciterId: reciterId,
        onAudioTap: onAudioTap,
        onTajweedInfoPressed: onTajweedInfoPressed,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'QfMushafHeader menampilkan avatar beranimasi halus saat audio diputar dan menyembunyikan info tajwid',
    (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        _buildMushafHeader(
          isAudioPlaying: false,
          reciterId: 8,
          onTajweedInfoPressed: () {},
        ),
      );
      await tester.pump();

      expect(find.byIcon(LucideIcons.info), findsOneWidget);
      expect(find.byType(QfReciterAudioAvatar), findsNothing);

      // Putar audio -> info tajwid bertransisi halus ke audio avatar
      await tester.pumpWidget(
        _buildMushafHeader(
          isAudioPlaying: true,
          reciterId: 8,
          onAudioTap: () => tapped = true,
          onTajweedInfoPressed: () {},
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byIcon(LucideIcons.info), findsNothing);
      expect(find.byType(QfReciterAudioAvatar), findsOneWidget);

      await tester.tap(find.byType(QfReciterAudioAvatar));
      await tester.pump();

      expect(tapped, isTrue);
    },
  );
}
