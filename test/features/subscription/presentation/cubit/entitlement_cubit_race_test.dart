import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';

import '../../helpers/entitlement_test_helpers.dart';

/// Repository yang jawabannya dikendalikan test lewat antrean completer,
/// sehingga urutan respons bisa dibalik.
class _ControllableRepository extends FakeEntitlementRepository {
  final List<Completer<EntitlementSnapshot>> _pending = [];

  int get pendingCount => _pending.length;

  void completeNext(Entitlement entitlement) {
    _pending
        .removeAt(0)
        .complete(EntitlementSnapshot(entitlement: entitlement));
  }

  void completeAt(int index, Entitlement entitlement) {
    _pending
        .removeAt(index)
        .complete(EntitlementSnapshot(entitlement: entitlement));
  }

  @override
  Future<EntitlementSnapshot> getEntitlements() {
    getEntitlementsCalls++;
    final completer = Completer<EntitlementSnapshot>();
    _pending.add(completer);
    return completer.future;
  }
}

Future<void> _settle() async {
  for (var i = 0; i < 4; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('respons lama (Free) tidak menimpa refreshNow (Pro)', () async {
    final repo = _ControllableRepository();
    final cubit = buildEntitlementCubit(repo);

    final slowStart = cubit.start(language: 'id');
    await _settle();
    expect(repo.pendingCount, 1);

    final forced = cubit.refreshNow(language: 'id');
    await _settle();
    expect(repo.pendingCount, 2);

    // Request terbaru (force) selesai lebih dulu dengan Pro.
    repo.completeAt(1, proEntitlement);
    await forced;
    expect(cubit.state.isPro, isTrue);

    // Request lama baru selesai dengan Free: tidak boleh menimpa.
    repo.completeAt(0, freeEntitlement);
    await slowStart;
    expect(cubit.state.isPro, isTrue);
    expect(cubit.current.isPro, isTrue);
  });

  test('force refresh gagal setelah Pro tetap Pro', () async {
    final repo = FakeEntitlementRepository(entitlement: proEntitlement);
    final cubit = buildEntitlementCubit(repo);

    await cubit.start(language: 'id');
    expect(cubit.state.isPro, isTrue);

    repo.serverDown = true;
    await cubit.refreshNow(language: 'id');

    expect(cubit.state.isPro, isTrue);
    expect(cubit.current.isPro, isTrue);
  });
}
