import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/create_group_use_case.dart';

import '../../presentation/bloc/fakes/fake_khatam_group_repository.dart';

/// Validasi rentang `POST /groups` (`docs/api-contract.md` §3.20.2):
/// `startJuz` 1–29, `startSurah` 1–78, dan keduanya tidak boleh terisi
/// bersamaan.
void main() {
  late CreateGroupUseCase useCase;

  setUp(() {
    useCase = CreateGroupUseCase(FakeKhatamGroupRepository());
  });

  CreateGroupParams params({int? startJuz, int? startSurah}) =>
      CreateGroupParams(
        name: 'Grup',
        targetDate: '2026-10-06',
        startJuz: startJuz,
        startSurah: startSurah,
      );

  test('rentang valid lolos', () async {
    expect((await useCase(params(startJuz: 29))).isRight(), isTrue);
    expect((await useCase(params(startSurah: 78))).isRight(), isTrue);
    expect((await useCase(params())).isRight(), isTrue);
  });

  test('juz & surah terisi bersamaan ditolak', () async {
    final result = await useCase(params(startJuz: 3, startSurah: 2));

    expect(result.isLeft(), isTrue);
    result.fold((f) => expect(f.code, 'GROUP_RANGE_INVALID'), (_) {});
  });

  test('di luar batas ditolak', () async {
    for (final invalid in [params(startJuz: 0), params(startJuz: 30)]) {
      final result = await useCase(invalid);
      expect(result.isLeft(), isTrue);
    }
    for (final invalid in [params(startSurah: 0), params(startSurah: 79)]) {
      final result = await useCase(invalid);
      expect(result.isLeft(), isTrue);
    }
  });
}
