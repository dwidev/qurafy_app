import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/subscription/presentation/entitlement_trophy_presenter.dart';

void main() {
  setUp(EntitlementTrophyPresenter.reset);
  tearDown(EntitlementTrophyPresenter.reset);

  test('klaim pertama untuk first_pro_member berhasil', () {
    expect(EntitlementTrophyPresenter.claim(['first_pro_member']), isTrue);
  });

  test('klaim kedua pada sesi yang sama ditolak (cubit + reconciler)', () {
    expect(EntitlementTrophyPresenter.claim(['first_pro_member']), isTrue);
    expect(EntitlementTrophyPresenter.claim(['first_pro_member']), isFalse);
  });

  test('kode supporter_qurafy juga diklaim sekali per sesi', () {
    expect(EntitlementTrophyPresenter.claim(['supporter_qurafy']), isTrue);
    expect(EntitlementTrophyPresenter.claim(['supporter_qurafy']), isFalse);
  });

  test('kode dikenal tanpa entri teks tidak ditampilkan dan tidak diklaim', () {
    // Ada di katalog trophy, tetapi belum punya teks overlay.
    expect(milestoneTrophyByCode('ramadan_khatam_2027'), isNotNull);

    expect(EntitlementTrophyPresenter.claim(['ramadan_khatam_2027']), isFalse);
  });

  test('trial atau verify tanpa lencana tidak menampilkan overlay', () {
    expect(EntitlementTrophyPresenter.claim(const []), isFalse);
    expect(EntitlementTrophyPresenter.claim(['other_trophy']), isFalse);
  });

  test('restore tidak menampilkan ulang setelah sessni baru', () {
    expect(EntitlementTrophyPresenter.claim(['first_pro_member']), isTrue);
    EntitlementTrophyPresenter.reset();
    // Restore tidak mengirim newlyUnlocked; gerbang tetap menolak daftar kosong.
    expect(EntitlementTrophyPresenter.claim(const []), isFalse);
  });

  test('jalur verify lalu jalur entitlement hanya tampil sekali per sesi', () {
    // Verify mengklaim lebih dulu...
    expect(EntitlementTrophyPresenter.claim(['first_pro_member']), isTrue);
    // ...lalu fetch entitlement membawa kode yang sama; gerbang menolaknya.
    expect(EntitlementTrophyPresenter.claim(['first_pro_member']), isFalse);
  });

  test('overlay yang sedang tampil dilewati tanpa mengklaim', () {
    EntitlementTrophyPresenter.debugSetShowing(true);

    expect(EntitlementTrophyPresenter.tryBegin(['first_pro_member']), isFalse);
    expect(EntitlementTrophyPresenter.isShowing, isTrue);

    // Kode belum diklaim: setelah overlay selesai, kode yang sama masih bisa
    // ditampilkan (mis. pada fetch berikutnya).
    EntitlementTrophyPresenter.debugSetShowing(false);
    expect(EntitlementTrophyPresenter.tryBegin(['first_pro_member']), isTrue);
  });
  testWidgets('context yang sudah tidak terpasang tidak dianggap tampil', (
    tester,
  ) async {
    late BuildContext staleContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            staleContext = context;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());

    final shown = await EntitlementTrophyPresenter.present(staleContext, const [
      'supporter_qurafy',
    ]);
    expect(shown, isFalse);
  });
}
