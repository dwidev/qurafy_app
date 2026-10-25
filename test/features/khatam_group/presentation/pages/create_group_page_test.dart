import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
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

  /// Membuka halaman create dengan viewport tinggi agar seluruh form muat.
  Future<FakeKhatamGroupRepository> pumpCreatePage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository();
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
    return repo;
  }

  testWidgets('opsi Khatam Bersama diberi lencana "Segera hadir"', (
    tester,
  ) async {
    await pumpCreatePage(tester);

    expect(find.text('Cara membaca'), findsOneWidget);
    expect(find.text('Segera hadir'), findsOneWidget);
  });

  /// Judul opsi mode yang saat ini berstatus terpilih menurut semantik.
  ///
  /// Dibaca dari `Semantics.selected`, bukan dari ikon atau warna: penanda
  /// visual boleh berubah kapan saja, tapi inilah yang dibacakan ke pembaca
  /// layar — dan itulah satu-satunya janji yang harus tetap benar.
  List<String> selectedModeTitles(WidgetTester tester) {
    return tester
        .widgetList<Semantics>(
          find.descendant(
            of: find.byType(CreateGroupPage),
            matching: find.byType(Semantics),
          ),
        )
        .where((s) => s.properties.selected ?? false)
        .map((s) => s.properties.label ?? '')
        .toList();
  }

  testWidgets('Khatam Bersama bisa dipilih & tetap berlabel "Segera hadir"', (
    tester,
  ) async {
    await pumpCreatePage(tester);

    // Mode default adalah Estafet.
    expect(selectedModeTitles(tester), ['Estafet']);
    expect(find.text('Segera hadir'), findsOneWidget);

    // Ketuk baris Khatam Bersama: sekarang pilihan berpindah, karena opsi ini
    // sengaja dibiarkan aktif untuk pengujian alur.
    await tester.tap(find.text('Khatam Bersama'));
    await tester.pumpAndSettle();

    // Label semantik menyebut statusnya sekalian — itu memang yang
    // dibacakan ke pembaca layar.
    expect(selectedModeTitles(tester), ['Khatam Bersama — segera hadir']);
    // Label tidak hilang hanya karena opsinya sudah dipilih.
    expect(find.text('Segera hadir'), findsOneWidget);
  });

  testWidgets('Estafet tetap bisa dipilih ulang', (tester) async {
    await pumpCreatePage(tester);

    await tester.tap(find.text('Khatam Bersama'));
    await tester.pumpAndSettle();
    // Label semantik menyebut statusnya sekalian — itu memang yang
    // dibacakan ke pembaca layar.
    expect(selectedModeTitles(tester), ['Khatam Bersama — segera hadir']);

    await tester.tap(find.text('Estafet'));
    await tester.pumpAndSettle();

    expect(selectedModeTitles(tester), ['Estafet']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hanya opsi aktif yang menampilkan centang', (tester) async {
    await pumpCreatePage(tester);

    // Tiap baris menyediakan slot centang; yang tidak aktif ber-opasitas 0
    // supaya teks di sebelahnya tidak bergeser saat pilihan berubah.
    final opacities = tester
        .widgetList<AnimatedOpacity>(
          find.ancestor(
            of: find.byIcon(LucideIcons.check),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .map((w) => w.opacity)
        .toList();

    expect(opacities, [1.0, 0.0]);

    // Pindah pilihan → centang ikut berpindah, tidak muncul dua-duanya.
    await tester.tap(find.text('Khatam Bersama'));
    await tester.pumpAndSettle();

    final after = tester
        .widgetList<AnimatedOpacity>(
          find.ancestor(
            of: find.byIcon(LucideIcons.check),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .map((w) => w.opacity)
        .toList();

    expect(after, [0.0, 1.0]);
  });

  testWidgets('kedua opsi mode dilaporkan aktif ke pembaca layar', (
    tester,
  ) async {
    await pumpCreatePage(tester);

    // Selama pengujian, Khatam Bersama sengaja dibiarkan bisa dipilih, jadi
    // `Semantics.enabled` harus true untuk keduanya. Begitu opsi itu
    // di-disabled sebelum rilis, nilainya berubah menjadi false — inilah yang
    // perlu diperiksa ulang saat itu terjadi.
    final modeSemantics = tester
        .widgetList<Semantics>(
          find.descendant(
            of: find.byType(CreateGroupPage),
            matching: find.byType(Semantics),
          ),
        )
        .where(
          (s) =>
              (s.properties.label ?? '').contains('Estafet') ||
              (s.properties.label ?? '').contains('Khatam Bersama'),
        )
        .toList();

    expect(modeSemantics.length, 2);
    expect(modeSemantics.every((s) => s.properties.enabled ?? false), isTrue);
  });

  testWidgets('lencana "Segera hadir" memakai nada hijau', (tester) async {
    await pumpCreatePage(tester);

    final colors = QurafyTheme.light.extension<QurafyColors>()!;

    final badge = tester.widget<Text>(find.text('Segera hadir'));
    expect(badge.style?.color, colors.accentDeep);

    final container = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Segera hadir'),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, colors.accentFaint);
  });

  testWidgets('kartu mode tidak meluber di layar sempit', (tester) async {
    // 300pt sempat meluber: judul + lencana "Segera hadir" di satu `Row`
    // memaksa lebar minimum yang melebihi slotnya.
    tester.view.physicalSize = const Size(300, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository();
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

    expect(tester.takeException(), isNull);
    expect(find.text('Segera hadir'), findsOneWidget);
  });
}
