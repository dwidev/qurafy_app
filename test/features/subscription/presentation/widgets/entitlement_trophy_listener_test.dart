import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/acknowledge_entitlement_trophies_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_state.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/entitlement_trophy_listener.dart';

class _MockAckUseCase extends Mock
    implements AcknowledgeEntitlementTrophiesUseCase {}

const _pro = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
);

const _live = EntitlementLoaded(
  _pro,
  newlyUnlocked: ['first_pro_member', 'mystery_code'],
);

void main() {
  setUpAll(() {
    registerFallbackValue(const AcknowledgeEntitlementTrophiesParams([]));
  });

  group('handleEntitlementTrophyState', () {
    test('tidak menampilkan overlay saat belum login', () async {
      var presentCalls = 0;
      var ackCalls = 0;

      await handleEntitlementTrophyState(
        isAuthenticated: false,
        state: _live,
        present: (_) async {
          presentCalls++;
          return true;
        },
        acknowledge: (_) async => ackCalls++,
      );

      expect(presentCalls, 0);
      expect(ackCalls, 0);
    });

    test('cache tidak membawa kode, jadi tidak ada overlay', () async {
      var presentCalls = 0;

      await handleEntitlementTrophyState(
        isAuthenticated: true,
        state: EntitlementFromCache(
          _pro,
          freshUntil: DateTime.now().toUtc().add(const Duration(days: 1)),
        ),
        present: (_) async {
          presentCalls++;
          return true;
        },
        acknowledge: (_) async {},
      );

      expect(presentCalls, 0);
    });

    test('ack dipanggil dengan semua kode setelah carousel ditutup', () async {
      final events = <String>[];
      List<String>? acked;

      await handleEntitlementTrophyState(
        isAuthenticated: true,
        state: _live,
        present: (codes) async {
          events.add('present:${codes.join(',')}');
          return true;
        },
        acknowledge: (codes) async {
          events.add('ack');
          acked = codes;
        },
      );

      expect(events, ['present:first_pro_member,mystery_code', 'ack']);
      expect(acked, ['first_pro_member', 'mystery_code']);
    });

    test('overlay dilewati: kode dibiarkan menunggu, tanpa ack', () async {
      var ackCalls = 0;

      await handleEntitlementTrophyState(
        isAuthenticated: true,
        state: _live,
        present: (_) async => false,
        acknowledge: (_) async => ackCalls++,
      );

      expect(ackCalls, 0);
    });
  });

  group('acknowledgeTrophiesSafely', () {
    test('kegagalan ack tidak dilempar', () async {
      final useCase = _MockAckUseCase();
      when(() => useCase(any())).thenThrow(StateError('jaringan putus'));

      await expectLater(
        acknowledgeTrophiesSafely(useCase, ['first_pro_member']),
        completes,
      );
    });
  });
}
