import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/entitlement_listener.dart';

import '../../../../helpers/test_locale_cubit.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockEntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

void main() {
  group('shouldReactToAuthChange', () {
    const authenticated = Authenticated(user: _unauthPlaceholder);

    test('bereaksi saat pengguna masuk', () {
      expect(shouldReactToAuthChange(const AuthInitial(), authenticated), true);
      expect(
        shouldReactToAuthChange(const Unauthenticated(), authenticated),
        true,
      );
    });

    test('bereaksi saat pengguna keluar walau melewati AuthLoading', () {
      // Inilah bug yang dilaporkan: logout sungguhan berjalan
      // Authenticated → AuthLoading → Unauthenticated. Memeriksa pasangan
      // (prev, curr) melewatkannya karena saat curr menjadi Unauthenticated,
      // prev sudah AuthLoading — bukan Authenticated lagi.
      expect(
        shouldReactToAuthChange(authenticated, const AuthLoading()),
        false,
        reason: 'AuthLoading belum tentu logout, jangan hapus state di sini',
      );
      expect(
        shouldReactToAuthChange(const AuthLoading(), const Unauthenticated()),
        true,
        reason: 'inilah langkah logout yang dulu terlewat',
      );
    });

    test('tidak bereaksi pada transisi yang tidak mengubah sesi', () {
      expect(
        shouldReactToAuthChange(const AuthInitial(), const AuthLoading()),
        false,
      );
      expect(
        shouldReactToAuthChange(
          const AuthFailureState(message: 'gagal'),
          const AuthInitial(),
        ),
        false,
      );
      expect(
        shouldReactToAuthChange(
          authenticated,
          const AuthFailureState(message: 'gagal'),
        ),
        false,
      );
    });
  });

  group('debounce clear', () {
    late _MockAuthBloc authBloc;
    late _MockEntitlementCubit entitlementCubit;

    setUp(() {
      authBloc = _MockAuthBloc();
      entitlementCubit = _MockEntitlementCubit();
      when(() => authBloc.state).thenReturn(const Unauthenticated());
      when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => entitlementCubit.state).thenReturn(const EntitlementInitial());
      when(() => entitlementCubit.stream)
          .thenAnswer((_) => const Stream.empty());
      when(() => entitlementCubit.start(language: any(named: 'language')))
          .thenAnswer((_) async {});
      when(
        () => entitlementCubit.refreshIfStale(language: any(named: 'language')),
      ).thenAnswer((_) async {});
      when(() => entitlementCubit.clear()).thenAnswer((_) async {});
    });

    Widget build() => MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
        BlocProvider<LocaleCubit>.value(value: buildTestLocaleCubit()),
      ],
      child: const MaterialApp(home: EntitlementListener(child: SizedBox())),
    );

    testWidgets('Unauthenticated transien tidak langsung clear', (
      tester,
    ) async {
      whenListen(
        authBloc,
        Stream.fromIterable(const [
          Unauthenticated(),
          Authenticated(user: _unauthPlaceholder),
        ]),
        initialState: const Authenticated(user: _unauthPlaceholder),
      );
      await tester.pumpWidget(build());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verifyNever(() => entitlementCubit.clear());
    });
  });
}

/// `Authenticated` butuh `User` non-null; nilai ini hanya dipakai sebagai
/// pembanding tipe, tidak pernah dibaca isinya.
const _unauthPlaceholder = User(
  id: 'placeholder',
  firebaseUid: 'placeholder',
  name: 'placeholder',
  email: 'placeholder@contoh.com',
);
