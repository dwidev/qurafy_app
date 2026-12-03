import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_cubit.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_state.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reciter_picker_bottom_sheet.dart';

class MockQuranAudioPlayerService extends Mock
    implements QuranAudioPlayerService {}

class MockRecitersCubit extends MockCubit<RecitersState>
    implements RecitersCubit {}

Widget _wrapWithBloc({required Widget child, required RecitersCubit cubit}) =>
    MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,

      theme: QurafyTheme.light,
      home: Scaffold(
        body: BlocProvider<RecitersCubit>.value(value: cubit, child: child),
      ),
    );

void main() {
  late MockQuranAudioPlayerService mockAudioService;
  late MockRecitersCubit mockRecitersCubit;
  late StreamController<PlayerState> playerStateController;

  final sampleReciters = [
    const Reciter(
      id: 7,
      reciterName: 'Mishari Rashid al-`Afasy',
      style: 'Murattal',
      sampleAudioUrl: 'https://example.com/7.mp3',
    ),
    const Reciter(
      id: 3,
      reciterName: 'Abdur-Rahman as-Sudais',
      style: 'Murattal',
      sampleAudioUrl: 'https://example.com/3.mp3',
    ),
    const Reciter(
      id: 6,
      reciterName: 'Mahmoud Khalil Al-Husary',
      style: 'Murattal',
      sampleAudioUrl: 'https://example.com/6.mp3',
    ),
  ];

  setUp(() {
    mockAudioService = MockQuranAudioPlayerService();
    mockRecitersCubit = MockRecitersCubit();
    playerStateController = StreamController<PlayerState>.broadcast();

    if (getIt.isRegistered<QuranAudioPlayerService>()) {
      getIt.unregister<QuranAudioPlayerService>();
    }
    getIt.registerSingleton<QuranAudioPlayerService>(mockAudioService);
    when(() => mockAudioService.stop()).thenAnswer((_) async {});
    when(() => mockAudioService.playerStateStream)
        .thenAnswer((_) => playerStateController.stream);
  });

  tearDown(() {
    playerStateController.close();
    if (getIt.isRegistered<QuranAudioPlayerService>()) {
      getIt.unregister<QuranAudioPlayerService>();
    }
  });

  group('ReciterPickerBottomSheet — Grid 3x3 Redesign', () {
    testWidgets('menampilkan judul, subtitle, dan grid qari dengan benar', (
      tester,
    ) async {
      when(() => mockRecitersCubit.state)
          .thenReturn(RecitersLoaded(sampleReciters));

      await tester.pumpWidget(
        _wrapWithBloc(
          cubit: mockRecitersCubit,
          child: ReciterPickerBottomSheet(
            selectedReciterId: 7,
            onReciterSelected: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pilih Qari Murottal'), findsOneWidget);
      expect(
        find.text('Dengarkan cuplikan dan pilih qari favoritmu.'),
        findsOneWidget,
      );
      expect(find.text('Mishari Rashid al-`Afasy'), findsOneWidget);
      expect(find.text('Abdur-Rahman as-Sudais'), findsOneWidget);
      expect(find.text('Mahmoud Khalil Al-Husary'), findsOneWidget);
      expect(find.byType(GridView), findsOneWidget);
    });

    testWidgets('mengetuk kartu qari memicu onReciterSelected', (tester) async {
      when(() => mockRecitersCubit.state)
          .thenReturn(RecitersLoaded(sampleReciters));

      Reciter? selected;
      await tester.pumpWidget(
        _wrapWithBloc(
          cubit: mockRecitersCubit,
          child: ReciterPickerBottomSheet(
            selectedReciterId: 7,
            onReciterSelected: (r) => selected = r,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Abdur-Rahman as-Sudais'));
      await tester.pump();

      expect(selected?.id, 3);
      expect(selected?.displayName, 'Abdur-Rahman as-Sudais');
    });

    testWidgets(
      'mengetuk tombol play cuplikan mengaktifkan audio dan animasi berulang kali',
      (tester) async {
        when(() => mockRecitersCubit.state)
            .thenReturn(RecitersLoaded(sampleReciters));
        when(() => mockAudioService.playSample(any())).thenAnswer((_) async {});

        await tester.pumpWidget(
          _wrapWithBloc(
            cubit: mockRecitersCubit,
            child: ReciterPickerBottomSheet(
              selectedReciterId: 7,
              onReciterSelected: (_) {},
            ),
          ),
        );
        await tester.pump();

        expect(find.byIcon(LucideIcons.pause), findsNothing);

        final playButtons = find.byIcon(LucideIcons.play);
        expect(playButtons, findsWidgets);

        await tester.tap(playButtons.first);
        await tester.pump();

        expect(find.byIcon(LucideIcons.pause), findsOneWidget);
        verify(() => mockAudioService.playSample('https://example.com/7.mp3'))
            .called(1);

        final pauseButtons = find.byIcon(LucideIcons.pause);
        expect(pauseButtons, findsOneWidget);
        await tester.tap(pauseButtons.first);
        await tester.pump();

        expect(find.byIcon(LucideIcons.pause), findsNothing);
        verify(() => mockAudioService.stop()).called(1);

        await tester.tap(find.byIcon(LucideIcons.play).first);
        await tester.pump();

        expect(find.byIcon(LucideIcons.pause), findsOneWidget);
        verify(() => mockAudioService.playSample('https://example.com/7.mp3'))
            .called(1);
      },
    );

    testWidgets(
      'otomatis kembali menjadi border ketika pemutaran audio selesai',
      (tester) async {
        when(() => mockRecitersCubit.state)
            .thenReturn(RecitersLoaded(sampleReciters));
        when(() => mockAudioService.playSample(any())).thenAnswer((_) async {});

        await tester.pumpWidget(
          _wrapWithBloc(
            cubit: mockRecitersCubit,
            child: ReciterPickerBottomSheet(
              selectedReciterId: 7,
              onReciterSelected: (_) {},
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(LucideIcons.play).first);
        await tester.pump();
        expect(find.byIcon(LucideIcons.pause), findsOneWidget);

        playerStateController.add(PlayerState(true, ProcessingState.ready));
        await tester.pump();

        playerStateController.add(
          PlayerState(false, ProcessingState.completed),
        );
        await tester.pump();

        expect(find.byIcon(LucideIcons.pause), findsNothing);
        expect(find.byIcon(LucideIcons.play), findsWidgets);
      },
    );
  });
}
