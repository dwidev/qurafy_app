import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:qurafy_app/features/zikir/domain/entities/tasflow.dart';
import 'package:qurafy_app/features/zikir/presentation/cubit/zikir_counter_cubit.dart';
import 'package:qurafy_app/features/zikir/presentation/pages/zikir_counter_page.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final store = QurafyPreferenceStore(await SharedPreferences.getInstance());
    if (!getIt.isRegistered<ZikirCounterCubit>()) {
      getIt.registerFactory<ZikirCounterCubit>(() => ZikirCounterCubit(store));
    }
  });

  testWidgets('Tasflow memindahkan bacaan dan butir tasbih terus maju', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: const ZikirCounterPage(),
      ),
    );
    await tester.pump();

    final context = tester.element(find.byType(Scaffold));
    final cubit = BlocProvider.of<ZikirCounterCubit>(context);
    cubit.applyFlow(const [
      TasflowStep(readingIndex: 0, target: 2),
      TasflowStep(readingIndex: 1, target: 2),
    ]);
    await tester.pump();

    expect(find.text('Subhanallah'), findsOneWidget);

    final tapSpot = Offset(
      tester.getSize(find.byType(Scaffold)).width - 40,
      420,
    );
    await tester.tapAt(tapSpot);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(tapSpot);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Alhamdulillah'), findsOneWidget);
    expect(cubit.state.tasflow.stepIndex, 1);
    expect(cubit.state.beadStep, 2);
  });
}
