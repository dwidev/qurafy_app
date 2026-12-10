import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/subscription/data/models/subscription_history_entry_model.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';

void main() {
  test('parses every field of an entry', () {
    final entry = SubscriptionHistoryEntryModel.tryFromJson({
      'type': 'renewal',
      'productId': 'qurafy_pro_yearly',
      'occurredAt': '2026-12-01T10:00:00Z',
      'status': 'active',
      'expiresAt': '2027-12-01T10:00:00Z',
      'environment': 'sandbox',
      'amount': 'Rp199.000',
    });

    expect(entry, isNotNull);
    expect(entry!.type, SubscriptionHistoryType.renewal);
    expect(entry.productId, 'qurafy_pro_yearly');
    expect(entry.occurredAt, DateTime.utc(2026, 12, 1, 10));
    expect(entry.environment, 'sandbox');
    expect(entry.isSandbox, isTrue);
  });

  test('maps each known type', () {
    const raw = {
      'purchase': SubscriptionHistoryType.purchase,
      'renewal': SubscriptionHistoryType.renewal,
      'grace': SubscriptionHistoryType.grace,
      'cancelled': SubscriptionHistoryType.cancelled,
      'expired': SubscriptionHistoryType.expired,
      'refunded': SubscriptionHistoryType.refunded,
      'revoked': SubscriptionHistoryType.revoked,
      'current': SubscriptionHistoryType.current,
    };

    raw.forEach((value, expected) {
      final entry = SubscriptionHistoryEntryModel.tryFromJson({
        'type': value,
        'productId': 'qurafy_pro_monthly',
        'occurredAt': '2026-12-01T10:00:00Z',
      });
      expect(entry!.type, expected, reason: value);
    });
  });

  test('an unknown type is kept as generic activity', () {
    final entry = SubscriptionHistoryEntryModel.tryFromJson({
      'type': 'paused',
      'productId': 'qurafy_pro_monthly',
      'occurredAt': '2026-12-01T10:00:00Z',
    });

    expect(entry!.type, SubscriptionHistoryType.unknown);
  });

  test('an entry without a usable date is dropped', () {
    expect(
      SubscriptionHistoryEntryModel.tryFromJson({
        'type': 'purchase',
        'productId': 'qurafy_pro_monthly',
      }),
      isNull,
    );
    expect(
      SubscriptionHistoryEntryModel.tryFromJson({
        'type': 'purchase',
        'productId': 'qurafy_pro_monthly',
        'occurredAt': 'not-a-date',
      }),
      isNull,
    );
  });
}
