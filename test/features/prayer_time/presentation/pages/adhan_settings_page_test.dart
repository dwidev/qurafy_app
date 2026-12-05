import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/adhan_settings.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_state.dart';
import 'package:qurafy_app/features/prayer_time/presentation/pages/adhan_settings_page.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../../helpers/test_locale_cubit.dart';

class MockAdhanBloc extends Mock implements AdhanBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(const AdhanNoticeDismissed());
  });

  Widget wrap(AdhanBloc bloc, {bool dark = false}) {
    return MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: dark ? QurafyTheme.dark : QurafyTheme.light,
      home: BlocProvider<LocaleCubit>.value(
        value: buildTestLocaleCubit(),
        child: BlocProvider<AdhanBloc>.value(
          value: bloc,
          child: const AdhanSettingsPage(),
        ),
      ),
    );
  }

  AdhanBloc stubBloc(AdhanState state) {
    final bloc = MockAdhanBloc();
    when(() => bloc.state).thenReturn(state);
    when(() => bloc.stream).thenAnswer((_) => const Stream.empty());
    return bloc;
  }

  Future<void> pumpPage(
    WidgetTester tester,
    AdhanBloc bloc, {
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap(bloc, dark: dark));
    await tester.pump();
  }

  testWidgets('mode aktif menampilkan status, tab mode, dan lima waktu', (
    tester,
  ) async {
    await pumpPage(
      tester,
      stubBloc(
        const AdhanState(
          isLoading: false,
          settings: AdhanSettings(enabled: true),
        ),
      ),
    );

    expect(find.text('Suara waktu sholat'), findsOneWidget);
    expect(find.text('Adzan · 5 waktu'), findsOneWidget);
    expect(find.text('Cara berbunyi'), findsOneWidget);
    expect(find.text('Hening'), findsOneWidget);
    expect(find.text('Subuh'), findsOneWidget);
    expect(find.text('Isya'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sakelar induk mati menyembunyikan pilihan mode', (tester) async {
    await pumpPage(
      tester,
      stubBloc(
        const AdhanState(
          isLoading: false,
          settings: AdhanSettings(enabled: false),
        ),
      ),
    );

    expect(find.text('Mati'), findsOneWidget);
    expect(find.text('Cara berbunyi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mengubah sakelar induk mengirim AdhanSettingsChanged', (
    tester,
  ) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true),
      ),
    );
    await pumpPage(tester, bloc);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    final event =
        verify(() => bloc.add(captureAny(that: isA<AdhanSettingsChanged>())))
                .captured
                .single
            as AdhanSettingsChanged;
    expect(event.language, 'id');
  });

  testWidgets('tema gelap tetap terbaca tanpa overflow', (tester) async {
    await pumpPage(
      tester,
      stubBloc(
        const AdhanState(
          isLoading: false,
          settings: AdhanSettings(enabled: true),
        ),
      ),
      dark: true,
    );

    expect(find.text('Suara waktu sholat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catatan tampil dan bisa ditutup', (tester) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true),
        notice: 'Berkas suara adzan belum tersedia.',
      ),
    );
    await pumpPage(tester, bloc);

    expect(find.text('Berkas suara adzan belum tersedia.'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pump();

    verify(() => bloc.add(any(that: isA<AdhanNoticeDismissed>()))).called(1);
  });
}
