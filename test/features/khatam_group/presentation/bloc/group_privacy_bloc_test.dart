import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/set_group_consent_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/group_privacy/group_privacy_bloc.dart';

import 'fakes/fake_khatam_group_repository.dart';

/// Repo yang mencatat setiap set consent + bisa dipaksa gagal.
class _RecordingConsentRepo extends FakeKhatamGroupRepository {
  _RecordingConsentRepo({this.error});

  final Object? error;
  final List<bool> calls = [];

  @override
  Future<bool> setGroupConsent(String groupId, bool visibilityOn) async {
    calls.add(visibilityOn);
    if (error != null) throw error!;
    return visibilityOn;
  }
}

void main() {
  test('bawaan terlihat (true) sebelum disemai', () {
    final bloc = GroupPrivacyBloc(
      'grp-1',
      SetGroupConsentUseCase(_RecordingConsentRepo()),
    );

    expect(bloc.state.visibilityOn, isTrue);

    bloc.close();
  });

  test(
    'HydrateVisibility menyemai nilai dari rute tanpa memanggil server',
    () async {
      final repo = _RecordingConsentRepo();
      final bloc = GroupPrivacyBloc('grp-1', SetGroupConsentUseCase(repo));

      bloc.add(const HydrateVisibility(false));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.visibilityOn, isFalse);
      expect(repo.calls, isEmpty); // murni state, tak menyentuh API.

      await bloc.close();
    },
  );

  test(
    'set visibility → sakelar berubah & tersimpan; nilai server menang',
    () async {
      final repo = _RecordingConsentRepo();
      final bloc = GroupPrivacyBloc('grp-1', SetGroupConsentUseCase(repo));

      bloc.add(const SetVisibility(false));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupPrivacyState>()
              .having((s) => s.visibilityOn, 'sakelar', isFalse)
              .having((s) => s.isSaving, 'selesai', isFalse),
        ),
      );

      expect(repo.calls, [false]);
      await bloc.close();
    },
  );

  test('set nilai yang sama → tak memanggil server', () async {
    final repo = _RecordingConsentRepo();
    final bloc = GroupPrivacyBloc('grp-1', SetGroupConsentUseCase(repo));

    bloc.add(const SetVisibility(true)); // sama dengan bawaan true.
    await Future<void>.delayed(Duration.zero);

    expect(repo.calls, isEmpty);
    await bloc.close();
  });

  test('server menolak → sakelar dikembalikan + galat dibawa', () async {
    final repo = _RecordingConsentRepo(
      error: const ServerException(
        message: 'Gagal menyimpan preferensi.',
        code: 'PRIVACY_UPDATE_FAILED',
        statusCode: 500,
      ),
    );
    final bloc = GroupPrivacyBloc('grp-1', SetGroupConsentUseCase(repo));

    bloc.add(const SetVisibility(false));
    await expectLater(
      bloc.stream,
      emitsThrough(
        isA<GroupPrivacyState>()
            .having((s) => s.visibilityOn, 'dikembalikan', isTrue)
            .having((s) => s.errorCode, 'kode', 'PRIVACY_UPDATE_FAILED')
            .having((s) => s.isSaving, 'selesai', isFalse),
      ),
    );

    expect(bloc.state.visibilityOn, isTrue);
    await bloc.close();
  });
}
