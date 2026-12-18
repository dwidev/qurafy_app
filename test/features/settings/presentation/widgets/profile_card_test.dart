import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/settings_widgets.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('id'),

  supportedLocales: AppLocalizations.supportedLocales,

  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: QurafyTheme.light,
  home: Scaffold(body: child),
);

void main() {
  group('ProfileCard — inisial', () {
    testWidgets('tanpa foto → huruf pertama nama', (tester) async {
      await tester.pumpWidget(
        _wrap(const ProfileCard(name: 'Fahmi', email: 'fahmi@example.com')),
      );

      expect(find.text('F'), findsOneWidget);
      expect(find.text('Fahmi'), findsOneWidget);
      expect(find.text('fahmi@example.com'), findsOneWidget);
    });

    testWidgets('nama kosong → "U"', (tester) async {
      await tester.pumpWidget(
        _wrap(const ProfileCard(name: '', email: 'a@b.c')),
      );

      expect(find.text('U'), findsOneWidget);
    });

    testWidgets('foto null / kosong / spasi → inisial', (tester) async {
      for (final photo in [null, '', '   ']) {
        await tester.pumpWidget(
          _wrap(ProfileCard(name: 'Fahmi', email: 'f@e.c', photo: photo)),
        );

        expect(find.text('F'), findsOneWidget, reason: 'photo="$photo"');
        expect(find.byType(Image, skipOffstage: false), findsNothing);
      }
    });
  });

  group('ProfileCard — foto', () {
    testWidgets('foto gagal dimuat → jatuh ke inisial', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const ProfileCard(
            name: 'Fahmi',
            email: 'f@e.c',
            photo: 'https://invalid.example/gagal.png',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('F'), findsOneWidget);
    });

    // Inti keluhan sebelumnya: foto harus memenuhi kotak, bukan berhenti di
    // tengah dan menyisakan celah gelap di tepinya.
    testWidgets('kotak avatar TIDAK dilonggarkan saat ada foto', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const ProfileCard(
            name: 'Fahmi',
            email: 'f@e.c',
            photo: 'https://lh3.googleusercontent.com/a/abc',
          ),
        ),
      );

      // Terlepas dari foto berhasil dimuat atau tidak, kontainer 48x48 yang
      // mengapitnya tidak boleh memakai `alignment` (yang melonggarkan anak).
      final boxes = tester
          .widgetList<Container>(find.byType(Container))
          .where((c) => c.constraints?.maxWidth == 48.0);
      expect(boxes, isNotEmpty);
      expect(boxes.first.alignment, isNull);
    });

    testWidgets('foto diregangkan penuh lewat SizedBox.expand', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const ProfileCard(
            name: 'Fahmi',
            email: 'f@e.c',
            photo: 'https://lh3.googleusercontent.com/a/abc',
          ),
        ),
      );

      // I/O jaringan tak ada di test, jadi `Image` bisa sudah tergantikan
      // fallback. Yang deterministik: sumber foto dibungkus `SizedBox.expand`
      // supaya meregang penuh — bukan `Image` berukuran intrinsik.
      expect(
        find.descendant(
          of: find.byType(ClipRRect),
          matching: find.byType(SizedBox),
        ),
        findsWidgets,
      );
    });

    testWidgets('sudut dibulatkan (clip 12), bukan kotak tajam', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const ProfileCard(
            name: 'Fahmi',
            email: 'f@e.c',
            photo: 'https://lh3.googleusercontent.com/a/abc',
          ),
        ),
      );

      final clip = tester.widget<ClipRRect>(find.byType(ClipRRect).first);
      expect(clip.borderRadius, BorderRadius.circular(12));
    });
  });

  group('ProfileCard — badge Pro sovereign', () {
    testWidgets(
      'pengguna Pro menampilkan QfProMedalBadge 16px yang mendelegasikan ke TrophyBadge sovereign',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const ProfileCard(
              name: 'Fahmi',
              email: 'fahmi@example.com',
              isPro: true,
            ),
          ),
        );
        await tester.pump();

        final medalFinder = find.byType(QfProMedalBadge);
        expect(medalFinder, findsOneWidget);
        final trophyFinder = find.descendant(
          of: medalFinder,
          matching: find.byType(TrophyBadge),
        );
        expect(trophyFinder, findsOneWidget);

        final trophy = tester.widget<TrophyBadge>(trophyFinder);
        expect(trophy.shape, TrophyShape.sovereign);
        expect(trophy.tier, TrophyTier.legendary);
        expect(trophy.achieved, isTrue);
        expect(trophy.icon, LucideIcons.crown);
        expect(trophy.size, 16.0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('pengguna non-Pro tidak menampilkan QfProMedalBadge', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const ProfileCard(
            name: 'Fahmi',
            email: 'fahmi@example.com',
            isPro: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(QfProMedalBadge), findsNothing);
    });
  });
}
