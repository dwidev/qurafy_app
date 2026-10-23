import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_user.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/create_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_my_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/join_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/leave_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/search_group_users_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/my_group/my_group_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/user_search/user_search_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/create_group_page.dart';

import '../bloc/fakes/fake_khatam_group_repository.dart';

void main() {
  final sl = GetIt.I;

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('pilih user → field pencarian & hasil direset', (tester) async {
    // Viewport tinggi: seluruh form (termasuk field & tumpukan undangan) muat
    // sekaligus, sehingga tak perlu menggulir dan verifikasi jadi deterministik.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository()
      ..userSearch = const [
        GroupUser(id: 'u-1', name: 'Sari Dewi'),
        GroupUser(id: 'u-2', name: 'Budi Santoso'),
      ];

    sl.registerFactory<MyGroupBloc>(
      () => MyGroupBloc(
        GetMyGroupUseCase(repo),
        CreateGroupUseCase(repo),
        JoinGroupUseCase(repo),
        LeaveGroupUseCase(repo),
      ),
    );
    sl.registerFactory<UserSearchBloc>(
      () => UserSearchBloc(SearchGroupUsersUseCase(repo)),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => CreateGroupPage.show(context),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    // Field pencarian sudah terlihat (viewport tinggi) — langsung ketik.
    final searchField = find.byKey(const Key('createGroup.searchField'));

    // Ketik kueri → hasil muncul setelah debounce.
    await tester.enterText(searchField, 'sa');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Sari Dewi'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);

    // Pilih satu user.
    await tester.tap(find.text('Sari Dewi'));
    await tester.pumpAndSettle();

    // Field kembali kosong...
    // Key menempel di QfTextField (StatelessWidget pembungkus), sedangkan
    // controller berada di TextField di dalamnya — jadi ambil field dalam
    // sebagai turunan agar assert tetap mengenai widget isian yang sebenarnya.
    final field = tester.widget<TextField>(
      find.descendant(of: searchField, matching: find.byType(TextField)),
    );
    expect(field.controller!.text, isEmpty);
    // ...dan hasil pencarian bersih (tak ada sisa daftar).
    expect(find.text('Budi Santoso'), findsNothing);

    // Tumpukan undangan di bawah field (viewport tinggi → sudah terbangun).
    // Mode tertutup menampilkan info "N diundang".
    expect(find.text('1 diundang'), findsOneWidget);
    // Nama lengkapnya tersedia di daftar (mode terbuka).
    expect(find.text('Sari Dewi'), findsOneWidget);
  });
}
