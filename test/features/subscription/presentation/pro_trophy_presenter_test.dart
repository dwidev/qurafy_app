import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/subscription/presentation/pro_trophy_presenter.dart';

void main() {
  setUp(ProTrophyPresenter.reset);
  tearDown(ProTrophyPresenter.reset);

  test('klaim pertama untuk first_pro_member berhasil', () {
    expect(ProTrophyPresenter.claim(['first_pro_member']), isTrue);
  });

  test('klaim kedua pada sesi yang sama ditolak (cubit + reconciler)', () {
    expect(ProTrophyPresenter.claim(['first_pro_member']), isTrue);
    expect(ProTrophyPresenter.claim(['first_pro_member']), isFalse);
  });

  test('kode supporter_qurafy juga diklaim sekali per sesi', () {
    expect(ProTrophyPresenter.claim(['supporter_qurafy']), isTrue);
    expect(ProTrophyPresenter.claim(['supporter_qurafy']), isFalse);
  });

  test('kode dikenal tanpa entri teks tidak ditampilkan dan tidak diklaim', () {
    // Ada di katalog trophy, tetapi belum punya teks overlay.
    expect(milestoneTrophyByCode('ramadan_khatam_2027'), isNotNull);

    expect(ProTrophyPresenter.claim(['ramadan_khatam_2027']), isFalse);
  });

  test('trial atau verify tanpa lencana tidak menampilkan overlay', () {
    expect(ProTrophyPresenter.claim(const []), isFalse);
    expect(ProTrophyPresenter.claim(['other_trophy']), isFalse);
  });

  test('restore tidak menampilkan ulang setelah sessni baru', () {
    expect(ProTrophyPresenter.claim(['first_pro_member']), isTrue);
    ProTrophyPresenter.reset();
    // Restore tidak mengirim newlyUnlocked; gerbang tetap menolak daftar kosong.
    expect(ProTrophyPresenter.claim(const []), isFalse);
  });

  test('jalur verify lalu jalur entitlement hanya tampil sekali per sesi', () {
    // Verify mengklaim lebih dulu...
    expect(ProTrophyPresenter.claim(['first_pro_member']), isTrue);
    // ...lalu fetch entitlement membawa kode yang sama; gerbang menolaknya.
    expect(ProTrophyPresenter.claim(['first_pro_member']), isFalse);
  });

  test('overlay yang sedang tampil dilewati tanpa mengklaim', () {
    ProTrophyPresenter.debugSetShowing(true);

    expect(ProTrophyPresenter.tryBegin(['first_pro_member']), isFalse);
    expect(ProTrophyPresenter.isShowing, isTrue);

    // Kode belum diklaim: setelah overlay selesai, kode yang sama masih bisa
    // ditampilkan (mis. pada fetch berikutnya).
    ProTrophyPresenter.debugSetShowing(false);
    expect(ProTrophyPresenter.tryBegin(['first_pro_member']), isTrue);
  });
}
