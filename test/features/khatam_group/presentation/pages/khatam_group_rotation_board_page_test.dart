import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/services/relay_slot_take_notifier.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/regenerate_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/take_relay_slot_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/rotation_board/group_rotation_board_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/detail/khatam_group_rotation_board_page.dart';

import '../../../../support/localized_test_app.dart';
import '../bloc/fakes/fake_khatam_group_repository.dart';

void main() {
  final sl = GetIt.I;

  tearDown(() async {
    await sl.reset();
  });

  void registerBoard(FakeKhatamGroupRepository repo) {
    sl.registerFactory<GroupRotationBoardBloc>(
      () => GroupRotationBoardBloc(
        'grp-1',
        GetGroupRelaySlotsUseCase(repo),
        TakeRelaySlotUseCase(repo),
        RegenerateGroupRelaySlotsUseCase(repo),
        RelaySlotTakeNotifier(),
      ),
    );
  }

  /// Satu halaman dengan [count] porsi, tanggal berbeda tiap slot.
  RelaySlotPage pageOf(int page, {required int count, required bool hasNext}) =>
      RelaySlotPage(
        slots: [
          for (var i = 0; i < count; i++)
            sampleSlot(
              id: 'slot-p$page-$i',
              date: DateTime(2026, 9, 13 + (page - 1) * count + i),
            ),
        ],
        page: page,
        limit: 20,
        totalItems: hasNext ? 999 : count,
        totalPages: hasNext ? page + 1 : page,
        hasNextPage: hasNext,
      );

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      localizedTestApp(
        const KhatamGroupRotationBoardPage(groupId: 'grp-1'),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menggulir ke dasar memuat halaman berikutnya otomatis', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      // Tiap halaman 20 baris → daftar cukup panjang untuk digulir.
      ..relaySlotPages = {
        1: pageOf(1, count: 20, hasNext: true),
        2: pageOf(2, count: 20, hasNext: true),
        3: pageOf(3, count: 5, hasNext: false),
      };
    registerBoard(repo);

    await pump(tester);
    expect(repo.getRelaySlotsCalls, 1);
    expect(repo.lastRelaySlotsPage, 1);
    // Tak ada lagi tombol manual.
    expect(find.text('Muat lebih banyak'), findsNothing);

    // Gulir ke dasar → halaman 2 dimuat tanpa menekan apa pun.
    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pumpAndSettle();

    expect(repo.lastRelaySlotsPage, 2);
    expect(repo.getRelaySlotsCalls, greaterThanOrEqualTo(2));
  });

  testWidgets('berhenti memuat saat halaman terakhir tercapai', (tester) async {
    final repo = FakeKhatamGroupRepository()
      ..relaySlotPages = {
        1: pageOf(1, count: 20, hasNext: true),
        2: pageOf(2, count: 3, hasNext: false),
      };
    registerBoard(repo);

    await pump(tester);
    expect(repo.getRelaySlotsCalls, 1);

    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pumpAndSettle();
    expect(repo.lastRelaySlotsPage, 2);

    // Gulir lagi: `hasNextPage` sudah habis → tak ada panggilan baru.
    final callsAfterLast = repo.getRelaySlotsCalls;
    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pumpAndSettle();

    expect(repo.getRelaySlotsCalls, callsAfterLast);
  });
}
