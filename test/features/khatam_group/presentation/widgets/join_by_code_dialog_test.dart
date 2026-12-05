import '../../../../support/localized_test_app.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/create_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_my_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/join_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/leave_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/my_group/my_group_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/join_by_code_dialog.dart';

import '../bloc/fakes/fake_khatam_group_repository.dart';

/// Daftarkan `MyGroupBloc` ke GetIt agar `JoinByCodeDialog.show` bisa
/// membangunnya dari [repo].
void _registerMyGroupBloc(FakeKhatamGroupRepository repo) {
  final sl = GetIt.I;
  sl.registerFactory<MyGroupBloc>(
    () => MyGroupBloc(
      GetMyGroupUseCase(repo),
      CreateGroupUseCase(repo),
      JoinGroupUseCase(repo),
      LeaveGroupUseCase(repo),
    ),
  );
}

/// Pasang dialog sebagai home, lalu picu `.show` lewat sebuah tombol.
Future<void> _openDialog(WidgetTester tester) async {
  await tester.pumpWidget(
    localizedTestApp(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => JoinByCodeDialog.show(context),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
      theme: QurafyTheme.light,
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

void main() {
  final sl = GetIt.I;

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('tampil bergaya OTP: 6 kotak kode, tanpa field kode panjang', (
    tester,
  ) async {
    _registerMyGroupBloc(FakeKhatamGroupRepository());
    await _openDialog(tester);

    expect(find.text('Gabung dengan kode'), findsOneWidget);
    // Enam kotak OTP — diwakili 6 `AnimatedContainer` ber-border di deretan.
    expect(find.byType(AnimatedContainer), findsNWidgets(6));
  });

  testWidgets('tanpa pilihan jeda/tetap jalan', (tester) async {
    _registerMyGroupBloc(FakeKhatamGroupRepository());
    await _openDialog(tester);

    expect(find.text('Rencana pribadimu'), findsNothing);
    expect(find.text('Tetap jalan'), findsNothing);
    expect(find.text('Jeda'), findsNothing);
  });

  testWidgets('tanpa tombol; tak ada upaya gabung sebelum 6 karakter', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    _registerMyGroupBloc(repo);
    await _openDialog(tester);

    // Tak ada tombol "Gabung grup" sama sekali di dalam dialog.
    expect(find.text('Gabung grup'), findsNothing);
    expect(find.text('Menghubungkan…'), findsNothing);

    // 5 karakter → belum gabung.
    await tester.enterText(find.byType(TextField), 'A2B3C');
    await tester.pump();
    expect(repo.lastJoinParams, isNull);
  });

  testWidgets('6 karakter → otomatis gabung dengan personalPlanAction keep', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    _registerMyGroupBloc(repo);
    await _openDialog(tester);

    await tester.enterText(find.byType(TextField), 'a2b3c4');
    await tester.pumpAndSettle();

    expect(repo.lastJoinParams, isNotNull);
    expect(
      repo.lastJoinParams!.code,
      'A2B3C4',
      reason: 'dinormalkan ke huruf besar',
    );
    expect(repo.lastJoinParams!.personalPlanAction, 'keep');
  });

  testWidgets('menampilkan spinner "Menghubungkan…" selagi menunggu server', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..joinCompleter = Completer<JoinGroupResult>();
    _registerMyGroupBloc(repo);
    await _openDialog(tester);

    await tester.enterText(find.byType(TextField), 'A2B3C4');
    await tester.pump(); // picu submit, belum selesai

    expect(find.text('Menghubungkan…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Selesaikan join → dialog ditutup, status hilang.
    repo.joinCompleter!.complete(
      JoinGroupResult(group: sampleGroup(), portionsRecalculated: false),
    );
    await tester.pumpAndSettle();
    expect(find.text('Menghubungkan…'), findsNothing);
  });

  testWidgets('tanpa luapan di layar sempit (320px)', (tester) async {
    _registerMyGroupBloc(FakeKhatamGroupRepository());
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _openDialog(tester);

    // 6 kotak OTP tetap tampil & tak ada galat luapan (RenderFlex overflow
    // akan menggagalkan test lewat FlutterError).
    expect(find.byType(AnimatedContainer), findsNWidgets(6));
  });

  testWidgets('karakter di luar alfabet kode dibuang', (tester) async {
    final repo = FakeKhatamGroupRepository();
    _registerMyGroupBloc(repo);
    await _openDialog(tester);

    // I/O/0/1 tak ada di alfabet base32 kode — harus tersaring, sisa "AB".
    await tester.enterText(find.byType(TextField), 'AI0O1B');
    await tester.pumpAndSettle();

    // Tersaring jadi < 6 karakter → tak ada upaya gabung.
    expect(repo.lastJoinParams, isNull);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets(
    'gagal ke-2x berturut-turut tetap mereset loading dan menampilkan info error',
    (tester) async {
      final repo = FakeKhatamGroupRepository()
        ..joinError = const ServerException(
          message: 'Kode undangan tidak valid.',
          code: 'INVITE_CODE_NOT_FOUND',
        );
      _registerMyGroupBloc(repo);
      await _openDialog(tester);

      // Percobaan ke-1: ketik 6 karakter salah
      await tester.enterText(find.byType(TextField), 'ABCDEF');
      await tester.pumpAndSettle();

      // Memastikan error ke-1 tampil dan spinner loading hilang
      expect(find.text('Kode undangan tidak valid.'), findsOneWidget);
      expect(find.text('Menghubungkan…'), findsNothing);

      // Hapus 1 karakter lalu ketik ulang karakter ke-6 agar memicu submit ke-2
      await tester.enterText(find.byType(TextField), 'ABCDE');
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'ABCDEF');
      await tester.pumpAndSettle();

      // Percobaan ke-2 harus tidak stuck di loading dan tetap menampilkan pesan error
      expect(find.text('Menghubungkan…'), findsNothing);
      expect(find.text('Kode undangan tidak valid.'), findsOneWidget);
    },
  );
}
