import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/qf_reciter_audio_avatar.dart';
import 'package:qurafy_app/features/quran/presentation/pages/quran_reader_header_delegate.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _buildHeader({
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
      body: CustomScrollView(
        slivers: [
          SliverPersistentHeader(
            delegate: QuranReaderHeaderDelegate(
              surahName: 'Al-Fatihah',
              statusBarHeight: 0,
              onBackPressed: () {},
              onTajweedInfoPressed: onTajweedInfoPressed,
              isAudioPlaying: isAudioPlaying,
              reciterId: reciterId,
              onAudioTap: onAudioTap,
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets(
    'saat audio tidak diputar, tampilkan icon info tajwid jika onTajweedInfoPressed tersedia',
    (tester) async {
      await tester.pumpWidget(
        _buildHeader(
          isAudioPlaying: false,
          reciterId: 8,
          onTajweedInfoPressed: () {},
        ),
      );
      await tester.pump();

      expect(find.byIcon(LucideIcons.info), findsOneWidget);
      expect(find.byType(QfReciterAudioAvatar), findsNothing);
    },
  );

  testWidgets(
    'saat audio diputar, icon info tajwid hilang dan digantikan QfReciterAudioAvatar',
    (tester) async {
      var audioTapped = false;

      await tester.pumpWidget(
        _buildHeader(
          isAudioPlaying: true,
          reciterId: 8,
          onAudioTap: () {
            audioTapped = true;
          },
          onTajweedInfoPressed: () {},
        ),
      );
      await tester.pump();

      expect(find.byIcon(LucideIcons.info), findsNothing);
      expect(find.byType(QfReciterAudioAvatar), findsOneWidget);

      await tester.tap(find.byType(QfReciterAudioAvatar));
      await tester.pump();

      expect(audioTapped, isTrue);
    },
  );
}
