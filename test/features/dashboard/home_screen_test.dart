import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/dashboard/home_screen.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockAuthBloc authBloc;

  setUp(() {
    authBloc = MockAuthBloc();
  });

  Widget buildSubject({int currentIndex = 0, AuthState? authState}) {
    when(() => authBloc.state).thenReturn(
      authState ??
          const Authenticated(
            user: User(
              id: 'u-1',
              firebaseUid: 'fb-1',
              name: 'Fahmi',
              email: 'fahmi@example.com',
            ),
          ),
    );

    return MaterialApp(
      locale: const Locale('id'),

      supportedLocales: AppLocalizations.supportedLocales,

      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: QurafyTheme.light,
      home: BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: HomeScreen(
          currentIndex: currentIndex,
          onTabSelected: (_) {},
          child: const SizedBox(),
        ),
      ),
    );
  }

  testWidgets(
    'navbar menampilkan avatar dengan inisial nama dan bukan icon settings',
    (tester) async {
      await tester.pumpWidget(buildSubject());

      // Icon settings tidak lagi muncul di navbar
      expect(find.byIcon(LucideIcons.settings), findsNothing);

      // Inisial nama "F" muncul sebagai avatar
      expect(find.text('F'), findsOneWidget);
    },
  );

  testWidgets(
    'navbar menampilkan fallback U jika nama kosong/unauthenticated',
    (tester) async {
      await tester.pumpWidget(buildSubject(authState: const Unauthenticated()));

      expect(find.byIcon(LucideIcons.settings), findsNothing);
      expect(find.text('U'), findsOneWidget);
    },
  );
}
