import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/monitoring/alice_service.dart'
    show navigatorKey;
import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/subscription_history_timeline.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

SubscriptionHistoryEntry _entry({
  SubscriptionHistoryType type = SubscriptionHistoryType.purchase,
  String productId = 'qurafy_pro_monthly',
  DateTime? occurredAt,
  String? environment,
}) => SubscriptionHistoryEntry(
  type: type,
  productId: productId,
  occurredAt: occurredAt ?? DateTime.utc(2026, 12, 1),
  environment: environment,
);

Widget _wrap(
  AsyncSnapshot<List<SubscriptionHistoryEntry>> snapshot, {
  Future<bool> Function(Uri)? launch,
  Locale locale = const Locale('en'),
}) => MaterialApp(
  navigatorKey: navigatorKey,
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: QurafyTheme.light,
  home: Scaffold(
    body: SingleChildScrollView(
      child: SizedBox(
        width: 480,
        child: SubscriptionHistoryTimeline(
          snapshot: snapshot,
          launch: launch ?? (_) async => true,
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('shows a label for every history type', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AsyncSnapshot.withData(ConnectionState.done, [
          _entry(type: SubscriptionHistoryType.purchase),
          _entry(type: SubscriptionHistoryType.renewal),
          _entry(type: SubscriptionHistoryType.grace),
          _entry(type: SubscriptionHistoryType.cancelled),
          _entry(type: SubscriptionHistoryType.expired),
          _entry(type: SubscriptionHistoryType.refunded),
          _entry(type: SubscriptionHistoryType.revoked),
          _entry(type: SubscriptionHistoryType.current),
          _entry(type: SubscriptionHistoryType.unknown),
        ]),
      ),
    );

    for (final label in [
      'Purchase',
      'Renewal',
      'Payment failed',
      'Cancelled',
      'Expired',
      'Refunded',
      'Revoked',
      'Current status',
      'Subscription activity',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('renders entries in the order given', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AsyncSnapshot.withData(ConnectionState.done, [
          _entry(
            type: SubscriptionHistoryType.current,
            occurredAt: DateTime.utc(2026, 12, 1),
          ),
          _entry(
            type: SubscriptionHistoryType.purchase,
            occurredAt: DateTime.utc(2026, 11, 1),
          ),
        ]),
      ),
    );

    final current = tester.getTopLeft(find.text('Current status')).dy;
    final purchase = tester.getTopLeft(find.text('Purchase')).dy;
    expect(current, lessThan(purchase));
  });

  testWidgets('shows the quiet empty state, not sample data', (tester) async {
    await tester.pumpWidget(
      _wrap(AsyncSnapshot.withData(ConnectionState.done, const [])),
    );

    expect(find.text('No transactions yet'), findsOneWidget);
    expect(find.textContaining('appear here'), findsOneWidget);
    expect(find.text('Purchase'), findsNothing);
  });

  testWidgets('shows an error state without blocking', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AsyncSnapshot.withError(ConnectionState.done, Exception('offline')),
      ),
    );

    expect(find.text('History could not be loaded'), findsOneWidget);
    expect(find.textContaining('Check your connection'), findsOneWidget);
    expect(find.text('Purchase'), findsNothing);
  });

  testWidgets('shows a loading state while fetching', (tester) async {
    await tester.pumpWidget(_wrap(const AsyncSnapshot.waiting()));

    expect(find.text('Loading subscription history…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('marks sandbox entries and never shows an amount', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        AsyncSnapshot.withData(ConnectionState.done, [
          _entry(environment: 'sandbox'),
        ]),
      ),
    );

    expect(find.text('Test'), findsOneWidget);
    expect(find.textContaining('Rp'), findsNothing);
  });

  testWidgets('play button opens the subscriptions page for this package', (
    tester,
  ) async {
    Uri? opened;
    await tester.pumpWidget(
      _wrap(
        AsyncSnapshot.withData(ConnectionState.done, const []),
        launch: (uri) async {
          opened = uri;
          return true;
        },
      ),
    );

    await tester.tap(find.text('View payment history in Google Play'));
    await tester.pump();

    expect(opened, isNotNull);
    expect(opened!.host, 'play.google.com');
    expect(opened!.path, '/store/account/subscriptions');
    expect(opened!.queryParameters['package'], 'app.qurafy.quran');
  });

  testWidgets('a failed launch reports it instead of failing silently', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        AsyncSnapshot.withData(ConnectionState.done, const []),
        launch: (_) async => false,
      ),
    );

    await tester.tap(find.text('View payment history in Google Play'));
    await tester.pump();

    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
  });

  testWidgets('uses the active locale for labels and dates', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AsyncSnapshot.withData(ConnectionState.done, [
          _entry(type: SubscriptionHistoryType.purchase),
        ]),
        locale: const Locale('id'),
      ),
    );

    expect(find.text('Pembelian'), findsOneWidget);
    expect(find.textContaining('Qurafy Pro · Bulanan'), findsOneWidget);
  });
}
