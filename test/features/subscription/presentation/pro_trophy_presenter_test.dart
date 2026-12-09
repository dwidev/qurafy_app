import 'package:flutter_test/flutter_test.dart';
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
}
