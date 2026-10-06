import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_user.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/search_group_users_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/user_search/user_search_bloc.dart';

import 'fakes/fake_khatam_group_repository.dart';

/// Repo pencarian yang bisa menahan respons per-kueri lewat [Completer],
/// sehingga kita bisa memaksa urutan penyelesaian (untuk menguji out-of-order).
class _ControllableSearchRepo extends FakeKhatamGroupRepository {
  final Map<String, Completer<List<GroupUser>>> pending = {};

  @override
  Future<List<GroupUser>> searchGroupUsers(
    String query, {
    Set<String> excludeIds = const {},
  }) {
    lastSearchQuery = query;
    lastSearchExcludeIds = excludeIds;
    return (pending[query] = Completer<List<GroupUser>>()).future;
  }
}

/// Jeda sedikit lebih lama dari debounce internal BLoC (350ms).
const _pastDebounce = Duration(milliseconds: 450);

void main() {
  group('UserSearchBloc', () {
    late FakeKhatamGroupRepository repo;
    late UserSearchBloc bloc;

    setUp(() {
      repo = FakeKhatamGroupRepository();
      bloc = UserSearchBloc(SearchGroupUsersUseCase(repo));
    });

    tearDown(() => bloc.close());

    test('kueri kosong → idle, tak menyentuh repository', () async {
      bloc.add(const SearchUsers('   '));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<UserSearchState>().having(
            (s) => s.status,
            'status',
            UserSearchStatus.idle,
          ),
        ),
      );
      expect(repo.lastSearchQuery, isNull);
    });

    test('kueri di-debounce: hanya kueri terakhir yang dijalankan', () async {
      repo.userSearch = const [GroupUser(id: 'u1', name: 'Aisyah')];

      // Pantau state dari awal agar tak melewatkan emisi.
      final states = <UserSearchState>[];
      final sub = bloc.stream.listen(states.add);
      addTearDown(sub.cancel);

      bloc.add(const SearchUsers('a'));
      bloc.add(const SearchUsers('ai'));
      bloc.add(const SearchUsers('ais'));

      await Future<void>.delayed(_pastDebounce);

      // Hanya kueri terakhir yang benar-benar dijalankan.
      expect(repo.lastSearchQuery, 'ais');

      final loaded = states
          .where((s) => s.status == UserSearchStatus.loaded)
          .toList();
      expect(loaded, hasLength(1));
      expect(loaded.single.query, 'ais');
    });

    test('excludeIds diteruskan ke repository', () async {
      repo.userSearch = const [GroupUser(id: 'u1', name: 'Aisyah')];
      final blocWithExcludes = UserSearchBloc(
        SearchGroupUsersUseCase(repo),
        excludeIds: const {'me', 'friend'},
      );
      addTearDown(blocWithExcludes.close);

      blocWithExcludes.add(const SearchUsers('ai'));
      await Future<void>.delayed(_pastDebounce);

      expect(repo.lastSearchExcludeIds, {'me', 'friend'});
    });

    test('hasil kosong → status empty', () async {
      repo.userSearch = const [];

      final states = <UserSearchState>[];
      final sub = bloc.stream.listen(states.add);
      addTearDown(sub.cancel);

      bloc.add(const SearchUsers('zzz'));
      await Future<void>.delayed(_pastDebounce);

      expect(states.any((s) => s.status == UserSearchStatus.empty), isTrue);
    });

    test('respons terlambat dari kueri lama DIBUANG (tidak menimpa hasil terbaru)', () async {
      final controlled = _ControllableSearchRepo();
      final bloc = UserSearchBloc(SearchGroupUsersUseCase(controlled));
      addTearDown(bloc.close);

      final states = <UserSearchState>[];
      final sub = bloc.stream.listen(states.add);
      addTearDown(sub.cancel);

      // Kueri "a" → tertahan (debounce lewat, lalu berhenti di repo).
      bloc.add(const SearchUsers('a'));
      await Future<void>.delayed(_pastDebounce);
      expect(controlled.pending.containsKey('a'), isTrue);

      // Kueri "ab" → tertahan juga.
      bloc.add(const SearchUsers('ab'));
      await Future<void>.delayed(_pastDebounce);
      expect(controlled.pending.containsKey('ab'), isTrue);

      // Kueri baru selesai DULU.
      controlled.pending['ab']!.complete(const [
        GroupUser(id: 'new', name: 'Hasil baru'),
      ]);
      await Future<void>.delayed(Duration.zero);

      // Kueri lama selesai BELAKANGAN — harus diabaikan.
      controlled.pending['a']!.complete(const [
        GroupUser(id: 'old', name: 'Hasil basi'),
      ]);
      await Future<void>.delayed(Duration.zero);

      final loaded = states
          .where((s) => s.status == UserSearchStatus.loaded)
          .toList();

      // Hanya satu hasil termuat — milik kueri terbaru.
      expect(loaded, hasLength(1));
      expect(loaded.single.query, 'ab');
      expect(loaded.single.results.single.id, 'new');

      // Tidak ada state BASI: 'a' hanya boleh muncul sebagai loading
      // (dikirim saat mengetik), tak pernah sebagai loaded dengan hasil 'old'.
      expect(
        states.any(
          (s) =>
              s.status == UserSearchStatus.loaded &&
              s.results.any((u) => u.id == 'old'),
        ),
        isFalse,
      );
    });

    test('tak meng-emit setelah close (respons tiba telat)', () async {
      final controlled = _ControllableSearchRepo();
      final bloc = UserSearchBloc(SearchGroupUsersUseCase(controlled));

      bloc.add(const SearchUsers('a'));
      await Future<void>.delayed(_pastDebounce);
      expect(controlled.pending.containsKey('a'), isTrue);

      // Tutup screen/BLoC sebelum respons tiba.
      await bloc.close();

      // Respons menyusul — tidak boleh melempar "Cannot emit after close".
      controlled.pending['a']!.complete(const [
        GroupUser(id: 'u1', name: 'Aisyah'),
      ]);
      await Future<void>.delayed(Duration.zero);
      // Tidak ada exception = lulus.
    });
  });
}
